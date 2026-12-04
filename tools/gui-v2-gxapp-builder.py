#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Packs compiled gui-v2 plugins into a .gxapp file: a branding plugin, a UI plugin, or one of each.
# Compile each plugin first with gui-v2-plugin-compiler.py. This script needs only Python 3.
#
# <name>.gxapp is a zip file that holds:
#   gxapp.json      the app: identity and components
#   SHA256SUMS      the SHA-256 of gxapp.json, <name>.zip and LICENSE
#   <name>.zip      the components:
#                     gui-v2/<plugin name>.json     each compiled plugin, unchanged
#                     custom-branding/<name>.json   only with a branding plugin
#   LICENSE         only if given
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
# A plugin with either integration is the app's branding plugin.
BRANDING_INTEGRATION_TYPE = 6
INSTALLER_INTEGRATION_TYPE = 7
# Fixed, so the same input gives the same file.
DATE = (2026, 1, 1, 0, 0, 0)

# The app name follows the plugin name rule. See GuiPluginLoader::checkPluginName().
_NAME_RE = re.compile(r'[A-Za-z][A-Za-z0-9_]{0,63}')
_VERSION_RE = re.compile(r'[0-9]+\.[0-9]+')


class GxappError(Exception):
    """A problem that stops the build."""


def name_error(name, what):
    """Returns an error if name is not a valid app or plugin name, or None."""
    if _NAME_RE.fullmatch(name):
        return None
    return ('%s %r must start with a letter, contain only letters, digits and underscores, '
            'and be at most 64 characters' % (what, name))


def version_error(version, what):
    """Returns an error if version is not major.minor, or None."""
    if _VERSION_RE.fullmatch(version):
        return None
    return '%s %r must be major.minor, for example 1.0' % (what, version)


def check_plugin(file_name, data, branding):
    """Checks a compiled plugin, and returns its name.

    file_name is the name of the plugin's file, and data is its contents. branding says whether it
    was given as the branding plugin. Raises GxappError if the plugin cannot be packed.
    """
    kind = 'branding plugin' if branding else 'UI plugin'
    try:
        plugin = json.loads(data.decode('utf-8'))
    except (UnicodeDecodeError, ValueError) as e:
        raise GxappError('%s %s is not a compiled plugin: %s' % (kind, file_name, e))
    if not isinstance(plugin, dict):
        raise GxappError('%s %s is not a compiled plugin' % (kind, file_name))

    name = plugin.get('name')
    if not isinstance(name, str) or not name:
        raise GxappError('%s %s has no name' % (kind, file_name))
    error = name_error(name, 'plugin name')
    if error:
        raise GxappError('%s %s: %s' % (kind, file_name, error))
    if file_name != name + '.json':
        raise GxappError('%s %s must be named %s.json, after the plugin name in it' % (kind, file_name, name))

    # gui-v2 ignores a plugin without these.
    version = plugin.get('version')
    if not isinstance(version, str) or not version:
        raise GxappError('%s %s has no version' % (kind, file_name))
    resource = plugin.get('resource')
    try:
        decoded = base64.b64decode(resource) if isinstance(resource, str) else b''
    except ValueError:
        decoded = b''
    if not decoded:
        raise GxappError('%s %s has no resource data' % (kind, file_name))
    integrations = plugin.get('integrations')
    if not isinstance(integrations, list):
        raise GxappError('%s %s has no integrations list' % (kind, file_name))

    types = [integration.get('type') if isinstance(integration, dict) else None
             for integration in integrations]
    branding_types = [t for t in types if t in (BRANDING_INTEGRATION_TYPE, INSTALLER_INTEGRATION_TYPE)]
    if branding:
        if not branding_types:
            raise GxappError('branding plugin %s has no Branding or Installer integration' % file_name)
        if len(branding_types) != len(types):
            raise GxappError('branding plugin %s may have only Branding and Installer integrations'
                             % file_name)
    elif branding_types:
        raise GxappError('UI plugin %s has a Branding or Installer integration, so it is a branding '
                         'plugin' % file_name)
    return name


def _json_bytes(value):
    return (json.dumps(value, indent=4, ensure_ascii=False) + '\n').encode('utf-8')


def _add(archive, path, data):
    info = zipfile.ZipInfo(path, DATE)
    info.compress_type = zipfile.ZIP_DEFLATED
    # 3 is Unix. The mode below is only meaningful in a file made on Unix.
    info.create_system = 3
    info.external_attr = 0o100644 << 16
    archive.writestr(info, data)


def build_gxapp(name, version, title, branding_plugin=None, ui_plugin=None, license_data=None,
                description='', organization='', support='', min_venus_os=''):
    """Returns the .gxapp file's contents, and a list of warnings.

    branding_plugin and ui_plugin are each None, or a (file name, contents) pair of a compiled
    plugin. license_data is None, or the contents of the license. An empty optional field is left
    out of gxapp.json. Raises GxappError if the app cannot be built.
    """
    errors = [name_error(name, 'app name'), version_error(version, 'version')]
    if min_venus_os:
        errors.append(version_error(min_venus_os, 'minimum Venus OS version'))
    if not title.strip():
        errors.append('the title must not be empty')
    if not branding_plugin and not ui_plugin:
        errors.append('give a branding plugin, a UI plugin, or both')
    errors = [error for error in errors if error]
    if errors:
        raise GxappError('; '.join(errors))

    warnings = []
    plugins = []
    for plugin, branding in ((branding_plugin, True), (ui_plugin, False)):
        if plugin:
            plugin_name = check_plugin(plugin[0], plugin[1], branding)
            if not plugin_name.startswith(name):
                warnings.append('plugin name %s should start with the app name, %s' % (plugin_name, name))
            plugins.append(plugin)
    if len(plugins) == 2 and plugins[0][0] == plugins[1][0]:
        raise GxappError('the branding plugin and the UI plugin must have different names')

    custom_branding = {'gui-v2': branding_plugin[0]} if branding_plugin else {}
    manifest = {
        'schemaVersion': SCHEMA_VERSION,
        'name': name,
        'version': version,
        'title': title,
    }
    for key, value in (('description', description), ('organization', organization),
                       ('support', support), ('minVenusOs', min_venus_os)):
        if value:
            manifest[key] = value
    manifest['components'] = {
        'gui-v2': [file_name for file_name, _ in plugins],
        'custom-branding': custom_branding,
    }

    inner = io.BytesIO()
    with zipfile.ZipFile(inner, 'w') as archive:
        for file_name, data in plugins:
            _add(archive, 'gui-v2/' + file_name, data)
        if custom_branding:
            _add(archive, 'custom-branding/%s.json' % name, _json_bytes(custom_branding))

    files = [('gxapp.json', _json_bytes(manifest)), (name + '.zip', inner.getvalue())]
    if license_data is not None:
        files.append(('LICENSE', license_data))
    sums = ''.join('%s  %s\n' % (hashlib.sha256(data).hexdigest(), path) for path, data in files)

    outer = io.BytesIO()
    with zipfile.ZipFile(outer, 'w') as archive:
        _add(archive, files[0][0], files[0][1])
        _add(archive, 'SHA256SUMS', sums.encode('ascii'))
        for path, data in files[1:]:
            _add(archive, path, data)
    return outer.getvalue(), warnings


def _read(path, what):
    try:
        with open(path, 'rb') as file:
            return file.read()
    except OSError as e:
        raise GxappError('cannot read the %s %s: %s' % (what, path, e.strerror or e))


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog='gui-v2-gxapp-builder',
        description='Packs compiled gui-v2 plugins into a .gxapp file. '
                    'Give a branding plugin, a UI plugin, or both.')
    parser.add_argument('-n', '--name', required=True,
                        help='The app name: a letter, then letters, digits and underscores, at most 64 '
                             'characters. Each plugin name should start with it')
    parser.add_argument('-v', '--version', required=True, help='The app version, major.minor, for example 1.0')
    parser.add_argument('-t', '--title', required=True, help='The app title')
    parser.add_argument('--description', default='', help='A description of the app')
    parser.add_argument('--organization', default='', help='The organization that makes the app')
    parser.add_argument('--support', default='', help='An email address or URL for support')
    parser.add_argument('--min-venus-os', default='', help='The minimum Venus OS version, major.minor')
    parser.add_argument('-b', '--branding-plugin', metavar='FILE', default='',
                        help='A compiled plugin with a Branding integration, an Installer integration, '
                             'or both, and no other integrations')
    parser.add_argument('-u', '--ui-plugin', metavar='FILE', default='',
                        help='A compiled plugin with no Branding or Installer integration')
    parser.add_argument('-l', '--license', metavar='FILE', default='', help='The license, packed as LICENSE')
    parser.add_argument('-o', '--output', metavar='FILE', default='',
                        help='The file to write (default: <name>.gxapp)')
    args = parser.parse_args(argv)

    try:
        branding_plugin = ui_plugin = license_data = None
        if args.branding_plugin:
            branding_plugin = (os.path.basename(args.branding_plugin),
                               _read(args.branding_plugin, 'branding plugin'))
        if args.ui_plugin:
            ui_plugin = (os.path.basename(args.ui_plugin), _read(args.ui_plugin, 'UI plugin'))
        if args.license:
            license_data = _read(args.license, 'license')
        data, warnings = build_gxapp(
            args.name, args.version, args.title, branding_plugin, ui_plugin, license_data,
            args.description, args.organization, args.support, args.min_venus_os)
    except GxappError as e:
        print('ERROR: %s' % e, file=sys.stderr)
        return 1
    for warning in warnings:
        print('WARNING: %s' % warning, file=sys.stderr)

    output = args.output or args.name + '.gxapp'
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
