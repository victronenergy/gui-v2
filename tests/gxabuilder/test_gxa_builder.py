#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/gui-v2-gxa-builder.py: the files it packs into a .gxa, and the apps and compiled
# plugins that it rejects. The .gxa files are built in memory.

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
spec = importlib.util.spec_from_file_location('gxabuilder', os.path.join(TOOLS_DIR, 'gui-v2-gxa-builder.py'))
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)

BRANDING = 6
SETTINGS = 1

ALL_OPTIONAL_FIELDS = {
    'min_venus_os': 'v3.70~beta4',
    'description': 'An example',
    'company': 'Example Company',
    'company_address': '1 Example Street, Example Town',
    'contact': 'A. Person',
    'email': 'person@example.com',
    'website': 'https://example.com',
    'phone': '+61 7 1234 5678',
}
LICENSE = b'license text'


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


def build(*ui_plugins, app_id='Example', app_name='Example app', version='1.0', license_data=LICENSE, **kwargs):
    return builder.build_gxa(app_id, app_name, version, list(ui_plugins), license_data, **kwargs)


def unzip(data):
    return zipfile.ZipFile(io.BytesIO(data))


def sums_of(outer):
    return ''.join('%s  %s\n' % (hashlib.sha256(outer.read(path)).hexdigest(), path)
                   for path in ('gxapp.json', 'LICENSE', 'Example.zip'))


class BuildTest(unittest.TestCase):
    def test_all_fields(self):
        ui = plugin('Example.UiMods', [SETTINGS])
        data = build(ui, version='1.2', **ALL_OPTIONAL_FIELDS)

        outer = unzip(data)
        self.assertEqual(outer.namelist(), ['gxapp.json', 'LICENSE', 'Example.zip', 'SHA256SUMS'])
        manifest = json.loads(outer.read('gxapp.json'))
        self.assertEqual(manifest, {
            'AppName': 'Example app',
            'AppId': 'Example',
            'Version': '1.2',
            'SchemaVersion': '1.0',
            'MinVenusOs': 'v3.70~beta4',
            'Description': 'An example',
            'Company': 'Example Company',
            'CompanyAddress': '1 Example Street, Example Town',
            'Contact': 'A. Person',
            'Email': 'person@example.com',
            'Website': 'https://example.com',
            'Phone': '+61 7 1234 5678',
            'Components': {'Gui': ['Example.UiMods']},
        })
        self.assertEqual(outer.read('LICENSE'), LICENSE)

        inner = unzip(outer.read('Example.zip'))
        self.assertEqual(inner.namelist(), ['gui-v2/Example.UiMods.json'])
        self.assertEqual(inner.read('gui-v2/Example.UiMods.json'), ui[1])

        self.assertEqual(outer.read('SHA256SUMS').decode('ascii'), sums_of(outer))

    def test_required_fields_only(self):
        outer = unzip(build(plugin('Example.UiMods', [SETTINGS])))
        self.assertEqual(outer.namelist(), ['gxapp.json', 'LICENSE', 'Example.zip', 'SHA256SUMS'])
        self.assertEqual(json.loads(outer.read('gxapp.json')), {
            'AppName': 'Example app',
            'AppId': 'Example',
            'Version': '1.0',
            'SchemaVersion': '1.0',
            'Components': {'Gui': ['Example.UiMods']},
        })
        self.assertEqual(outer.read('SHA256SUMS').decode('ascii'), sums_of(outer))

    def test_plugins_in_the_order_given(self):
        second = plugin('Example.Second', [SETTINGS])
        first = plugin('Example.First', [SETTINGS])
        outer = unzip(build(second, first))
        self.assertEqual(json.loads(outer.read('gxapp.json'))['Components'],
                         {'Gui': ['Example.Second', 'Example.First']})
        inner = unzip(outer.read('Example.zip'))
        self.assertEqual(inner.namelist(), ['gui-v2/Example.Second.json', 'gui-v2/Example.First.json'])
        self.assertEqual(inner.read('gui-v2/Example.Second.json'), second[1])
        self.assertEqual(inner.read('gui-v2/Example.First.json'), first[1])

    def test_versions(self):
        for version in ('1.0', '3.81.46', 'v3.81', 'v3.81~46', 'v3.81~beta4', '3.81~rc12'):
            with self.subTest(version=version):
                outer = unzip(build(plugin('Example.UiMods', [SETTINGS]), version=version, min_venus_os=version))
                manifest = json.loads(outer.read('gxapp.json'))
                self.assertEqual(manifest['Version'], version)
                self.assertEqual(manifest['MinVenusOs'], version)

    def test_same_input_gives_the_same_file(self):
        ui = plugin('Example.UiMods', [SETTINGS])
        self.assertEqual(build(ui), build(ui))


class RejectTest(unittest.TestCase):
    def assertRejected(self, *ui_plugins, **kwargs):
        with self.assertRaises(builder.PackageError):
            build(*ui_plugins, **kwargs)

    def test_needs_a_plugin(self):
        self.assertRejected()

    def test_needs_a_license(self):
        for license_data in (None, b''):
            with self.subTest(license_data=license_data):
                self.assertRejected(plugin('Example.UiMods', [SETTINGS]), license_data=license_data)

    def test_app_fields(self):
        build(plugin('E' * 32 + '.UiMods', [SETTINGS]), app_id='E' * 32)
        for kwargs in ({'app_id': 'Example-App'}, {'app_id': 'Example_App'}, {'app_id': '1Example'},
                       {'app_id': 'E' * 33}, {'app_id': ''}, {'app_id': 'Example.App'},
                       {'app_name': ''}, {'app_name': '  '},
                       {'version': '1'}, {'version': '1.'}, {'version': 'V1.0'}, {'version': 'v'},
                       {'version': '1.0~'}, {'version': '1.0~beta'}, {'version': '1.0~4a'},
                       {'version': '1.0-4'}, {'version': '1.0~beta 4'}, {'version': ''},
                       {'min_venus_os': 'v3'}, {'min_venus_os': '3.70~'}):
            with self.subTest(**kwargs):
                app_id = kwargs.get('app_id', 'Example')
                self.assertRejected(plugin(app_id + '.UiMods', [SETTINGS]), **kwargs)

    def test_text_lengths(self):
        ui = plugin('Example.UiMods', [SETTINGS])
        for kwarg, option, max_length in (('app_name', '--appname', 64), ('description', '--description', 256),
                                          ('company', '--company', 64), ('contact', '--contact', 64),
                                          ('email', '--email', 254), ('website', '--website', 256)):
            with self.subTest(option=option):
                build(ui, **{kwarg: 'x' * max_length})
                with self.assertRaisesRegex(builder.PackageError,
                                            '%s must be at most %d characters' % (option, max_length)):
                    build(ui, **{kwarg: 'x' * (max_length + 1)})

    def test_description_is_one_line(self):
        ui = plugin('Example.UiMods', [SETTINGS])
        build(ui, company_address='1 Example Street\nExample Town')
        for description in ('two\nlines', 'two\r\nlines', 'two\rlines', 'trailing newline\n'):
            with self.subTest(description=description):
                with self.assertRaisesRegex(builder.PackageError, '--description must be one line'):
                    build(ui, description=description)

    def test_plugin_names(self):
        for ui in (plugin('Example.Ui-Mods', [SETTINGS]),
                   plugin('Example.Ui_Mods', [SETTINGS]),
                   plugin('Example_UiMods', [SETTINGS]),
                   plugin('Example.Ui.Mods', [SETTINGS]),
                   plugin('Other.UiMods', [SETTINGS]),
                   plugin('ExampleX.UiMods', [SETTINGS]),
                   plugin('Example.UiMods', [SETTINGS], file_name='Example.Other.json'),
                   plugin('Example.UiMods', [SETTINGS], file_name='example.uimods.json'),
                   plugin('Example.UiMods', [SETTINGS], file_name='Example.UiMods'),
                   plugin('', [SETTINGS], file_name='Example.UiMods.json')):
            with self.subTest(file_name=ui[0]):
                self.assertRejected(ui)

    def test_plugin_given_twice(self):
        ui = plugin('Example.UiMods', [SETTINGS])
        self.assertRejected(ui, plugin('Example.Other', [SETTINGS]), ui)

    def test_ui_plugin_has_no_branding_integration(self):
        for types in ([BRANDING], [SETTINGS, BRANDING]):
            with self.subTest(types=types):
                self.assertRejected(plugin('Example.UiMods', types))
        self.assertRejected(plugin('Example.UiMods', [SETTINGS]), plugin('Example.Branding', [BRANDING]))

    def test_compiled_plugin_contents(self):
        for ui in (('Example.UiMods.json', b'not json'),
                   ('Example.UiMods.json', b'\xff\xfe'),
                   ('Example.UiMods.json', b'[]'),
                   plugin('Example.UiMods', [SETTINGS], version=None),
                   plugin('Example.UiMods', [SETTINGS], version=''),
                   plugin('Example.UiMods', [SETTINGS], resource=None),
                   plugin('Example.UiMods', [SETTINGS], resource=''),
                   plugin('Example.UiMods', [SETTINGS], resource='not base64!'),
                   plugin('Example.UiMods', [SETTINGS], integrations=None),
                   plugin('Example.UiMods', [SETTINGS], integrations={}),
                   plugin('Example.UiMods', []),
                   plugin('Example.UiMods', [SETTINGS], integrations=[SETTINGS]),
                   plugin('Example.UiMods', [SETTINGS], integrations=[{'type': SETTINGS}]),
                   plugin('Example.UiMods', [SETTINGS], integrations=[{'type': SETTINGS, 'url': ''}]),
                   plugin('Example.UiMods', [SETTINGS], integrations=[
                       {'type': SETTINGS, 'url': 'qrc:/Example.UiMods/File.qml'}, {'type': SETTINGS}])):
            with self.subTest(contents=ui[1]):
                self.assertRejected(ui)

    def test_integration_types_and_fields(self):
        url = 'qrc:/Example.UiMods/File.qml'
        for integration in ({'url': url}, {'type': 0, 'url': url}, {'type': -1, 'url': url},
                            {'type': 7, 'url': url}, {'type': 99, 'url': url}, {'type': '1', 'url': url},
                            {'type': True, 'url': url}, {'type': 1.5, 'url': url}, {'type': None, 'url': url},
                            {'type': 2, 'url': url, 'title': 'Pump'}, {'type': 2, 'url': url, 'productId': '0x106'},
                            {'type': 2, 'url': url, 'productId': '', 'title': 'Pump'},
                            {'type': 3, 'url': url}, {'type': 4, 'url': url}, {'type': 4, 'url': url, 'icon': ''},
                            {'type': 5, 'url': url}, {'type': 5, 'url': url, 'cardType': 0},
                            {'type': 5, 'url': url, 'cardType': 3}, {'type': 5, 'url': url, 'cardType': '1'}):
            with self.subTest(integration=integration):
                with self.assertRaisesRegex(builder.PackageError, 'the integration at index 0 '):
                    build(plugin('Example.UiMods', [], integrations=[integration]))

    def test_every_ui_integration_type(self):
        url = 'qrc:/Example.UiMods/File.qml'
        icon = 'qrc:/Example.UiMods/icon.svg'
        build(plugin('Example.UiMods', [], integrations=[
            {'type': 1, 'url': url},
            {'type': 1.0, 'url': url},
            {'type': 2, 'url': url, 'productId': '0x106', 'title': 'Pump'},
            {'type': 3, 'url': url, 'icon': icon},
            {'type': 4, 'url': url, 'icon': icon},
            {'type': 5, 'url': url, 'cardType': 1},
            {'type': 5, 'url': url, 'cardType': 2},
        ]))


class MainTest(unittest.TestCase):
    UI_PATH = os.path.join('plugins', 'Example.UiMods.json')
    OTHER_UI_PATH = os.path.join('plugins', 'Example.Other.json')
    FILES = {
        UI_PATH: plugin('Example.UiMods', [SETTINGS])[1],
        OTHER_UI_PATH: plugin('Example.Other', [SETTINGS])[1],
        'LICENSE.txt': LICENSE,
    }

    def run_main(self, arguments):
        opened = mock_open()
        with patch.object(builder, 'read_file', side_effect=lambda path, what: self.FILES[path]), \
                patch('builtins.open', opened), contextlib.redirect_stdout(io.StringIO()), \
                contextlib.redirect_stderr(io.StringIO()) as stderr:
            result = builder.main(arguments)
        return result, opened, stderr.getvalue()

    def test_writes_the_gxa(self):
        result, opened, _ = self.run_main([
            '--appid', 'Example', '--appname', 'Example app', '--version', '1.0', '--ui-plugin', self.UI_PATH,
            '--ui-plugin', self.OTHER_UI_PATH, '--license', 'LICENSE.txt', '--min-venus-os', 'v3.70~beta4',
            '--description', 'An example', '--company', 'Example Company',
            '--company-address', '1 Example Street, Example Town', '--contact', 'A. Person',
            '--email', 'person@example.com', '--website', 'https://example.com', '--phone', '+61 7 1234 5678'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('Example.gxa', 'wb')
        data = opened().write.call_args[0][0]
        self.assertEqual(data, build(plugin('Example.UiMods', [SETTINGS]), plugin('Example.Other', [SETTINGS]),
                                     **ALL_OPTIONAL_FIELDS))

    def test_needs_a_license(self):
        with self.assertRaises(SystemExit):
            self.run_main(['--appid', 'Example', '--appname', 'Example app', '--version', '1.0',
                           '--ui-plugin', self.UI_PATH])

    def test_error_writes_nothing(self):
        result, opened, stderr = self.run_main(['--appid', 'Example-App', '--appname', 'Example app',
                                                '--version', '1.0', '--ui-plugin', self.UI_PATH,
                                                '--license', 'LICENSE.txt'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('Example-App', stderr)

    def run_main_with_output(self, output):
        return self.run_main(['--appid', 'Example', '--appname', 'Example app', '--version', '1.0',
                              '--ui-plugin', self.UI_PATH, '--license', 'LICENSE.txt', '--output', output])

    def test_output_with_no_extension(self):
        result, opened, _ = self.run_main_with_output(os.path.join('out.d', 'MyApp'))
        self.assertEqual(result, 0)
        opened.assert_called_once_with(os.path.join('out.d', 'MyApp.gxa'), 'wb')

    def test_output_with_another_extension(self):
        for output in ['MyApp.gxb', 'MyApp.zip', 'MyApp.GXA']:
            with self.subTest(output=output):
                result, opened, stderr = self.run_main_with_output(output)
                self.assertEqual(result, 1)
                opened.assert_not_called()
                self.assertIn('the output file %s must end in .gxa' % output, stderr)


if __name__ == '__main__':
    unittest.main()
