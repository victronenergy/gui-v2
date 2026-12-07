#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Builds a .gxb file, a branding package for a GX device. It holds a custom branding plugin, an
# installer's logo, SSH keys, or any of these. The custom branding plugin is either a compiled
# plugin, or is built in memory as <AppId>.Branding from a brand color and start-up logos, so there
# is no plugin directory to write. The script writes only <AppId>.gxb.
# It needs only Python 3, and these files next to it: gui-v2-gxa-builder.py,
# gui-v2-branding-plugin-compiler.py, gui-v2-plugin-compiler.py and branding-properties.json.
#
# <AppId>.gxb has the same files as a .gxa (see gui-v2-gxa-builder.py). <AppId>.zip holds:
#   gui-v2/<plugin name>.json   the custom branding plugin, if any
#   logos/<logo file>           the installer's logo, if any
#   ssh/<SSH key file>          the SSH keys, if any
# gxapp.json names them under Components: Gui, a list of the one plugin, Logo and Sshkey.
# See .github/branding-plugins.md.

import argparse
import base64
import calendar
import importlib.util
import json
import os
import re
import sys

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
IMAGE_EXTENSIONS = ('.svg', '.png')
_COLOR_RE = re.compile(r'#[0-9A-Fa-f]{6}')
# venus-app-manager refuses a logo or an SSH key file with another file name, and an SSH key file
# larger than this, in bytes.
_COMPONENT_FILE_NAME_RE = re.compile(r'[A-Za-z0-9._-]+')
SSH_KEY_MAX_SIZE = 64 * 1024


def _load_tool(file_name, module_name):
    spec = importlib.util.spec_from_file_location(module_name, os.path.join(TOOLS_DIR, file_name))
    module = importlib.util.module_from_spec(spec)
    # Do not write a __pycache__ directory next to the tools.
    dont_write_bytecode = sys.dont_write_bytecode
    sys.dont_write_bytecode = True
    try:
        spec.loader.exec_module(module)
    finally:
        sys.dont_write_bytecode = dont_write_bytecode
    return module


gxa_builder = _load_tool('gui-v2-gxa-builder.py', 'gui_v2_gxa_builder')
branding_compiler = _load_tool('gui-v2-branding-plugin-compiler.py', 'gui_v2_branding_plugin_compiler')
PackageError = gxa_builder.PackageError
read_file = gxa_builder.read_file
write_file = gxa_builder.write_file


def _image_extension(option, image):
    """Returns the extension of an image, a (file name, contents) pair, in lower case, or raises
    PackageError if it is not an .svg or .png file."""
    extension = os.path.splitext(image[0])[1].lower()
    if extension not in IMAGE_EXTENSIONS:
        raise PackageError('%s %s must be a %s file' % (option, image[0], ' or '.join(IMAGE_EXTENSIONS)))
    return extension


def build_branding_plugin(app_id, version, brand_color='', brand_icon=None, brand_wordmark=None):
    """Returns the (file name, contents) pair of the compiled custom branding plugin <app_id>.Branding.

    app_id must be a valid app ID. The plugin's Branding.qml sets color_brand and color_info to
    brand_color, if given, and the start-up logos to brand_icon and brand_wordmark, if given. Those
    are both None, or both (file name, contents) pairs of .svg or .png images. Raises PackageError
    if the plugin cannot be built.
    """
    plugin_name = app_id + '.Branding'

    # rcc stores each file's modification time. These files are new, so they get the date of the
    # .gxb file's entries, and the same input gives the same file.
    modified_ms = calendar.timegm(gxa_builder.DATE) * 1000
    files = []
    assignments = []
    if brand_color:
        assignments += [('color_brand', brand_color), ('color_info', brand_color)]
    if brand_icon:
        for property_name, option, image, resource_stem in (
                ('splash_logo_icon', '--brand-icon', brand_icon, 'brand_icon'),
                ('splash_logo_text', '--brand-wordmark', brand_wordmark, 'brand_wordmark')):
            # The file is packed under this name, so its own name does not matter.
            resource_name = resource_stem + _image_extension(option, image)
            files.append((resource_name, image[1], modified_ms))
            assignments.append((property_name, resource_name))

    # A JSON string is also a QML string: it escapes quotes, backslashes and control characters.
    lines = ['import Victron.Branding', '', 'Branding {']
    lines += ['\t%s: %s' % (property_name, json.dumps(value)) for property_name, value in assignments]
    files.append(('Branding.qml', ('\n'.join(lines) + '\n}\n').encode('utf-8'), modified_ms))

    compiler = branding_compiler.plugin_compiler()
    required_version = branding_compiler.required_branding_version(
        branding_compiler.load_branding_property_list(), [property_name for property_name, _ in assignments])
    resource = base64.b64encode(branding_compiler.reimpl_qt_rcc_from_memory(plugin_name, files)).decode('ascii')
    integrations = [{
        'type': branding_compiler.BRANDING_INTEGRATION_TYPE,
        'url': compiler.resource_url(plugin_name, 'Branding.qml'),
    }]
    text = compiler.compiled_json_text(plugin_name, version, '', '', [], integrations, resource, '',
                                       required_version)
    return plugin_name + '.json', text.encode('utf-8')


def check_branding_plugin(file_name, data, app_id):
    """Checks a compiled custom branding plugin of the app app_id, and returns its name. Raises
    PackageError if it cannot be packed."""
    name, types = gxa_builder.read_plugin(file_name, data, 'branding plugin', app_id)
    if any(integration_type != gxa_builder.BRANDING_INTEGRATION_TYPE for integration_type in types):
        raise PackageError('branding plugin %s must have a Branding integration, and no other integration'
                           % file_name)
    return name


def build_gxb(app_id, app_name, license_data, version='1.0', branding_plugin=None, brand_color='', brand_icon=None,
              brand_wordmark=None, logo=None, ssh_key=None, **optional):
    """Returns the .gxb file's contents, and a list of warnings.

    The custom branding plugin is branding_plugin, a (file name, contents) pair of a compiled
    plugin, or is built from brand_color, brand_icon and brand_wordmark. logo is the installer's
    logo, and ssh_key a (file name, contents) pair of a file of SSH keys. Images are (file name,
    contents) pairs of .svg or .png files.
    license_data is the contents of the license. optional gives the optional gxapp.json fields, as
    for gui-v2-gxa-builder.py's manifest(). Raises PackageError if the file cannot be built.
    """
    errors = gxa_builder.app_errors(app_id, app_name, version, license_data, optional)
    if brand_color and not _COLOR_RE.fullmatch(brand_color):
        errors.append('the brand color %r must be #RRGGBB, for example #5A189A' % brand_color)
    if branding_plugin and (brand_color or brand_icon or brand_wordmark):
        errors.append('give either a branding plugin, or a brand color and start-up logos, not both')
    for option, component_file in (('--logo', logo), ('--ssh-key', ssh_key)):
        if component_file and not _COMPONENT_FILE_NAME_RE.fullmatch(component_file[0]):
            errors.append('rename the %s file %r: its name must contain only letters, digits, ., _ and -'
                          % (option, component_file[0]))
    if ssh_key and len(ssh_key[1]) > SSH_KEY_MAX_SIZE:
        errors.append('the --ssh-key file %s must be at most 64 KiB' % ssh_key[0])

    warnings = []
    if bool(brand_icon) != bool(brand_wordmark):
        given, missing = ('--brand-icon', '--brand-wordmark') if brand_icon else ('--brand-wordmark', '--brand-icon')
        warnings.append('%s is ignored without %s: the start-up screen shows both or neither' % (given, missing))
        brand_icon = brand_wordmark = None
    if logo and not optional.get('company'):
        warnings.append('--logo is not shown without --company: gui-v2 shows the installer\'s details only '
                        'when both are given')
    build_branding = bool(brand_color or brand_icon)

    if not branding_plugin and not build_branding and not logo and not ssh_key:
        errors.append('give a branding plugin, a brand color, start-up logos, a logo or an SSH key file')
    if errors:
        raise PackageError('; '.join(errors))
    if logo:
        _image_extension('--logo', logo)

    components = {}
    component_files = []
    if build_branding:
        branding_plugin = build_branding_plugin(app_id, version, brand_color, brand_icon, brand_wordmark)
    if branding_plugin:
        file_name, data = branding_plugin
        plugin_name = check_branding_plugin(file_name, data, app_id)
        components['Gui'] = [plugin_name]
        component_files.append((gxa_builder.plugin_path(plugin_name), data))
    if logo:
        components['Logo'] = logo[0]
        component_files.append(('logos/' + logo[0], logo[1]))
    if ssh_key:
        components['Sshkey'] = ssh_key[0]
        component_files.append(('ssh/' + ssh_key[0], ssh_key[1]))

    app_manifest = gxa_builder.manifest(app_id, app_name, version, **optional)
    app_manifest['Components'] = components
    return gxa_builder.pack(app_manifest, component_files, license_data), warnings


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog='gui-v2-gxb-builder',
        description='Builds a .gxb file, a branding package, with a custom branding plugin, an '
                    'installer\'s logo, SSH keys, or any of these. Images are .svg or .png files.')
    gxa_builder.add_app_arguments(parser, version_default='1.0')
    parser.add_argument('--ssh-key', metavar='FILE', default='',
                        help='A file of SSH keys, packed as ssh/<file name>')
    parser.add_argument('-o', '--output', metavar='FILE', default='',
                        help='The file to write, ending in .gxb, which is added if the name has no '
                             'extension (default: <app ID>.gxb)')

    branding = parser.add_argument_group(
        'custom branding', 'Give a compiled custom branding plugin, or a brand color, start-up logos or '
                           'both, to build the plugin <app ID>.Branding.')
    branding.add_argument('-b', '--branding-plugin', metavar='FILE', default='',
                          help='A compiled plugin of this app, with only Branding integrations')
    branding.add_argument('--brand-color', default='',
                          help='The brand color, #RRGGBB, for color_brand and color_info')
    branding.add_argument('--brand-icon', metavar='FILE', default='',
                          help='The start-up screen icon, on a 285 by 54 canvas, at the left. '
                               'Give --brand-wordmark too')
    branding.add_argument('--brand-wordmark', metavar='FILE', default='',
                          help='The start-up screen wordmark, on a 285 by 54 canvas, to the right of the '
                               'icon. Give --brand-icon too')

    installer = parser.add_argument_group(
        'installer details', 'The installer\'s details are the details of the app\'s maker, --company, '
                             '--company-address, --contact, --email, --website and --phone, with the '
                             'company logo.')
    installer.add_argument('--logo', metavar='FILE', default='',
                           help='The company logo, drawn for a dark background. Give --company too')
    args = parser.parse_args(argv)

    try:
        def read(path, what):
            return (os.path.basename(path), read_file(path, what)) if path else None

        output = gxa_builder.output_path(args.output, '.gxb') if args.output else args.appid + '.gxb'
        license_file = read(args.license, 'license')
        data, warnings = build_gxb(
            args.appid, args.appname, license_file[1], args.version, read(args.branding_plugin, 'branding plugin'),
            args.brand_color, read(args.brand_icon, 'brand icon'), read(args.brand_wordmark, 'brand wordmark'),
            read(args.logo, 'logo'), read(args.ssh_key, 'SSH key file'), **gxa_builder.optional_fields(args))
    except PackageError as e:
        print('ERROR: %s' % e, file=sys.stderr)
        return 1
    for warning in warnings:
        print('WARNING: %s' % warning, file=sys.stderr)
    return write_file(output, data)


if __name__ == '__main__':
    sys.exit(main())
