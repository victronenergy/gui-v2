#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Builds a .gxapp file from a few values and image files: an installer's details and, optionally, a
# brand color and start-up logos. There is no plugin directory to write: the script writes the QML
# itself, builds the plugin <name>_Branding in memory, and writes only <name>.gxapp. That plugin
# always has an Installer integration. It also has a Branding integration if a brand color, or
# both start-up logos, are given.
# It needs only Python 3, and these files next to it: gui-v2-branding-plugin-compiler.py,
# gui-v2-plugin-compiler.py, gui-v2-gxapp-builder.py and branding-properties.json.
# See .github/gui-plugins.md.

import argparse
import base64
import importlib.util
import json
import os
import re
import sys
import time

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
IMAGE_EXTENSIONS = ('.svg', '.png')
_COLOR_RE = re.compile(r'#[0-9A-Fa-f]{6}')


def _load_tool(file_name, module_name):
    spec = importlib.util.spec_from_file_location(module_name, os.path.join(TOOLS_DIR, file_name))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


branding_compiler = _load_tool('gui-v2-branding-plugin-compiler.py', 'gui_v2_branding_plugin_compiler')
gxapp_builder = _load_tool('gui-v2-gxapp-builder.py', 'gui_v2_gxapp_builder')
GxappError = gxapp_builder.GxappError


def qml_string(value):
    """value as a QML string literal: a JSON string, which escapes quotes, backslashes, control
    characters and every non-ASCII character."""
    return json.dumps(value)


def _image(option, image, resource_stem):
    """Returns the resource file name for an image, which is a (file name, contents) pair, or
    raises GxappError. The file is packed under that name, so its own name does not matter."""
    extension = os.path.splitext(image[0])[1].lower()
    if extension not in IMAGE_EXTENSIONS:
        raise GxappError('%s %s must be a %s file' % (option, image[0], ' or '.join(IMAGE_EXTENSIONS)))
    return resource_stem + extension


def _qml_file(type_name, imports, assignments):
    lines = ['import %s' % module for module in imports] + ['', type_name + ' {']
    lines += ['\t%s: %s' % (name, value) for name, value in assignments]
    return ('\n'.join(lines) + '\n}\n').encode('utf-8')


def build_branding_gxapp(name, version, title, icon, logo, wordmark=None, contact_name='', phone='',
                         email='', website='', brand_color='', brand_icon=None, brand_wordmark=None):
    """Returns the .gxapp file's contents, and a list of warnings.

    icon, logo, wordmark, brand_icon and brand_wordmark are each None, or a (file name, contents)
    pair of an .svg or .png image. icon, logo and title are required. An empty text field is left
    out. Raises GxappError if the app cannot be built.
    """
    for error in (gxapp_builder.name_error(name, 'app name'), gxapp_builder.version_error(version, 'version')):
        if error:
            raise GxappError(error)
    plugin_name = name + '_Branding'
    error = gxapp_builder.name_error(plugin_name, 'plugin name')
    if error:
        raise GxappError(error + '. It is the app name followed by _Branding, so shorten the app name')
    if not title.strip():
        raise GxappError('the title must not be empty')
    if not icon or not logo:
        raise GxappError('give an icon and a logo')
    if brand_color and not _COLOR_RE.fullmatch(brand_color):
        raise GxappError('the brand color %r must be #RRGGBB, for example #5A189A' % brand_color)

    warnings = []
    if bool(brand_icon) != bool(brand_wordmark):
        given, missing = ('--brand-icon', '--brand-wordmark') if brand_icon else ('--brand-wordmark', '--brand-icon')
        warnings.append('%s is ignored without %s: the start-up screen shows both or neither' % (given, missing))
        brand_icon = brand_wordmark = None

    # rcc stores each file's modification time. These files are new, so they get the current time.
    modified_ms = int(time.time() * 1000)
    files = []

    def add_image(option, image, resource_stem):
        resource_name = _image(option, image, resource_stem)
        files.append((resource_name, image[1], modified_ms))
        return qml_string(resource_name)

    installer = [('icon', add_image('--icon', icon, 'icon'))]
    if wordmark:
        installer.append(('wordmark', add_image('--wordmark', wordmark, 'wordmark')))
    installer += [('logo', add_image('--logo', logo, 'logo')), ('title', qml_string(title))]
    for property_name, value in (('contactName', contact_name), ('phone', phone), ('email', email),
                                 ('website', website)):
        if value:
            installer.append((property_name, qml_string(value)))
    files.append(('Installer.qml', _qml_file('Installer', ('QtQml', 'Victron.Branding'), installer), modified_ms))

    branding = []
    if brand_color:
        branding.append(('color_brand', qml_string(brand_color)))
        branding.append(('color_info', qml_string(brand_color)))
    if brand_icon:
        branding.append(('splash_logo_icon', add_image('--brand-icon', brand_icon, 'brand_icon')))
        branding.append(('splash_logo_text', add_image('--brand-wordmark', brand_wordmark, 'brand_wordmark')))
    integrations = []
    compiler = branding_compiler.plugin_compiler()
    if branding:
        files.append(('Branding.qml', _qml_file('Branding', ('Victron.Branding',), branding), modified_ms))
        integrations.append({
            'type': branding_compiler.BRANDING_INTEGRATION_TYPE,
            'url': compiler.resource_url(plugin_name, 'Branding.qml'),
        })
    integrations.append(branding_compiler.installer_integration(plugin_name, 'Installer.qml'))

    required_version = branding_compiler.required_branding_version(
        branding_compiler.load_branding_property_list(), [property_name for property_name, _ in branding],
        has_installer=True)
    resource = base64.b64encode(branding_compiler.reimpl_qt_rcc_from_memory(plugin_name, files)).decode('ascii')
    plugin = compiler.compiled_json_text(plugin_name, version, '', '', [], integrations, resource, '',
                                         required_version).encode('utf-8')
    data, gxapp_warnings = gxapp_builder.build_gxapp(name, version, title, (plugin_name + '.json', plugin))
    return data, warnings + gxapp_warnings


def _read(path, what):
    try:
        with open(path, 'rb') as file:
            return file.read()
    except OSError as e:
        raise GxappError('cannot read the %s %s: %s' % (what, path, e.strerror or e))


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog='gui-v2-branding-gxapp-builder',
        description='Builds a .gxapp file with an installer\'s details and, optionally, a brand color '
                    'and start-up logos. Images are .svg or .png files.')
    parser.add_argument('-n', '--name', required=True,
                        help='The app name: a letter, then letters, digits and underscores, at most 55 '
                             'characters. The script writes <name>.gxapp, with the plugin <name>_Branding')
    parser.add_argument('-v', '--version', default='1.0',
                        help='The app and plugin version, major.minor (default: 1.0)')
    parser.add_argument('-t', '--title', required=True, help='The company name, and the app title')
    parser.add_argument('--icon', metavar='FILE', required=True, help='The square status-bar icon')
    parser.add_argument('--logo', metavar='FILE', required=True,
                        help='The installer dialog logo, 48 pixels tall and no wider than 200, in one color')
    parser.add_argument('--wordmark', metavar='FILE', default='',
                        help='Shown instead of the icon on a 5 inch or 7 inch screen, 128 by 32 pixels')
    parser.add_argument('--contact-name', default='', help='The contact name in the installer dialog')
    parser.add_argument('--phone', default='', help='The phone number in the installer dialog')
    parser.add_argument('--email', default='', help='The email address in the installer dialog')
    parser.add_argument('--website', default='', help='The website in the installer dialog')
    parser.add_argument('--brand-color', default='',
                        help='The brand color, #RRGGBB, for color_brand and color_info. '
                             'Adds a Branding integration')
    parser.add_argument('--brand-icon', metavar='FILE', default='',
                        help='The start-up screen icon, on a 285 by 54 canvas, at the left. '
                             'Give --brand-wordmark too. Adds a Branding integration')
    parser.add_argument('--brand-wordmark', metavar='FILE', default='',
                        help='The start-up screen wordmark, on a 285 by 54 canvas, to the right of the '
                             'icon. Give --brand-icon too. Adds a Branding integration')
    args = parser.parse_args(argv)

    try:
        def image(path, what):
            return (os.path.basename(path), _read(path, what)) if path else None

        data, warnings = build_branding_gxapp(
            args.name, args.version, args.title, image(args.icon, 'icon'), image(args.logo, 'logo'),
            image(args.wordmark, 'wordmark'), args.contact_name, args.phone, args.email, args.website,
            args.brand_color, image(args.brand_icon, 'brand icon'),
            image(args.brand_wordmark, 'brand wordmark'))
    except GxappError as e:
        print('ERROR: %s' % e, file=sys.stderr)
        return 1
    for warning in warnings:
        print('WARNING: %s' % warning, file=sys.stderr)

    output = args.name + '.gxapp'
    try:
        with open(output, 'wb') as file:
            file.write(data)
    except OSError as e:
        print('ERROR: cannot write %s: %s' % (output, e.strerror or e), file=sys.stderr)
        return 1
    print('wrote %s' % output)
    return 0


if __name__ == '__main__':
    sys.exit(main())
