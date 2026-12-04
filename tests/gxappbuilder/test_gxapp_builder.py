#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/gui-v2-gxapp-builder.py: the files it packs into a .gxapp, and the apps and
# compiled plugins that it rejects. The .gxapp files are built in memory.

import base64
import contextlib
import hashlib
import importlib.util
import io
import json
import os
import sys
import unittest
import zipfile
from unittest.mock import mock_open, patch

TOOLS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools')

# Do not leave a __pycache__ directory in the source tree.
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('gxappbuilder', os.path.join(TOOLS_DIR, 'gui-v2-gxapp-builder.py'))
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)

BRANDING = 6
INSTALLER = 7
SETTINGS = 1


def plugin(name, types, file_name=None, **fields):
    """Returns a (file name, contents) pair of a compiled plugin with integrations of these types."""
    data = {
        'name': name,
        'version': '1.0',
        'integrations': [{'type': t, 'url': 'qrc:/%s/File.qml' % name} for t in types],
        'resource': base64.b64encode(b'resource data').decode('ascii'),
    }
    data.update(fields)
    data = {key: value for key, value in data.items() if value is not None}
    return (file_name or name + '.json', json.dumps(data).encode('utf-8'))


def build(branding=None, ui=None, name='Example', version='1.0', title='Example app', **kwargs):
    return builder.build_gxapp(name, version, title, branding, ui, **kwargs)


def unzip(data):
    return zipfile.ZipFile(io.BytesIO(data))


class BuildTest(unittest.TestCase):
    def test_branding_and_ui_plugins(self):
        branding = plugin('Example_Branding', [BRANDING, INSTALLER])
        ui = plugin('Example_UiMods', [SETTINGS])
        data, warnings = build(branding, ui, version='1.2', license_data=b'license text',
                               description='An example', organization='Victron Energy',
                               support='https://example.com', min_venus_os='3.70')
        self.assertEqual(warnings, [])

        outer = unzip(data)
        self.assertEqual(outer.namelist(), ['gxapp.json', 'SHA256SUMS', 'Example.zip', 'LICENSE'])
        self.assertEqual(json.loads(outer.read('gxapp.json')), {
            'schemaVersion': '1.0',
            'name': 'Example',
            'version': '1.2',
            'title': 'Example app',
            'description': 'An example',
            'organization': 'Victron Energy',
            'support': 'https://example.com',
            'minVenusOs': '3.70',
            'components': {
                'gui-v2': ['Example_Branding.json', 'Example_UiMods.json'],
                'custom-branding': {'gui-v2': 'Example_Branding.json'},
            },
        })
        self.assertEqual(outer.read('LICENSE'), b'license text')

        inner = unzip(outer.read('Example.zip'))
        self.assertEqual(inner.namelist(), [
            'gui-v2/Example_Branding.json', 'gui-v2/Example_UiMods.json', 'custom-branding/Example.json'])
        self.assertEqual(inner.read('gui-v2/Example_Branding.json'), branding[1])
        self.assertEqual(inner.read('gui-v2/Example_UiMods.json'), ui[1])
        self.assertEqual(json.loads(inner.read('custom-branding/Example.json')),
                         {'gui-v2': 'Example_Branding.json'})

        self.assertEqual(outer.read('SHA256SUMS').decode('ascii'), ''.join(
            '%s  %s\n' % (hashlib.sha256(outer.read(path)).hexdigest(), path)
            for path in ('gxapp.json', 'Example.zip', 'LICENSE')))

    def test_ui_plugin_only(self):
        data, warnings = build(ui=plugin('Example_UiMods', [SETTINGS]))
        self.assertEqual(warnings, [])
        outer = unzip(data)
        self.assertEqual(outer.namelist(), ['gxapp.json', 'SHA256SUMS', 'Example.zip'])
        self.assertEqual(json.loads(outer.read('gxapp.json')), {
            'schemaVersion': '1.0',
            'name': 'Example',
            'version': '1.0',
            'title': 'Example app',
            'components': {'gui-v2': ['Example_UiMods.json'], 'custom-branding': {}},
        })
        self.assertEqual(unzip(outer.read('Example.zip')).namelist(), ['gui-v2/Example_UiMods.json'])
        self.assertEqual(outer.read('SHA256SUMS').decode('ascii'), ''.join(
            '%s  %s\n' % (hashlib.sha256(outer.read(path)).hexdigest(), path)
            for path in ('gxapp.json', 'Example.zip')))

    def test_installer_plugin_is_a_branding_plugin(self):
        data, _ = build(branding=plugin('Example_Installer', [INSTALLER]))
        outer = unzip(data)
        self.assertEqual(json.loads(outer.read('gxapp.json'))['components'], {
            'gui-v2': ['Example_Installer.json'],
            'custom-branding': {'gui-v2': 'Example_Installer.json'},
        })
        self.assertEqual(unzip(outer.read('Example.zip')).namelist(),
                         ['gui-v2/Example_Installer.json', 'custom-branding/Example.json'])

    def test_warns_about_a_plugin_name_without_the_app_name(self):
        data, warnings = build(ui=plugin('Other_UiMods', [SETTINGS]))
        self.assertEqual(len(warnings), 1)
        self.assertIn('Other_UiMods', warnings[0])
        self.assertEqual(unzip(unzip(data).read('Example.zip')).namelist(), ['gui-v2/Other_UiMods.json'])


class RejectTest(unittest.TestCase):
    def assertRejected(self, **kwargs):
        with self.assertRaises(builder.GxappError):
            build(**kwargs)

    def test_needs_a_plugin(self):
        self.assertRejected()

    def test_app_fields(self):
        ui = plugin('Example_UiMods', [SETTINGS])
        build(ui=ui, name='Example_App')
        for kwargs in ({'name': 'Example-App'}, {'name': '1Example'}, {'name': 'E' * 65}, {'name': ''},
                       {'version': '1'}, {'version': 'v1.0'}, {'version': '1.0.1'}, {'version': ''},
                       {'min_venus_os': 'v3.70'}, {'min_venus_os': '3.70.1'},
                       {'title': ''}, {'title': '  '}):
            with self.subTest(**kwargs):
                self.assertRejected(ui=ui, **kwargs)

    def test_plugin_names(self):
        build(ui=plugin('Example_Ui_Mods', [SETTINGS]))
        for ui in (plugin('Example-UiMods', [SETTINGS]),
                   plugin('Example_UiMods', [SETTINGS], file_name='Example_Other.json'),
                   plugin('Example_UiMods', [SETTINGS], file_name='example_uimods.json'),
                   plugin('Example_UiMods', [SETTINGS], file_name='Example_UiMods'),
                   plugin('', [SETTINGS], file_name='Example_UiMods.json')):
            with self.subTest(file_name=ui[0]):
                self.assertRejected(ui=ui)

    def test_branding_plugin_has_only_branding_and_installer_integrations(self):
        for types in ([], [SETTINGS], [BRANDING, SETTINGS], [INSTALLER, SETTINGS]):
            with self.subTest(types=types):
                self.assertRejected(branding=plugin('Example_Branding', types))

    def test_ui_plugin_has_no_branding_or_installer_integration(self):
        for types in ([BRANDING], [INSTALLER], [SETTINGS, BRANDING]):
            with self.subTest(types=types):
                self.assertRejected(ui=plugin('Example_UiMods', types))

    def test_plugins_have_different_names(self):
        self.assertRejected(branding=plugin('Example_Mods', [BRANDING]), ui=plugin('Example_Mods', [SETTINGS]))

    def test_compiled_plugin_contents(self):
        for ui in (('Example_UiMods.json', b'not json'),
                   ('Example_UiMods.json', b'\xff\xfe'),
                   ('Example_UiMods.json', b'[]'),
                   plugin('Example_UiMods', [SETTINGS], version=None),
                   plugin('Example_UiMods', [SETTINGS], version=''),
                   plugin('Example_UiMods', [SETTINGS], resource=None),
                   plugin('Example_UiMods', [SETTINGS], resource=''),
                   plugin('Example_UiMods', [SETTINGS], resource='not base64!'),
                   plugin('Example_UiMods', [SETTINGS], integrations=None),
                   plugin('Example_UiMods', [SETTINGS], integrations={})):
            with self.subTest(contents=ui[1]):
                self.assertRejected(ui=ui)


class MainTest(unittest.TestCase):
    def test_writes_the_gxapp(self):
        branding_path = os.path.join('plugins', 'Example_Branding.json')
        files = {branding_path: plugin('Example_Branding', [BRANDING])[1], 'LICENSE.txt': b'license text'}
        opened = mock_open()
        with patch.object(builder, '_read', side_effect=lambda path, what: files[path]), \
                patch('builtins.open', opened), contextlib.redirect_stdout(io.StringIO()):
            result = builder.main(['--name', 'Example', '--version', '1.0', '--title', 'Example app',
                                   '--branding-plugin', branding_path, '--license', 'LICENSE.txt'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('Example.gxapp', 'wb')
        outer = unzip(opened().write.call_args[0][0])
        self.assertEqual(outer.read('LICENSE'), b'license text')
        self.assertEqual(unzip(outer.read('Example.zip')).read('gui-v2/Example_Branding.json'),
                         files[branding_path])

    def test_error_writes_nothing(self):
        opened = mock_open()
        with patch('builtins.open', opened), contextlib.redirect_stderr(io.StringIO()) as stderr:
            result = builder.main(['--name', 'Example-App', '--version', '1.0', '--title', 'Example app'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('Example-App', stderr.getvalue())


if __name__ == '__main__':
    unittest.main()
