#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Packs compiled gui-v2 UI plugins into a .gxa file, an app for a GX device. Compile the plugins
# first with gui-v2-plugin-compiler.py. This script needs only Python 3.
#
# <AppId>.gxa is a zip file that holds, in this order:
#   gxapp.json      the app: its details and its components
#   LICENSE         the license
#   <AppId>.zip     the components: gui-v2/<plugin name>.json for each compiled plugin, unchanged
#   SHA256SUMS      the SHA-256 of gxapp.json, LICENSE and <AppId>.zip
# See .github/gui-plugins.md.

import argparse
import base64
import hashlib
import io
import json
import os
import re
import sys
import zipfile

SCHEMA_VERSION = '1.0'
MANIFEST_NAME = 'gxapp.json'
BRANDING_INTEGRATION_TYPE = 6
# Fixed, so the same input gives the same file.
DATE = (2026, 1, 1, 0, 0, 0)

# An app ID, and each part of a plugin name, <AppId>.<PluginName>.
# See GuiPluginLoader::checkPluginName().
_NAME_PART = r'[A-Za-z][A-Za-z0-9]{0,31}'
_APP_ID_RE = re.compile(_NAME_PART)
_PLUGIN_NAME_RE = re.compile(r'%s\.%s' % (_NAME_PART, _NAME_PART))
_VERSION_RE = re.compile(r'v?[0-9]+(\.[0-9]+)+(~[A-Za-z]*[0-9]+)?')
VERSION_EXAMPLES = '1.0, 3.81.46, v3.81, v3.81~46 or v3.81~beta4'

# The optional gxapp.json fields, each with the name of the option that gives it.
OPTIONAL_FIELDS = (
    ('MinVenusOs', 'min_venus_os'),
    ('Description', 'description'),
    ('Company', 'company'),
    ('CompanyAddress', 'company_address'),
    ('Contact', 'contact'),
    ('Email', 'email'),
    ('Website', 'website'),
    ('Phone', 'phone'),
)

# venus-app-manager refuses an app whose text is longer than this, in characters, in any of these
# options. It also refuses a description of more than one line.
TEXT_MAX_LENGTHS = (
    ('appname', 64),
    ('description', 256),
    ('company', 64),
    ('contact', 64),
    ('email', 254),
    ('website', 256),
)

# The integration types that gui-v2 loads: 1 to 5 for UI plugins, and BRANDING_INTEGRATION_TYPE.
# See GuiPluginLoader::IntegrationType.
_INTEGRATION_TYPES = range(1, BRANDING_INTEGRATION_TYPE + 1)
_DEVICE_LIST_SETTINGS_PAGE = 2
_NAVIGATION_PAGE = 3
_QUICK_ACCESS_PANE = 4
_QUICK_ACCESS_PANE_CARD = 5
# GuiPluginLoader::QuickAccessPaneCardType: ControlsCard and SwitchesCard.
_CARD_TYPES = (1, 2)


class PackageError(Exception):
    """A problem that stops the build."""


def app_id_error(app_id):
    """Returns an error if app_id is not a valid app ID, or None."""
    if _APP_ID_RE.fullmatch(app_id):
        return None
    return ('app ID %r must start with a letter, contain only letters and digits, '
            'and be at most 32 characters' % app_id)


def plugin_name_error(name):
    """Returns an error if name is not a valid plugin name, or None."""
    if _PLUGIN_NAME_RE.fullmatch(name):
        return None
    return ('plugin name %r must be <AppId>.<PluginName>, where each part starts with a letter, '
            'contains only letters and digits, and is at most 32 characters' % name)


def version_error(version, what):
    """Returns an error if version is not a valid version, or None."""
    if _VERSION_RE.fullmatch(version):
        return None
    return '%s %r must be like %s' % (what, version, VERSION_EXAMPLES)


def app_errors(app_id, app_name, version, license_data, optional):
    """Returns the problems with an app's ID, name, version and license, and with its optional
    gxapp.json fields, given by option name as for manifest()."""
    errors = [app_id_error(app_id), version_error(version, 'version')]
    min_venus_os = optional.get('min_venus_os', '')
    if min_venus_os:
        errors.append(version_error(min_venus_os, 'minimum Venus OS version'))
    if not app_name.strip():
        errors.append('the app name must not be empty')
    texts = dict(optional, appname=app_name)
    for option, max_length in TEXT_MAX_LENGTHS:
        if len(texts.get(option) or '') > max_length:
            errors.append('--%s must be at most %d characters' % (option.replace('_', '-'), max_length))
    description = optional.get('description') or ''
    if '\n' in description or '\r' in description:
        errors.append('--description must be one line')
    if not license_data:
        errors.append('give a license file that is not empty')
    return [error for error in errors if error]


def _json_int(value):
    """Returns value as an int, as gui-v2 reads it from JSON, or None if it is not a whole number."""
    # bool is an int in Python, but not in JSON.
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value
    if isinstance(value, float) and value.is_integer():
        return int(value)
    return None


def _has_text(integration, key):
    value = integration.get(key)
    return isinstance(value, str) and bool(value)


def integration_error(integration):
    """Returns why gui-v2 ignores an integration, or None. A navigation page's location and file
    name are not checked. See GuiPluginLoader::parseIntegrations()."""
    if not isinstance(integration, dict) or not _has_text(integration, 'url'):
        return 'has no url'
    if 'type' not in integration:
        return 'has no type'
    integration_type = _json_int(integration.get('type'))
    if integration_type not in _INTEGRATION_TYPES:
        return ('has the type %s, but the type must be an integer from %d to %d'
                % (json.dumps(integration.get('type')), _INTEGRATION_TYPES[0], _INTEGRATION_TYPES[-1]))
    if integration_type == _DEVICE_LIST_SETTINGS_PAGE and not (
            _has_text(integration, 'productId') and _has_text(integration, 'title')):
        return 'has the type %d, which needs a productId and a title' % integration_type
    if integration_type in (_NAVIGATION_PAGE, _QUICK_ACCESS_PANE) and not _has_text(integration, 'icon'):
        return 'has the type %d, which needs an icon' % integration_type
    if integration_type == _QUICK_ACCESS_PANE_CARD and _json_int(integration.get('cardType')) not in _CARD_TYPES:
        return 'has the type %d, which needs a cardType of %s' % (
            integration_type, ' or '.join(str(card_type) for card_type in _CARD_TYPES))
    return None


def read_plugin(file_name, data, kind, app_id):
    """Checks that data is a compiled plugin of the app app_id that gui-v2 can load, and returns
    its name and the type of each of its integrations.

    file_name is the name of the plugin's file, and kind is how to name the plugin in an error.
    Raises PackageError if the plugin cannot be packed.
    """
    try:
        plugin = json.loads(data.decode('utf-8'))
    except (UnicodeDecodeError, ValueError) as e:
        raise PackageError('%s %s is not a compiled plugin: %s' % (kind, file_name, e))
    if not isinstance(plugin, dict):
        raise PackageError('%s %s is not a compiled plugin' % (kind, file_name))

    name = plugin.get('name')
    if not isinstance(name, str) or not name:
        raise PackageError('%s %s has no name' % (kind, file_name))
    error = plugin_name_error(name)
    if error:
        raise PackageError('%s %s: %s' % (kind, file_name, error))
    if not name.startswith(app_id + '.'):
        raise PackageError('%s %s: the plugin name %s must start with the app ID, %s, and a dot'
                           % (kind, file_name, name, app_id))
    if file_name != name + '.json':
        raise PackageError('%s %s must be named %s.json, after the plugin name in it' % (kind, file_name, name))

    # gui-v2 ignores a plugin without these.
    version = plugin.get('version')
    if not isinstance(version, str) or not version:
        raise PackageError('%s %s has no version' % (kind, file_name))
    resource = plugin.get('resource')
    try:
        decoded = base64.b64decode(resource) if isinstance(resource, str) else b''
    except ValueError:
        decoded = b''
    if not decoded:
        raise PackageError('%s %s has no resource data' % (kind, file_name))
    integrations = plugin.get('integrations')
    if not isinstance(integrations, list) or not integrations:
        raise PackageError('%s %s has no integrations' % (kind, file_name))
    for index, integration in enumerate(integrations):
        error = integration_error(integration)
        if error:
            raise PackageError('%s %s: the integration at index %d %s' % (kind, file_name, index, error))

    return name, [_json_int(integration['type']) for integration in integrations]


def check_ui_plugin(file_name, data, app_id):
    """Checks a compiled UI plugin, and returns its name. Raises PackageError if it cannot be packed."""
    name, types = read_plugin(file_name, data, 'UI plugin', app_id)
    if BRANDING_INTEGRATION_TYPE in types:
        raise PackageError('UI plugin %s has a Branding integration. A .gxa file cannot hold a custom '
                           'branding plugin' % file_name)
    return name


def plugin_path(plugin_name):
    """Returns the path of a compiled plugin in <AppId>.zip."""
    return 'gui-v2/%s.json' % plugin_name


def manifest(app_id, app_name, version, **optional):
    """Returns the app's gxapp.json fields, without its components.

    optional gives the optional fields by option name, for example company='Victron Energy'.
    An empty optional field is left out.
    """
    fields = {
        'AppName': app_name,
        'AppId': app_id,
        'Version': version,
        'SchemaVersion': SCHEMA_VERSION,
    }
    for key, option in OPTIONAL_FIELDS:
        value = optional.pop(option, '')
        if value:
            fields[key] = value
    if optional:
        raise TypeError('unknown gxapp.json fields: %s' % ', '.join(sorted(optional)))
    return fields


def json_bytes(value):
    return (json.dumps(value, indent=4, ensure_ascii=False) + '\n').encode('utf-8')


def _add(archive, path, data):
    info = zipfile.ZipInfo(path, DATE)
    info.compress_type = zipfile.ZIP_DEFLATED
    # 3 is Unix. The mode below is only meaningful in a file made on Unix.
    info.create_system = 3
    info.external_attr = 0o100644 << 16
    archive.writestr(info, data)


def pack(app_manifest, component_files, license_data):
    """Returns the contents of an app file.

    app_manifest is written as gxapp.json, and component_files, a list of (path, contents) pairs,
    are packed into <AppId>.zip. license_data is the contents of the license.
    """
    app_id = app_manifest['AppId']
    inner = io.BytesIO()
    with zipfile.ZipFile(inner, 'w') as archive:
        for path, data in component_files:
            _add(archive, path, data)

    files = [(MANIFEST_NAME, json_bytes(app_manifest)), ('LICENSE', license_data),
             (app_id + '.zip', inner.getvalue())]
    sums = ''.join('%s  %s\n' % (hashlib.sha256(data).hexdigest(), path) for path, data in files)

    outer = io.BytesIO()
    with zipfile.ZipFile(outer, 'w') as archive:
        for path, data in files:
            _add(archive, path, data)
        _add(archive, 'SHA256SUMS', sums.encode('ascii'))
    return outer.getvalue()


def build_gxa(app_id, app_name, version, ui_plugins, license_data, **optional):
    """Returns the .gxa file's contents.

    ui_plugins is a list of (file name, contents) pairs of compiled plugins. license_data is the
    contents of the license. optional gives the optional gxapp.json fields, as for manifest().
    Raises PackageError if the app cannot be built.
    """
    errors = app_errors(app_id, app_name, version, license_data, optional)
    if not ui_plugins:
        errors.append('give a UI plugin')
    if errors:
        raise PackageError('; '.join(errors))

    plugin_names = []
    component_files = []
    for file_name, data in ui_plugins:
        plugin_name = check_ui_plugin(file_name, data, app_id)
        if plugin_name in plugin_names:
            raise PackageError('UI plugin %s is given more than once' % plugin_name)
        plugin_names.append(plugin_name)
        component_files.append((plugin_path(plugin_name), data))
    app_manifest = manifest(app_id, app_name, version, **optional)
    app_manifest['Components'] = {'Gui': plugin_names}
    return pack(app_manifest, component_files, license_data)


def read_file(path, what):
    try:
        with open(path, 'rb') as file:
            return file.read()
    except OSError as e:
        raise PackageError('cannot read the %s %s: %s' % (what, path, e.strerror or e))


def write_file(path, data):
    """Writes data to path, and returns 0, or prints why it could not and returns 1."""
    try:
        with open(path, 'wb') as file:
            file.write(data)
    except OSError as e:
        print('ERROR: cannot write %s: %s' % (path, e.strerror or e), file=sys.stderr)
        return 1
    print('wrote %s' % path)
    return 0


def output_path(path, extension):
    """Returns path, with extension added if path has no extension. Raises PackageError if path
    has another extension."""
    given = os.path.splitext(path)[1]
    if not given:
        return path + extension
    if given != extension:
        raise PackageError('the output file %s must end in %s' % (path, extension))
    return path


def add_app_arguments(parser, version_default=None):
    """Adds the options that every app file has. The version is required unless version_default
    is given."""
    parser.add_argument('--appid', required=True,
                        help='The app ID: a letter, then letters and digits, at most 32 characters. '
                             'Each plugin name is the app ID, a dot and the plugin\'s own name')
    parser.add_argument('--appname', required=True, help='The app name, as shown to the user')
    if version_default is None:
        parser.add_argument('-v', '--version', required=True,
                            help='The app version, like %s' % VERSION_EXAMPLES)
    else:
        parser.add_argument('-v', '--version', default=version_default,
                            help='The app version, like %s (default: %s)' % (VERSION_EXAMPLES, version_default))
    parser.add_argument('-l', '--license', metavar='FILE', required=True, help='The license, packed as LICENSE')
    parser.add_argument('--description', default='', help='A description of the app')
    parser.add_argument('--company', default='', help='The name of the company that makes the app')
    parser.add_argument('--company-address', default='', help='The company address')
    parser.add_argument('--contact', default='', help='A contact name')
    parser.add_argument('--email', default='', help='A contact email address')
    parser.add_argument('--website', default='', help='The company website')
    parser.add_argument('--phone', default='', help='A contact phone number')
    parser.add_argument('--min-venus-os', default='',
                        help='The minimum Venus OS version, like %s' % VERSION_EXAMPLES)


def optional_fields(args):
    """Returns the optional gxapp.json fields from the parsed options, by option name."""
    return {option: getattr(args, option) for _, option in OPTIONAL_FIELDS}


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog='gui-v2-gxa-builder',
        description='Packs compiled gui-v2 UI plugins into a .gxa file.')
    add_app_arguments(parser)
    parser.add_argument('-u', '--ui-plugin', metavar='FILE', required=True, action='append',
                        help='A compiled plugin of this app, with no Branding integration. Give this '
                             'option once for each plugin')
    parser.add_argument('-o', '--output', metavar='FILE', default='',
                        help='The file to write, ending in .gxa, which is added if the name has no '
                             'extension (default: <app ID>.gxa)')
    args = parser.parse_args(argv)

    try:
        output = output_path(args.output, '.gxa') if args.output else args.appid + '.gxa'
        ui_plugins = [(os.path.basename(path), read_file(path, 'UI plugin')) for path in args.ui_plugin]
        license_data = read_file(args.license, 'license')
        data = build_gxa(args.appid, args.appname, args.version, ui_plugins, license_data, **optional_fields(args))
    except PackageError as e:
        print('ERROR: %s' % e, file=sys.stderr)
        return 1
    return write_file(output, data)


if __name__ == '__main__':
    sys.exit(main())
