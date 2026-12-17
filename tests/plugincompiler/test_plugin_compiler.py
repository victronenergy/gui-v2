#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/gui-v2-plugin-compiler.py: the requiredGuiPluginsVersion that it writes,
# the warning it prints for a deprecated type or member, the navigation page integration that it
# writes for each --navigation option, the quick access integration that it writes for each
# --quickaccess option, the card integration that it writes for each --card option,
# and the escaping of file names in the resource URLs and the .qrc file that it writes.
# The Branding checks, and the writing of the resource data in place of Qt's rcc, are in
# tools/gui-v2-branding-plugin-compiler.py. A Branding plugin may not also have another
# integration.

import contextlib
import copy
import importlib.util
import io
import json
import os
import struct
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
from unittest import mock
from unittest.mock import mock_open, patch

TOOLS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools')
EXAMPLES_DIR = os.path.join(TOOLS_DIR, '..', 'examples')

# Do not leave a __pycache__ directory in the source tree.
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('plugincompiler', os.path.join(TOOLS_DIR, 'gui-v2-plugin-compiler.py'))
compiler = importlib.util.module_from_spec(spec)
spec.loader.exec_module(compiler)
branding_spec = importlib.util.spec_from_file_location(
    'brandingcompiler', os.path.join(TOOLS_DIR, 'gui-v2-branding-plugin-compiler.py'))
branding = importlib.util.module_from_spec(branding_spec)
branding_spec.loader.exec_module(branding)

def tokens(text):
    return compiler.tokenize_qml(text)[0]


class RequiredGuiPluginsVersionTest(unittest.TestCase):
    API = {
        'module': 'Victron.GuiPlugins',
        'version': '1.3',
        'types': [
            {'name': 'PluginListItem', 'since': '1.0', 'properties': [
                {'name': 'text', 'type': 'string', 'since': '1.0'},
                {'name': 'caption', 'type': 'string', 'since': '1.2'},
            ]},
            {'name': 'PluginListSwitch', 'base': 'PluginListItem', 'since': '1.0',
             'properties': [{'name': 'checked', 'type': 'bool', 'since': '1.1'}],
             'signals': [{'name': 'toggled', 'parameters': [], 'since': '1.3'}]},
            {'name': 'PluginListGauge', 'base': 'PluginListItem', 'since': '1.2'},
            {'name': 'PluginDataItem', 'since': '1.0', 'methods': [
                {'name': 'setValue', 'parameters': ['value: var'], 'returns': 'void', 'since': '1.1'},
            ]},
            {'name': 'PluginReading', 'since': '1.0', 'properties': [
                {'name': 'dataItem', 'type': 'PluginDataItem', 'since': '1.0'},
            ]},
            {'name': 'PluginUnit', 'since': '1.0', 'enums': [
                {'name': 'Unit', 'since': '1.0', 'values': [
                    {'name': 'Volt', 'value': 1, 'since': '1.0'},
                    {'name': 'Watt', 'value': 2, 'since': '1.2'},
                ]},
            ]},
            {'name': 'PluginWords', 'since': '1.0', 'properties': [
                {'name': 'yes', 'type': 'string', 'since': '1.0'},
                {'name': 'reset', 'type': 'string', 'since': '1.3'},
            ]},
            {'name': 'PluginDeviceModel', 'base': 'QAbstractListModel', 'since': '1.1', 'roles': [
                {'name': 'serviceUid', 'type': 'string', 'since': '1.1'},
                {'name': 'productId', 'type': 'int', 'since': '1.2'},
            ]},
        ],
    }

    def test_import(self):
        cases = {
            'import Victron.GuiPlugins': True,
            'import Victron.GuiPlugins 1.0': True,
            'import Victron.GuiPlugins as Plugins': True,
            'import QtQuick\nimport Victron.GuiPlugins\nItem {}': True,
            'import QtQuick\nItem {}': False,
            'import Victron.VenusOS': False,
            'import Victron.GuiPlugins.Other': False,
            '// import Victron.GuiPlugins': False,
        }
        for qml, expected in cases.items():
            with self.subTest(qml=qml):
                self.assertEqual(compiler.guiplugins_names(tokens(qml))[0], expected)

    def test_lowest_version_that_has_every_use(self):
        cases = {
            'PluginReading {}': ('1.0', []),
            'PluginListGauge {}': ('1.2', ['PluginListGauge']),
            'PluginListSwitch { checked: true }': ('1.1', ['PluginListSwitch.checked']),
            'PluginListSwitch { caption: "x" }': ('1.2', ['PluginListItem.caption']),
            'PluginListGauge { caption: "x" }': ('1.2', ['PluginListGauge', 'PluginListItem.caption']),
            'PluginListSwitch { onToggled: {} }': ('1.3', ['PluginListSwitch.toggled']),
            'PluginListSwitch { onCheckedChanged: {} }': ('1.1', ['PluginListSwitch.checked']),
            'PluginListSwitch { Component.onCompleted: checkedChanged.connect(function() {}) }':
                ('1.1', ['PluginListSwitch.checked']),
            'PluginReading { Component.onCompleted: dataItem.setValue(1) }': ('1.1', ['PluginDataItem.setValue']),
            'PluginListItem { text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: PluginWords["reset"] }': ('1.3', ['PluginWords.reset']),
            "PluginListItem { text: PluginWords['reset'] }": ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: `${PluginWords["reset"]}` }': ('1.3', ['PluginWords.reset']),
            # Optional chaining does not hide a constant bracket key. A dynamic key still does not
            # count, and '??' is not an optional chain.
            'PluginListItem { text: PluginWords?.["reset"] }': ('1.3', ['PluginWords.reset']),
            "PluginListItem { text: PluginWords?.['reset'] }": ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: PluginWords?. ["reset"] }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: `${PluginWords?.["reset"]}` }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: PluginWords?.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: PluginWords?.[word] }': ('1.0', []),
            'PluginListItem { text: PluginWords??["reset"] }': ('1.0', []),
            'PluginListItem { text: PluginWords?.["not-a-name"] }': ('1.0', []),
            'PluginListItem { property int unit: PluginUnit.Watt }': ('1.2', ['PluginUnit.Watt']),
            'PluginListItem { text: `${PluginWords.reset}` }': ('1.3', ['PluginWords.reset']),
            # A key that is not a constant is not a member name. Nor is the same text in a string.
            'PluginListItem { text: PluginWords[word] }': ('1.0', []),
            'PluginListItem { text: "PluginWords[\\"reset\\"]" }': ('1.0', []),
            # Names of members on types that the plugin does not use, or in strings and comments.
            'PluginListItem { property bool checked; function setValue() {} }': ('1.0', []),
            'PluginListItem { text: "PluginListGauge" } // PluginWords.reset': ('1.0', []),
            # A regex is not a comment. Markers inside it must not hide a later name.
            # A slash after a value is division, so that name still counts.
            'PluginListItem { text: /\\// ; text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: /[/*]/ ; text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: /[]/ ; text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: /[^]/ ; text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: /[]]/ ; text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            # A regex may follow a control header. A / after a call or a group is division.
            'PluginListItem { Component.onCompleted: if (ready) /\\//.test(path); text: PluginWords.reset }':
                ('1.3', ['PluginWords.reset']),
            'PluginListItem { Component.onCompleted: for (;;) /\\//.test(path); text: PluginWords.reset }':
                ('1.3', ['PluginWords.reset']),
            'PluginListItem { property real x: (width) / PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { property real x: foo(width) / PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { property real x: obj.if(width) / PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { property real x: width / PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: /unterminated\n text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            # A keyword used as a member is not a keyword, so / after it is division.
            # return with no dot still starts a regex, and the name inside it does not count.
            'PluginListItem { property real x: d.x / PluginWords.reset / 2 }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { property real x: d.of / PluginWords.reset / 2 }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { property real x: d?.of / PluginWords.reset / 2 }': ('1.3', ['PluginWords.reset']),
            'PluginListItem { text: return /PluginWords.reset/ }': ('1.0', []),
            # A quoted string may span lines. A name inside it does not count. A name after it does.
            'PluginListItem { text: "line 1\nPluginWords.reset\nline2" }': ('1.0', []),
            'PluginListItem { text: "line 1\nline2"; text: PluginWords.reset }': ('1.3', ['PluginWords.reset']),
            # A model's role names are members, so a delegate that reads a newer one needs its version.
            'Repeater { model: PluginDeviceModel {} delegate: Item { required property string serviceUid } }':
                ('1.1', ['PluginDeviceModel', 'PluginDeviceModel.serviceUid']),
            'Repeater { model: PluginDeviceModel {} delegate: Item { required property int productId } }':
                ('1.2', ['PluginDeviceModel.productId']),
        }
        for qml, expected in cases.items():
            with self.subTest(qml=qml):
                imports, names = compiler.guiplugins_names(tokens('import Victron.GuiPlugins\n' + qml))
                self.assertTrue(imports)
                self.assertEqual(compiler.required_guiplugins_version(self.API, names), expected)

    def test_examples(self):
        """Examples that do not use a newer type still work with the first version.

        FullApiExample shows every type, so it needs the current module version.
        """
        api = compiler.load_guiplugins_api()
        firstVersion = api['version'].split('.')[0] + '.0'
        expected = {
            'guiv2examples.DeviceListExample': firstVersion,
            'guiv2examples.FullApiExample': api['version'],
            'guiv2examples.SimpleExample': firstVersion,
            'guiv2examples.SimpleTrExample': firstVersion,
        }
        for name, version in expected.items():
            with self.subTest(example=name):
                directory = os.path.join(EXAMPLES_DIR, name)
                paths = [os.path.join(directory, file) for file in os.listdir(directory) if file.endswith('.qml')]
                with contextlib.redirect_stdout(io.StringIO()):
                    self.assertEqual(compiler.check_guiplugins_version(paths), version)

    def test_no_import(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(compiler.check_guiplugins_version([]), '')

    def test_versioned_import_is_rejected(self):
        self.assertIsNone(compiler.versioned_guiplugins_import(tokens('import Victron.GuiPlugins\nItem {}')))
        self.assertIsNone(compiler.versioned_guiplugins_import(tokens('import Victron.GuiPlugins as Plugins')))
        self.assertIsNone(compiler.versioned_guiplugins_import(tokens('// import Victron.GuiPlugins 1.0')))
        self.assertIsNone(compiler.versioned_guiplugins_import(tokens('import Victron.GuiPlugins.Other 1.0')))
        self.assertEqual(compiler.versioned_guiplugins_import(tokens('import Victron.GuiPlugins 1.3')),
                         'import Victron.GuiPlugins 1.3')
        self.assertEqual(compiler.versioned_guiplugins_import(tokens('import Victron.GuiPlugins 1.10')),
                         'import Victron.GuiPlugins 1.10')
        self.assertEqual(compiler.versioned_guiplugins_import(tokens('import Victron.GuiPlugins 1.0 as Plugins')),
                         'import Victron.GuiPlugins 1.0')
        with self.assertRaises(SystemExit) as raised:
            with contextlib.redirect_stdout(io.StringIO()) as out:
                compiler.reject_versioned_import('Page.qml', tokens('import Victron.GuiPlugins 1.0\nItem {}'))
        self.assertEqual(raised.exception.code, 1)
        self.assertIn('Page.qml', out.getvalue())
        self.assertIn('without a version', out.getvalue())
        with self.assertRaises(SystemExit):
            with contextlib.redirect_stdout(io.StringIO()) as out:
                compiler.reject_versioned_import('Page.qml', tokens('import Victron.GuiPlugins 1.10\nItem {}'))
        self.assertIn('import Victron.GuiPlugins 1.10', out.getvalue())

    def test_tokenizer_error_fails_the_compile(self):
        qml = 'import Victron.GuiPlugins\n/* unterminated\nPluginListSwitch {}'
        with self.assertRaises(SystemExit) as raised:
            with mock.patch('builtins.open', mock.mock_open(read_data=qml)), \
                    contextlib.redirect_stdout(io.StringIO()) as output:
                compiler.check_guiplugins_version(['Page.qml'])
        self.assertEqual(raised.exception.code, 1)
        text = output.getvalue()
        self.assertIn('Page.qml', text)
        self.assertIn('line 2, column 1', text)
        self.assertIn('unterminated /* comment', text)

    def test_multiline_string_is_one_string(self):
        parsed, errors, _end = compiler.tokenize_qml('text: "line 1\n           line2"')
        self.assertEqual(errors, [])
        self.assertEqual([token.value for token in parsed if token.kind == 'string'],
                         ['line 1\n           line2'])
        qml = 'import Victron.GuiPlugins\nPluginListItem { text: "no end'
        with self.assertRaises(SystemExit) as raised:
            with mock.patch('builtins.open', mock.mock_open(read_data=qml)), \
                    contextlib.redirect_stdout(io.StringIO()) as output:
                compiler.check_guiplugins_version(['Page.qml'])
        self.assertEqual(raised.exception.code, 1)
        self.assertIn('unterminated string', output.getvalue())

    def test_reached_type_version_counts(self):
        api = copy.deepcopy(self.API)
        next(api_type for api_type in api['types'] if api_type['name'] == 'PluginListItem')['since'] = '1.3'
        _imports, names = compiler.guiplugins_names(tokens('import Victron.GuiPlugins\nPluginListSwitch {}'))
        self.assertEqual(compiler.required_guiplugins_version(api, names), ('1.3', ['PluginListItem']))

    def test_deprecated_use_is_warned(self):
        api = copy.deepcopy(self.API)
        next(api_type for api_type in api['types'] if api_type['name'] == 'PluginListItem')['deprecated'] = True
        switch = next(api_type for api_type in api['types'] if api_type['name'] == 'PluginListSwitch')
        switch['properties'][0]['deprecated'] = True
        words = next(api_type for api_type in api['types'] if api_type['name'] == 'PluginWords')
        next(prop for prop in words['properties'] if prop['name'] == 'reset')['deprecated'] = True

        def uses(qml):
            _imports, names = compiler.guiplugins_names(tokens('import Victron.GuiPlugins\n' + qml))
            return compiler.deprecated_uses(api, names)

        self.assertEqual(uses('PluginListSwitch { checked: true }'),
                         ['PluginListItem', 'PluginListSwitch.checked'])
        self.assertEqual(uses('PluginListItem { text: PluginWords["reset"] }'),
                         ['PluginListItem', 'PluginWords.reset'])
        self.assertEqual(uses('PluginListItem { text: PluginWords[word] }'), ['PluginListItem'])
        self.assertEqual(uses('PluginListGauge {}'), ['PluginListItem'])

        qml = 'import Victron.GuiPlugins\nPluginListSwitch { checked: true }\n'
        with mock.patch.object(compiler, 'load_guiplugins_api', return_value=api), \
                mock.patch('builtins.open', mock.mock_open(read_data=qml)), \
                contextlib.redirect_stdout(io.StringIO()) as output:
            self.assertEqual(compiler.check_guiplugins_version(['Page.qml']), '1.1')
        self.assertIn('WARNING: uses deprecated Victron.GuiPlugins API: PluginListItem, PluginListSwitch.checked',
                      output.getvalue())
        self.assertIn('later major version', output.getvalue())


class GxInstallCommandTest(unittest.TestCase):
    def test_connects_as_root_and_enables_the_app(self):
        argv, remote_json = compiler.gx_install_command('OemApp.OemName', 'root@gx.local', 'id_ed25519')
        self.assertEqual(argv[0], 'ssh')
        self.assertEqual(argv[argv.index('-i') + 1], 'id_ed25519')
        self.assertIn('root@gx.local', argv)
        self.assertNotIn('root@root@gx.local', argv)
        self.assertIn('BatchMode=yes', argv)
        self.assertIn('IdentitiesOnly=yes', argv)
        self.assertEqual(remote_json, '/data/apps/available/OemApp.OemName/gui-v2/OemApp.OemName.json')
        script = argv[-1]
        self.assertIn('mkdir -p', script)
        self.assertIn('/data/apps/available/OemApp.OemName/gui-v2', script)
        self.assertIn('ln -sfn', script)
        self.assertIn('/data/apps/available/OemApp.OemName', script)
        self.assertIn('/data/apps/enabled/OemApp.OemName', script)
        self.assertIn('is not a symlink', script)

    def test_plugin_name_rule(self):
        part = 'A' + 'b' * 31
        for name in ('App.PluginName', 'A.B', 'App1.Plugin2', part + '.' + part):
            with self.subTest(name=name):
                self.assertIsNone(compiler.plugin_name_error(name))
        for name in ('', 'PluginName', 'App.Plugin-Name', '1App.Plugin', 'App.1Plugin', 'App.Plugin.Name',
                     'App..Plugin', '.Plugin', 'App.', 'App.Plugin Name', part + 'c.Plugin', 'App.' + part + 'c',
                     'My_App.Plugin', 'App.Plugin_Name', '_App.Plugin', 'App._Plugin', '../App.Plugin',
                     'App.Plugin\n'):
            with self.subTest(name=name):
                self.assertIsNotNone(compiler.plugin_name_error(name))

    def test_rejects_another_user_or_an_unsafe_name(self):
        with self.assertRaises(ValueError):
            compiler.gx_install_command('OemApp.OemName', 'user@gx.local', 'key')
        with self.assertRaises(ValueError):
            compiler.gx_install_command('OemApp.OemName', 'gx.local;rm -rf /', 'key')
        with self.assertRaises(ValueError):
            compiler.gx_install_command('../OemApp.OemName', 'gx.local', 'key')
        with self.assertRaises(ValueError):
            compiler.gx_install_command('App.Plugin-Name', 'gx.local', 'key')
        with self.assertRaises(ValueError):
            compiler.gx_install_command('PluginName', 'gx.local', 'key')
        argv, remote_json = compiler.gx_install_command('MyApp.PluginName', 'gx.local', 'key')
        self.assertEqual(remote_json, '/data/apps/available/MyApp.PluginName/gui-v2/MyApp.PluginName.json')
        self.assertIn('root@gx.local', argv)

    def test_sends_the_json_on_stdin(self):
        payload = b'{"name":"OemApp.OemName"}\n'
        with mock.patch.object(compiler.os.path, 'isfile', return_value=True), \
                mock.patch('builtins.open', mock.mock_open(read_data=payload)), \
                mock.patch.object(compiler.subprocess, 'run', return_value=mock.Mock(stderr=b'')) as run, \
                contextlib.redirect_stdout(io.StringIO()):
            compiler.install_on_gx('OemApp.OemName', 'gx.local', 'id_test', 'OemApp.OemName.json')
        run.assert_called_once()
        self.assertEqual(run.call_args.kwargs['input'], payload)
        self.assertEqual(run.call_args.args[0][0], 'ssh')
        self.assertIn('root@gx.local', run.call_args.args[0])


class NavigationLocationTest(unittest.TestCase):
    def test_integer_is_an_error(self):
        for token in ('3', '-1', '+2'):
            with self.subTest(token=token):
                with contextlib.redirect_stdout(io.StringIO()) as output:
                    with self.assertRaises(SystemExit) as raised:
                        compiler.navigation_location(token)
                self.assertEqual(raised.exception.code, 1)
                self.assertIn('must be a name, not an integer: ' + token, output.getvalue())


class NavigationIntegrationTest(unittest.TestCase):
    QML_FILES = ['Page.qml', 'OtherPage.qml', 'LevelsPage.qml']
    IMAGE_FILES = ['icon.svg', 'icon.png', 'icon_active.svg']

    def integration(self, args, seenNavPages=None):
        return compiler.navigation_integration(args, 'Nav', self.QML_FILES, self.IMAGE_FILES,
                                               set() if seenNavPages is None else seenNavPages)

    def test_fields(self):
        page = {'type': 3, 'url': 'qrc:/Nav/Page.qml', 'icon': 'qrc:/Nav/icon.svg'}
        iconActive = 'qrc:/Nav/icon_active.svg'
        cases = [
            (['Page.qml', 'icon.svg'], {}),
            (['Page.qml', 'icon.svg', 'Title'], {'title': 'Title'}),
            (['Page.qml', 'icon.svg', 'icon_active.svg'], {'iconActive': iconActive}),
            (['Page.qml', 'icon.svg', 'Title', 'icon_active.svg'], {'title': 'Title', 'iconActive': iconActive}),
            (['Page.qml', 'icon.svg', 'BeforeSettings'], {'location': 6}),
            (['Page.qml', 'icon.svg', 'Title', 'BeforeBoat'], {'title': 'Title', 'location': 1}),
            (['Page.qml', 'icon.svg', 'icon_active.svg', 'AfterSettings'], {'iconActive': iconActive, 'location': 7}),
            (['Page.qml', 'icon.svg', 'Title', 'icon_active.svg', 'BeforeNotifications'],
             {'title': 'Title', 'iconActive': iconActive, 'location': 5}),
            # A title that is a location name is a title only when another location follows it.
            (['Page.qml', 'icon.svg', 'BeforeLevels'], {'location': 4}),
            (['Page.qml', 'icon.svg', 'BeforeLevels', 'BeforeBrief'], {'title': 'BeforeLevels', 'location': 2}),
        ]
        for args, extraFields in cases:
            with self.subTest(args=args):
                self.assertEqual(self.integration(args), {**page, **extraFields})
        with self.subTest(args='png icon'):
            self.assertEqual(self.integration(['Page.qml', 'icon.png'])['icon'], 'qrc:/Nav/icon.png')

    def test_errors(self):
        cases = [
            (['Page.qml'], '--navigation requires 2-5 args'),
            (['Page.qml', 'icon.svg', 'A', 'B', 'C', 'BeforeBoat'], '--navigation requires 2-5 args'),
            (['Page.qml', 'icon.svg', 'Title', 'icon_active.svg', 'Extra'], 'only one title and one active icon'),
            (['Page.qml', 'icon.svg', 'Title', 'Other', 'BeforeBoat'], 'active icon must be a .svg or .png file'),
            (['Page.qml', 'icon.svg', '3'], 'must be a name, not an integer: 3'),
            (['LevelsPage.qml', 'icon.svg'], 'navigation page file name "LevelsPage.qml" matches a built-in page'),
            (['Page.txt', 'icon.svg'], 'Navigation page must be a .qml file'),
            (['Page.qml', 'icon.jpg'], 'Navigation icon must be a .svg or .png file'),
            (['Missing.qml', 'icon.svg'], 'Navigation page "Missing.qml" is not a file in the current directory'),
            (['sub/Page.qml', 'icon.svg'], 'Navigation page "sub/Page.qml" is not a file in the current directory'),
            (['page.qml', 'icon.svg'], 'Navigation page "page.qml" is not a file in the current directory'),
            (['Page.qml', 'missing.svg'], 'Navigation icon "missing.svg" is not a file in the current directory'),
            (['Page.qml', 'icon.svg', 'missing_active.svg'],
             'Navigation active icon "missing_active.svg" is not a file in the current directory'),
        ]
        for args, message in cases:
            with self.subTest(args=args):
                with contextlib.redirect_stdout(io.StringIO()) as output:
                    with self.assertRaises(SystemExit) as raised:
                        self.integration(args)
                self.assertEqual(raised.exception.code, 1)
                self.assertIn(message, output.getvalue())

    def test_page_name_warnings(self):
        cases = [
            ([['Page.qml', 'icon.svg'], ['OtherPage.qml', 'icon.svg']], []),
            ([['Page.qml', 'icon.svg'], ['Page.qml', 'icon.png', 'Second']],
             ['"Page.qml" is used more than once']),
        ]
        for options, warnings in cases:
            with self.subTest(options=options):
                seenNavPages = set()
                with contextlib.redirect_stderr(io.StringIO()) as errors:
                    integrations = [self.integration(args, seenNavPages) for args in options]
                self.assertEqual([integration['url'] for integration in integrations],
                                 ['qrc:/Nav/' + args[0] for args in options])
                self.assertEqual(errors.getvalue().count('WARNING'), len(warnings))
                for warning in warnings:
                    self.assertIn(warning, errors.getvalue())


class QuickAccessIntegrationTest(unittest.TestCase):
    QML_FILES = ['Pane.qml', 'OtherPane.qml', 'Pane#1.qml']
    IMAGE_FILES = ['icon.svg', 'icon.png', 'icon_active.svg', 'icon_active.png']

    def integration(self, args):
        return compiler.quickaccess_integration(args, 'Quick', self.QML_FILES, self.IMAGE_FILES)

    def test_fields(self):
        pane = {'type': 4, 'url': 'qrc:/Quick/Pane.qml', 'icon': 'qrc:/Quick/icon.svg'}
        cases = [
            (['Pane.qml', 'icon.svg'], pane),
            (['Pane.qml', 'icon.png'], {**pane, 'icon': 'qrc:/Quick/icon.png'}),
            (['Pane.qml', 'icon.svg', 'icon_active.svg'], {**pane, 'iconActive': 'qrc:/Quick/icon_active.svg'}),
            (['Pane.qml', 'icon.svg', 'icon_active.png'], {**pane, 'iconActive': 'qrc:/Quick/icon_active.png'}),
            (['Pane#1.qml', 'icon.svg'], {**pane, 'url': 'qrc:/Quick/Pane%231.qml'}),
        ]
        for args, integration in cases:
            with self.subTest(args=args):
                self.assertEqual(self.integration(args), integration)

    def test_repeated_options(self):
        options = [['Pane.qml', 'icon.svg'], ['OtherPane.qml', 'icon.png', 'icon_active.svg'], ['Pane.qml', 'icon.png']]
        self.assertEqual([self.integration(args) for args in options], [
            {'type': 4, 'url': 'qrc:/Quick/Pane.qml', 'icon': 'qrc:/Quick/icon.svg'},
            {'type': 4, 'url': 'qrc:/Quick/OtherPane.qml', 'icon': 'qrc:/Quick/icon.png',
             'iconActive': 'qrc:/Quick/icon_active.svg'},
            {'type': 4, 'url': 'qrc:/Quick/Pane.qml', 'icon': 'qrc:/Quick/icon.png'},
        ])

    def test_errors(self):
        cases = [
            (['Pane.qml'], '--quickaccess requires 2-3 args'),
            (['Pane.qml', 'icon.svg', 'icon_active.svg', 'Extra'], '--quickaccess requires 2-3 args'),
            (['Pane.txt', 'icon.svg'], 'Quick access page must be a .qml file'),
            (['Pane.qml', 'icon.jpg'], 'Quick access icon must be a .svg or .png file'),
            (['Pane.qml', 'icon.svg', 'Title'], 'Quick access active icon must be a .svg or .png file'),
            (['Missing.qml', 'icon.svg'], 'Quick access page "Missing.qml" is not a file in the current directory'),
            (['sub/Pane.qml', 'icon.svg'], 'Quick access page "sub/Pane.qml" is not a file in the current directory'),
            (['pane.qml', 'icon.svg'], 'Quick access page "pane.qml" is not a file in the current directory'),
            (['Pane.qml', 'missing.svg'], 'Quick access icon "missing.svg" is not a file in the current directory'),
            (['Pane.qml', 'Icon.svg'], 'Quick access icon "Icon.svg" is not a file in the current directory'),
            (['Pane.qml', 'icon.svg', 'missing_active.svg'],
             'Quick access active icon "missing_active.svg" is not a file in the current directory'),
        ]
        for args, message in cases:
            with self.subTest(args=args):
                with contextlib.redirect_stdout(io.StringIO()) as output:
                    with self.assertRaises(SystemExit) as raised:
                        self.integration(args)
                self.assertEqual(raised.exception.code, 1)
                self.assertIn(message, output.getvalue())


class CardIntegrationTest(unittest.TestCase):
    QML_FILES = ['Card.qml', 'OtherCard.qml', 'Card#1.qml']

    def integration(self, args):
        return compiler.card_integration(args, 'Cards', self.QML_FILES)

    def test_fields(self):
        cases = [
            (['Card.qml', '1'], {'type': 5, 'url': 'qrc:/Cards/Card.qml', 'cardType': 1}),
            (['Card.qml', '2'], {'type': 5, 'url': 'qrc:/Cards/Card.qml', 'cardType': 2}),
            (['Card#1.qml', '1'], {'type': 5, 'url': 'qrc:/Cards/Card%231.qml', 'cardType': 1}),
        ]
        for args, integration in cases:
            with self.subTest(args=args):
                self.assertEqual(self.integration(args), integration)

    def test_repeated_options(self):
        options = [['Card.qml', '1'], ['OtherCard.qml', '2'], ['Card.qml', '2']]
        self.assertEqual([self.integration(args) for args in options], [
            {'type': 5, 'url': 'qrc:/Cards/Card.qml', 'cardType': 1},
            {'type': 5, 'url': 'qrc:/Cards/OtherCard.qml', 'cardType': 2},
            {'type': 5, 'url': 'qrc:/Cards/Card.qml', 'cardType': 2},
        ])

    def test_errors(self):
        cases = [
            (['Card.qml'], '--card requires 2 args'),
            (['Card.qml', '1', '2'], '--card requires 2 args'),
            (['Card.qml', 'controls'], 'Card type must be an integer'),
            (['Card.qml', '1.0'], 'Card type must be an integer'),
            (['Card.qml', '0'], 'Card type must be 1 (controls) or 2 (switches)'),
            (['Card.qml', '3'], 'Card type must be 1 (controls) or 2 (switches)'),
            (['Card.txt', '1'], 'Card page must be a .qml file'),
            (['Missing.qml', '1'], 'Card page "Missing.qml" is not a file in the current directory'),
            (['sub/Card.qml', '1'], 'Card page "sub/Card.qml" is not a file in the current directory'),
            (['card.qml', '1'], 'Card page "card.qml" is not a file in the current directory'),
        ]
        for args, message in cases:
            with self.subTest(args=args):
                with contextlib.redirect_stdout(io.StringIO()) as output:
                    with self.assertRaises(SystemExit) as raised:
                        self.integration(args)
                self.assertEqual(raised.exception.code, 1)
                self.assertIn(message, output.getvalue())


class ResourceUrlTest(unittest.TestCase):
    def test_encodes_file_name(self):
        cases = [
            ('Page.qml', 'qrc:/Plugin/Page.qml'),
            ('Page#1.qml', 'qrc:/Plugin/Page%231.qml'),
            ('Page?.qml', 'qrc:/Plugin/Page%3F.qml'),
            ('Page%20.qml', 'qrc:/Plugin/Page%2520.qml'),
            ('My Page.qml', 'qrc:/Plugin/My%20Page.qml'),
            ('branding/Branding.qml', 'qrc:/Plugin/branding/Branding.qml'),
        ]
        for fileName, url in cases:
            with self.subTest(fileName=fileName):
                self.assertEqual(compiler.resource_url('Plugin', fileName), url)


class WriteQrcTest(unittest.TestCase):
    def test_escapes_file_names(self):
        with patch('builtins.open', mock_open()) as opened:
            compiler.write_qrc(['A&B.qml', '<Card>.qml'], ['Plugin_en.qm'], ['logo.svg'], 'Plugin')
        opened.assert_called_once_with('Plugin.qrc', 'w')
        contents = ''.join(call.args[0] for call in opened().write.call_args_list)
        files = [element.text for element in ET.fromstring(contents).iter('file')]
        self.assertEqual(files, ['A&B.qml', '<Card>.qml', 'Plugin_en.qm', 'logo.svg'])


class PluginNameArgumentsTest(unittest.TestCase):
    """--appid and --pluginname name the plugin. The working directory does not."""

    def run_compiler(self, args, work):
        script = os.path.join(TOOLS_DIR, 'gui-v2-plugin-compiler.py')
        env = dict(os.environ, PYTHONUNBUFFERED='1')
        return subprocess.run([sys.executable, '-B', script] + args, cwd=work, env=env,
                              capture_output=True, text=True)

    def test_missing_app_id_fails_before_lupdate(self):
        with tempfile.TemporaryDirectory() as work:
            result = self.run_compiler(['--pluginname', 'OemName'], work)
        output = result.stdout + result.stderr
        self.assertNotEqual(result.returncode, 0, output)
        self.assertIn('--appid is required', output)
        self.assertNotIn('running lupdate', output)

    def test_directory_name_is_not_an_error(self):
        with tempfile.TemporaryDirectory() as work:
            result = self.run_compiler(['--appid', 'OemApp', '--pluginname', 'OemName',
                                        '--plugintitle', 'Oem Name'], work)
        output = result.stdout + result.stderr
        self.assertNotIn('working directory', output)
        self.assertIn('running lupdate', output)

    def test_missing_plugin_title_fails_before_lupdate(self):
        for title in (None, '', '   '):
            with self.subTest(title=title):
                args = ['--appid', 'OemApp', '--pluginname', 'OemName']
                if title is not None:
                    args += ['--plugintitle', title]
                with tempfile.TemporaryDirectory() as work:
                    result = self.run_compiler(args, work)
                output = result.stdout + result.stderr
                self.assertNotEqual(result.returncode, 0, output)
                self.assertIn('--plugintitle is required', output)
                self.assertNotIn('running lupdate', output)


class PluginTitleErrorTest(unittest.TestCase):
    def test_valid_titles(self):
        for title in ('Tank Pumps', 'pumps_title_id', 'x' * compiler.PLUGIN_TITLE_MAX_LENGTH):
            with self.subTest(title=title):
                self.assertIsNone(compiler.plugin_title_error(title))

    def test_invalid_titles(self):
        for title, message in (('', 'is required'), (' ', 'is required'),
                               ('Tank\nPumps', 'one line'), ('Tank\rPumps', 'one line'),
                               ('x' * (compiler.PLUGIN_TITLE_MAX_LENGTH + 1), 'at most 64')):
            with self.subTest(title=title):
                self.assertIn(message, compiler.plugin_title_error(title))


@unittest.skipIf(sys.platform == 'win32', 'uses shell scripts in place of lupdate and lrelease')
class OptionsFileTest(unittest.TestCase):
    """Runs the compiler with an --options file and checks the plugin it writes.

    lupdate and lrelease are replaced with scripts that do nothing, and --rcc skips rcc: the
    resource is read from an .rcc file written beforehand."""

    SETTINGS = 'import Victron.GuiPlugins\nPluginPage {}\n'

    def compile(self, files, args, options=None):
        result, work = self.run_compiler(files, args, options)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return work

    def run_compiler(self, files, args, options=None):
        """Runs the compiler in a plugin directory holding files. options, if given, is written to an
        --options file outside that directory."""
        tmpDir = tempfile.TemporaryDirectory()
        self.addCleanup(tmpDir.cleanup)
        tmp = tmpDir.name
        tools = os.path.join(tmp, 'bin')
        os.mkdir(tools)
        for tool in ('lupdate', 'lrelease'):
            path = os.path.join(tools, tool)
            with open(path, 'w') as script:
                script.write('#!/bin/sh\nexit 0\n')
            os.chmod(path, 0o755)
        work = os.path.join(tmp, 'OemApp.OemName')
        os.mkdir(work)
        for name, contents in files.items():
            with open(os.path.join(work, name), 'w' if isinstance(contents, str) else 'wb') as file:
                file.write(contents)
        if options is not None:
            optionsPath = os.path.join(tmp, 'options.json')
            with open(optionsPath, 'w', encoding='utf-8') as file:
                file.write(options if isinstance(options, str) else json.dumps(options))
            args = args + ['--options', optionsPath]
        env = dict(os.environ, PATH=tools + os.pathsep + os.environ.get('PATH', ''))
        result = subprocess.run([sys.executable, '-B', os.path.join(TOOLS_DIR, 'gui-v2-plugin-compiler.py'),
                                 '--appid', 'OemApp', '--pluginname', 'OemName',
                                 '--plugintitle', 'Oem Name',
                                 '--rcc', 'skip', '--qml-import-path', tmp] + args,
                                cwd=work, env=env, capture_output=True, text=True)
        return result, work

    def read(self, work, name):
        with open(os.path.join(work, name), encoding='utf-8') as file:
            return json.load(file)

    def test_plugin_title_is_written_after_the_name(self):
        work = self.compile({'Settings.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin'},
                            ['--settings', 'Settings.qml'])
        plugin = self.read(work, 'OemApp.OemName.json')
        self.assertEqual(list(plugin)[:2], ['name', 'plugintitle'])
        self.assertEqual(plugin['plugintitle'], 'Oem Name')

    def test_plugin_title_from_an_options_file(self):
        for key in ('plugintitle', 'PluginTitle'):
            with self.subTest(key=key):
                work = self.compile({'Settings.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin'},
                                    ['--plugintitle', ''], {key: 'Tank Pumps', 'settings': 'Settings.qml'})
                self.assertEqual(self.read(work, 'OemApp.OemName.json')['plugintitle'], 'Tank Pumps')

    def test_options_from_an_options_file(self):
        work = self.compile(
            {'Settings.qml': self.SETTINGS, 'Device.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin'},
            [], {'version': '2.1', 'settings': 'Settings.qml', 'devicelist': [['0x106', 'Device.qml', 'Cells']],
                 'filter-empty-sources': True})
        plugin = self.read(work, 'OemApp.OemName.json')
        self.assertEqual(plugin['version'], '2.1')
        self.assertEqual([(i['type'], i.get('productId')) for i in plugin['integrations']],
                         [(1, None), (2, '0x106')])

    def test_an_option_given_once_is_a_list_of_its_arguments(self):
        for devicelist in (['0x106', 'Device.qml', 'Cells'], [['0x106', 'Device.qml', 'Cells']]):
            with self.subTest(devicelist=devicelist):
                work = self.compile({'Device.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin'},
                                    [], {'devicelist': devicelist})
                plugin = self.read(work, 'OemApp.OemName.json')
                self.assertEqual([(i['type'], i['productId'], i['title']) for i in plugin['integrations']],
                                 [(2, '0x106', 'Cells')])

    def test_an_option_given_more_than_once_is_a_list_of_argument_lists(self):
        work = self.compile({'Device.qml': self.SETTINGS, 'Other.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin'},
                            [], {'devicelist': [['0x106', 'Device.qml', 'Cells'], ['0x107', 'Other.qml', 'Other']]})
        plugin = self.read(work, 'OemApp.OemName.json')
        self.assertEqual([i['productId'] for i in plugin['integrations']], ['0x106', '0x107'])

    def test_command_line_replaces_the_options_file(self):
        work = self.compile({'Settings.qml': self.SETTINGS, 'Other.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin'},
                            ['--settings', 'Other.qml', '--version', '3.0'],
                            {'version': '2.1', 'settings': 'Settings.qml'})
        plugin = self.read(work, 'OemApp.OemName.json')
        self.assertEqual(plugin['version'], '3.0')
        self.assertEqual(plugin['integrations'], [{'type': 1, 'url': 'qrc:/OemApp.OemName/Other.qml'}])

    def test_options_file_cannot_be_the_plugin_file(self):
        options = json.dumps({'settings': 'Settings.qml'})
        result, work = self.run_compiler({'Settings.qml': self.SETTINGS, 'OemApp.OemName.rcc': b'plugin',
                                          'OemApp.OemName.json': options}, ['--options', 'OemApp.OemName.json'])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('the --options file cannot be OemApp.OemName.json', result.stdout)
        with open(os.path.join(work, 'OemApp.OemName.json'), encoding='utf-8') as file:
            self.assertEqual(file.read(), options)

    def test_options_file_errors(self):
        for options, message in (
                ('{"settings": ', 'cannot read --options'),
                ('["settings"]', 'must hold a JSON object'),
                ({'setings': 'Settings.qml'}, "unknown option 'setings'"),
                ({'options': 'other.json'}, "unknown option 'options'"),
                ({'settings': ['Settings.qml']}, "'settings' must be a string"),
                ({'version': 2.1}, "'version' must be a string"),
                ({'filter-empty-sources': 'yes'}, "'filter-empty-sources' must be true or false"),
                ({'devicelist': []}, "'devicelist' must be a list of arguments"),
                ({'devicelist': [['0x106', 'Settings.qml', 'Cells'], 'Other.qml']},
                 "'devicelist' must be a list of arguments"),
                ({'card': [['Card.qml', True]]}, "'card' must be a list of arguments")):
            with self.subTest(options=options):
                result, work = self.run_compiler({'Settings.qml': self.SETTINGS}, [], options)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(message, result.stdout)
                self.assertEqual([name for name in os.listdir(work) if name.endswith('.json')], [])


with open(os.path.join(TOOLS_DIR, 'branding-properties.json'), encoding='utf-8') as propertiesFile:
    PROPERTIES = {prop['name']: prop['type'] for prop in json.load(propertiesFile)['properties']}

ALLOWED_WITH_EXPRESSIONS = '''// createObject is allowed in a comment.
import QtQuick 2.15
import Victron.Branding 1.0; // Qt.quit
import QtQml

/* createQmlObject
   XMLHttpRequest */
Branding {
    color_brand: "#00" + "3366"
    color_success: Qt.rgba(0, 1, 0, 1)
    color_warning: color_success
    splash_logo_icon: Qt.resolvedUrl("logo.svg")
    font_family: "Br" + "and"
    font_files: ["a" + ".ttf"]
    light_mode_background_factor: true ? 0.45 : 1
    id: branding
    Component.onCompleted: console.log("x")
}
'''


class BrandingCheckTest(unittest.TestCase):
    def check(self, text, assigned=None):
        errors = branding.check_branding_text('Branding.qml', text, PROPERTIES, assigned)
        prefix = 'Branding.qml:'
        return [error[len(prefix):] if error.startswith(prefix) else error for error in errors]

    def body(self, assignments):
        return 'import Victron.Branding\nBranding {\n%s\n}\n' % assignments

    def test_expressions_are_allowed(self):
        assigned = []
        self.assertEqual(self.check(ALLOWED_WITH_EXPRESSIONS, assigned), [])
        self.assertEqual(sorted(assigned), [
            'color_brand', 'color_success', 'color_warning', 'font_family', 'font_files',
            'light_mode_background_factor', 'splash_logo_icon'])
        # A value the GUI may ignore is still not a compiler error.
        self.assertEqual(self.check(self.body('\n'.join([
            'color_brand: "#CC003366"',
            'color_success: "transparent"',
            'splash_logo_icon: "../logo.svg"',
            'light_mode_background_factor: 9',
            'not_a_property: 1',
            'font_family: "Brand"',
            'color_info: eval("#003366")',
        ]))), [])

    def test_rejects_forbidden_names(self):
        cases = [
            'XMLHttpRequest',
            'createQmlObject',
            'createObject',
            'createComponent',
            'WorkerScript',
            'WebSocket',
            'LocalStorage',
            'openUrlExternally',
            'setContextProperty',
            'Qt.include("x.js")',
            'Qt.quit()',
            'Qt.exit(1)',
            'Qt . exit(0)',
            'qsTr("Brand")',
            'qsTrId("brand_name")',
            'qsTranslate("Branding", "Brand")',
        ]
        for snippet in cases:
            with self.subTest(snippet=snippet):
                text = self.body('color_brand: ' + snippet)
                errors = self.check(text)
                self.assertEqual(len(errors), 1, errors)
                name = snippet.split('(')[0].replace(' ', '')
                line = text.splitlines()[2]
                column = line.index(snippet.split('(')[0].lstrip()) + 1
                self.assertTrue(errors[0].startswith('%d:%d: "%s" is not allowed' % (
                    3, column, name)), errors[0])

    def test_forbidden_name_in_a_string_is_rejected(self):
        errors = self.check(self.body('splash_logo_icon: "createObject"'))
        self.assertEqual(len(errors), 1, errors)
        self.assertIn('"createObject" is not allowed', errors[0])

    def test_comments_and_similar_words_are_not_rejected(self):
        text = '''/*
        import Victron.VenusOS
        createObject
        */
        // pragma Singleton
        // Qt.exit XMLHttpRequest
        import Victron.Branding
        Branding {
            color_brand: "#003366" // createQmlObject
            font_family: "Qt.exitCode"
            quantity_font_family: mycreateObject
        }
        '''
        self.assertEqual(self.check(text), [])

    def test_create_qml_object_is_one_match(self):
        errors = self.check(self.body('color_brand: Qt.createQmlObject("Item {}", parent)'))
        self.assertEqual(len(errors), 1, errors)
        self.assertIn('"createQmlObject" is not allowed', errors[0])
        self.assertNotIn('"createObject"', errors[0])

    def test_rejects_imports(self):
        cases = {
            'import Victron.Branding\nimport Victron.VenusOS\nBranding {}':
                'importing Victron.VenusOS is not allowed',
            'import Victron.Branding\nimport Victron.GuiPlugins\nBranding {}':
                'importing Victron.GuiPlugins is not allowed',
            'import Victron.Branding\nimport QtQuick.Controls\nBranding {}':
                'importing QtQuick.Controls is not allowed',
            'import Victron.Branding\nimport "utils.js" as Utils\nBranding {}':
                'importing a file or directory',
            'import Victron.Branding\nimport \'icons\'\nBranding {}':
                'importing a file or directory',
            'import Victron.Branding as B\nB {}':
                'qualified imports ("as") are not allowed',
            'import Victron.Branding\nimport Victron.Branding\nBranding {}':
                'imported more than once (first on line 1)',
            'import QtQuick\nBranding {}':
                'missing "import Victron.Branding"',
            'pragma Singleton\nimport Victron.Branding\nBranding {}':
                'pragma is not allowed',
            'import\nimport Victron.Branding\nBranding {}':
                'invalid import',
        }
        for text, expected in cases.items():
            with self.subTest(text=text):
                errors = self.check(text)
                self.assertTrue(any(expected in error for error in errors), errors)

    def test_import_error_position(self):
        errors = self.check('import Victron.VenusOS\nimport Victron.Branding\n    Qt . quit\n')
        self.assertEqual(errors[0], '1:1: importing Victron.VenusOS is not allowed. A Branding file '
                         'may import only Victron.Branding, QtQml, QtQuick.')
        self.assertEqual(errors[1], '3:5: "Qt.quit" is not allowed in a Branding file. '
                         'Do not start other objects, load scripts, or do I/O from this file.')

    def test_assigned_properties_are_line_start_names(self):
        assigned = []
        errors = branding.check_branding_text(
            'Branding.qml',
            'import Victron.Branding\nBranding {\n    color_brand: "#003366"\n'
            '    splash_logo_icon_preserve_colors: true\n    splash_logo_icon: "logo.svg"\n'
            '    color_brand: "#000"\n}\n',
            ['color_brand', 'splash_logo_icon', 'splash_logo_icon_preserve_colors', 'color_success'],
            assigned)
        self.assertEqual(errors, [])
        self.assertEqual(assigned, [
            'color_brand', 'splash_logo_icon_preserve_colors', 'splash_logo_icon'])

        missed = []
        self.assertEqual(self.check(
            'import Victron.Branding\n// color_success: "green"\n'
            'Branding { color_brand: "#003366" }\n    property string color_warning: "#ff0"\n',
            missed), [])
        self.assertEqual(missed, [])

    def test_packs_image_and_font_files_under_the_directory(self):
        # No directory is created. open and os.walk are mocked, and the walk
        # mock only descends into names the caller left in dirnames.
        directory = 'Plugin'
        branding_path = os.path.join(directory, 'Branding.qml')
        text = 'import Victron.Branding\nBranding {\n    color_brand: "#003366"\n}\n'
        tree = {
            directory: (['fonts', 'nested', '.hidden'], ['Branding.qml', 'logo.svg', 'gauge.gif', 'notes.txt']),
            os.path.join(directory, 'fonts'): ([], ['Brand.ttf']),
            os.path.join(directory, 'nested'): ([], ['mark.PNG']),
            os.path.join(directory, '.hidden'): ([], ['secret.svg']),
        }

        def walk(start):
            self.assertEqual(start, directory)
            pending = [start]
            while pending:
                root = pending.pop(0)
                entry = tree.get(root)
                self.assertIsNotNone(entry, root)
                dirnames = list(entry[0])
                yield root, dirnames, list(entry[1])
                for name in dirnames:
                    pending.append(os.path.join(root, name))

        with patch('builtins.open', mock_open(read_data=text)) as opened, \
                patch.object(branding.os, 'walk', side_effect=walk):
            errors, files = branding.check_branding_file(branding_path, PROPERTIES)
        opened.assert_called_once_with(branding_path, encoding='utf-8')
        self.assertEqual(errors, [])
        self.assertEqual(files, ['fonts/Brand.ttf', 'gauge.gif', 'logo.svg', 'nested/mark.PNG'])

    def test_rejects_invalid_utf8(self):
        def fail_open(path, *args, **kwargs):
            self.assertEqual(path, 'Branding.qml')
            self.assertEqual(kwargs.get('encoding'), 'utf-8')
            raise UnicodeDecodeError('utf-8', b'\xff', 0, 1, 'invalid start byte')

        with patch('builtins.open', side_effect=fail_open):
            errors, files = branding.check_branding_file('Branding.qml', ['color_brand'])
        self.assertEqual(files, [])
        self.assertEqual(errors, ['Branding.qml:1:1: the file is not valid UTF-8.'])

    def test_packed_paths_are_relative_to_the_working_directory(self):
        self.assertEqual(branding.branding_packed_paths('Branding.qml', ['logo.svg', 'fonts/a.ttf']),
                         ['logo.svg', 'fonts/a.ttf'])
        self.assertEqual(branding.branding_packed_paths('examples/guiv2examples.BrandingExample/Branding.qml',
                                                        ['logo.svg']),
                         ['examples/guiv2examples.BrandingExample/logo.svg'])


class BrandingCompilerDelegationTest(unittest.TestCase):
    def test_plugin_compiler_runs_the_branding_compiler_for_branding(self):
        script = os.path.join(TOOLS_DIR, 'gui-v2-plugin-compiler.py')
        directory = os.path.join(EXAMPLES_DIR, 'guiv2examples.BrandingExample')
        completed = subprocess.run(
            [sys.executable, script, '--appid', 'guiv2examples', '--pluginname', 'BrandingExample',
             '--plugintitle', 'Branding Example', '--branding', 'Branding.qml', '--settings', 'Page.qml'],
            cwd=directory, capture_output=True, text=True)
        output = completed.stdout + completed.stderr
        self.assertNotEqual(completed.returncode, 0, output)
        self.assertIn('a plugin with a Branding integration may contain only', output)
        self.assertIn('--settings', output)


class BrandingOptionsFileTest(unittest.TestCase):
    """The branding compiler reads an --options file as the plugin compiler does. The plugin
    compiler passes its --options on when the file sets branding."""

    def run_main(self, args, options):
        branding.plugin_compiler()  # Loaded before open() is replaced.
        with patch('builtins.open', mock_open(read_data=json.dumps(options))), \
                patch.object(branding, 'compile_branding_plugin') as compile_plugin, \
                contextlib.redirect_stdout(io.StringIO()) as output:
            with self.assertRaises(SystemExit) as exited:
                branding.main(['--appid', 'OemApp', '--pluginname', 'OemName', '--plugintitle', 'Oem Name'] + args)
        return exited.exception.code, compile_plugin, output.getvalue()

    def test_options_from_an_options_file(self):
        # The other integration options are read too, so that compiling rejects them.
        code, compile_plugin, output = self.run_main(
            ['--options', 'options.json'], {'branding': 'Branding.qml', 'version': '2.1', 'settings': 'Page.qml'})
        self.assertEqual(code, 0, output)
        args = compile_plugin.call_args.args[0]
        self.assertEqual((args.branding, args.version, args.settings), ('Branding.qml', '2.1', 'Page.qml'))

    def test_command_line_replaces_the_options_file(self):
        code, compile_plugin, output = self.run_main(
            ['--options', 'options.json', '--version', '3.0'], {'branding': 'Branding.qml', 'version': '2.1'})
        self.assertEqual(code, 0, output)
        self.assertEqual(compile_plugin.call_args.args[0].version, '3.0')

    def test_plugin_title_is_required_and_checked(self):
        code, compile_plugin, output = self.run_main(['--branding', 'Branding.qml', '--plugintitle', ''], {})
        self.assertNotEqual(code, 0)
        self.assertIn('--plugintitle is required', output)
        compile_plugin.assert_not_called()
        code, compile_plugin, output = self.run_main(
            ['--branding', 'Branding.qml', '--plugintitle', 'Oem Branding'], {})
        self.assertEqual(code, 0, output)
        self.assertEqual(compile_plugin.call_args.args[0].plugintitle, 'Oem Branding')
        code, compile_plugin, output = self.run_main(
            ['--branding', 'Branding.qml', '--plugintitle', 'Oem\nBranding'], {})
        self.assertNotEqual(code, 0)
        self.assertIn('--plugintitle must be one line', output)
        compile_plugin.assert_not_called()

    def test_options_file_cannot_be_the_plugin_file(self):
        code, compile_plugin, output = self.run_main(['--options', 'OemApp.OemName.json'], {'branding': 'Branding.qml'})
        self.assertNotEqual(code, 0)
        self.assertIn('the --options file cannot be OemApp.OemName.json', output)
        compile_plugin.assert_not_called()

    def test_options_file_sets_the_plugin_name(self):
        branding.plugin_compiler()
        for appIdKey, pluginNameKey in (('appid', 'pluginname'), ('AppId', 'PluginName')):
            with self.subTest(appIdKey=appIdKey):
                options = {appIdKey: 'OemApp', pluginNameKey: 'OemName', 'plugintitle': 'Oem Name',
                           'branding': 'Branding.qml'}
                with patch('builtins.open', mock_open(read_data=json.dumps(options))), \
                        patch.object(branding, 'compile_branding_plugin') as compile_plugin, \
                        contextlib.redirect_stdout(io.StringIO()) as output:
                    with self.assertRaises(SystemExit) as exited:
                        branding.main(['--options', 'options.json'])
                self.assertEqual(exited.exception.code, 0, output.getvalue())
                self.assertEqual(compile_plugin.call_args.args[0].name, 'OemApp.OemName')

    def test_options_file_key_given_twice(self):
        code, compile_plugin, output = self.run_main(
            ['--options', 'options.json'], {'appid': 'OemApp', 'AppId': 'Other', 'branding': 'Branding.qml'})
        self.assertNotEqual(code, 0)
        self.assertIn("'AppId' is given more than once", output)
        compile_plugin.assert_not_called()

    def test_missing_app_id_fails_before_compile(self):
        with patch.object(branding, 'compile_branding_plugin') as compile_plugin, \
                contextlib.redirect_stdout(io.StringIO()) as output:
            with self.assertRaises(SystemExit) as exited:
                branding.main(['--pluginname', 'OemName', '--branding', 'Branding.qml'])
        self.assertEqual(exited.exception.code, 1)
        self.assertIn('--appid is required', output.getvalue())
        compile_plugin.assert_not_called()


class RccArgumentTest(unittest.TestCase):
    """--rcc needs a file name. Without one, each compiler stops with a usage error."""

    def test_plugin_compiler(self):
        script = os.path.join(TOOLS_DIR, 'gui-v2-plugin-compiler.py')
        with tempfile.TemporaryDirectory() as work:
            result = subprocess.run([sys.executable, '-B', script, '-n', 'OemName', '--rcc'],
                                    cwd=work, capture_output=True, text=True)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn('--rcc: expected one argument', result.stderr)

    def test_branding_compiler(self):
        with patch.object(branding, 'compile_branding_plugin') as compile_plugin, \
                contextlib.redirect_stderr(io.StringIO()) as errors:
            with self.assertRaises(SystemExit) as exited:
                branding.main(['-n', 'OemName', '--branding', 'Branding.qml', '--rcc'])
        self.assertEqual(exited.exception.code, 2)
        self.assertIn('--rcc: expected one argument', errors.getvalue())
        compile_plugin.assert_not_called()


class MixedIntegrationTest(unittest.TestCase):
    def test_rejects_other_integrations_with_branding(self):
        others = ['--settings', '--devicelist', '--navigation', '--quickaccess', '--card']
        error = branding.mixed_integration_error(True, others)
        self.assertIsNotNone(error)
        for option in others:
            self.assertIn(option, error)

    def test_allows_branding_alone_and_other_integrations_without_branding(self):
        self.assertIsNone(branding.mixed_integration_error(True, []))
        self.assertIsNone(branding.mixed_integration_error(False, ['--settings', '--card']))

    def test_other_integration_options_lists_only_the_ones_passed(self):
        self.assertEqual(branding.other_integration_options('', None, None, None, None), [])
        self.assertEqual(
            branding.other_integration_options('Page.qml', [['0x1']], ['Nav.qml'], 'Pane.qml', ['Card.qml']),
            ['--settings', '--devicelist', '--navigation', '--quickaccess', '--card'])


class QtToolLookupTest(unittest.TestCase):
    def which(self, found):
        def which(name, path=None):
            if path is None:
                return found.get(name)
            return found.get((name, path))
        return which

    def test_returns_tool_on_path(self):
        found = {'qmllint': '/usr/bin/qmllint'}
        with patch.object(compiler.shutil, 'which', side_effect=self.which(found)):
            self.assertEqual(compiler.find_qt_tool('qmllint'), '/usr/bin/qmllint')

    def test_returns_tool_next_to_lrelease(self):
        found = {
            'lrelease': '/opt/Qt/bin/lrelease',
            ('qmllint', '/opt/Qt/bin'): '/opt/Qt/bin/qmllint',
        }
        with patch.object(compiler.shutil, 'which', side_effect=self.which(found)):
            self.assertEqual(compiler.find_qt_tool('qmllint'), '/opt/Qt/bin/qmllint')

    def test_returns_usr_libexec_tool(self):
        found = {'lrelease': '/usr/bin/lrelease'}
        with patch.object(compiler.shutil, 'which', side_effect=self.which(found)), \
                patch.object(compiler.os.path, 'isfile', side_effect=lambda path: path == '/usr/libexec/rcc'):
            self.assertEqual(compiler.find_qt_tool('rcc'), '/usr/libexec/rcc')

    def test_does_not_return_lrelease_as_another_tool(self):
        # The old rewrite left these paths unchanged, and isfile() then matched lrelease itself.
        for lrelease in ('/opt/Qt/bin/lrelease', r'C:\Qt\6.8.3\msvc2022_64\bin\lrelease.exe'):
            with self.subTest(lrelease=lrelease):
                found = {'lrelease': lrelease}
                with patch.object(compiler.shutil, 'which', side_effect=self.which(found)), \
                        patch.object(compiler.os.path, 'isfile', return_value=True):
                    self.assertIsNone(compiler.find_qt_tool('qmllint'))

    def test_missing_tool_is_none(self):
        with patch.object(compiler.shutil, 'which', return_value=None):
            self.assertIsNone(compiler.find_qt_tool('qmllint'))

    def test_rcc_success_returns(self):
        result = compiler.subprocess.CompletedProcess(['rcc'], 0, '', '')
        with patch.object(compiler, 'find_qt_tool', return_value='/usr/bin/rcc'), \
                patch.object(compiler.subprocess, 'run', return_value=result):
            compiler.run_rcc('Plugin')

    def test_rcc_failure_stops_the_compiler(self):
        error = compiler.subprocess.CalledProcessError(1, 'rcc', stderr='bad qrc')
        with patch.object(compiler, 'find_qt_tool', return_value='/usr/bin/rcc'), \
                patch.object(compiler.subprocess, 'run', side_effect=error):
            with self.assertRaises(SystemExit) as raised:
                compiler.run_rcc('Plugin')
        self.assertEqual(raised.exception.code, 1)

    def test_missing_rcc_stops_the_compiler(self):
        with patch.object(compiler, 'find_qt_tool', return_value=None):
            with self.assertRaises(SystemExit) as raised:
                compiler.run_rcc('Plugin')
        self.assertEqual(raised.exception.code, 1)


class RequiredBrandingVersionTest(unittest.TestCase):
    PROPERTY_LIST = {
        'module': 'Victron.Branding',
        'version': '2.3',
        'properties': [
            {'name': 'a', 'type': 'color', 'since': '2.0'},
            {'name': 'b', 'type': 'color', 'since': '2.3'},
            {'name': 'c', 'type': 'color', 'since': '2.1'},
        ],
    }

    def test_lowest_version_that_has_every_assigned_property(self):
        cases = {
            (): '2.0',
            ('a',): '2.0',
            ('c',): '2.1',
            ('a', 'c'): '2.1',
            ('b', 'a', 'c'): '2.3',
        }
        for assigned, expected in cases.items():
            with self.subTest(assigned=assigned):
                self.assertEqual(branding.required_branding_version(self.PROPERTY_LIST, list(assigned)), expected)

    def test_checked_in_property_list(self):
        propertyList = branding.load_branding_property_list()
        major = propertyList['version'].split('.')[0]
        self.assertEqual(branding.required_branding_version(propertyList, []), major + '.0')
        for prop in propertyList['properties']:
            with self.subTest(property=prop['name']):
                self.assertEqual(branding.required_branding_version(propertyList, [prop['name']]), prop['since'])


class ExampleBrandingTest(unittest.TestCase):
    """The example custom branding plugins in examples/ pass the checks that the compiler runs."""

    # Example directory: the image and font files, other than Branding.qml, that the compiler packs.
    EXAMPLES = {
        'guiv2examples.BrandingExample': ['logo.svg', 'splash_gauge.gif', 'wordmark.svg'],
        'guiv2examples.BrandingMinimalExample': [],
    }

    def test_branding_check(self):
        propertyList = branding.load_branding_property_list()
        firstVersion = propertyList['version'].split('.')[0] + '.0'
        for name, expectedFiles in self.EXAMPLES.items():
            with self.subTest(example=name):
                assigned = []
                errors, files = branding.check_branding_file(
                    os.path.join(EXAMPLES_DIR, name, 'Branding.qml'), PROPERTIES, assigned)
                self.assertEqual(errors, [])
                self.assertEqual(files, expectedFiles)
                self.assertIn('color_brand', assigned)
                self.assertEqual(branding.required_branding_version(propertyList, assigned), firstVersion)

    # tests/CMakeLists.txt sets these to qmllint and the build directory, which holds Victron.Branding.
    def test_qmllint(self):
        qmllint = os.environ.get('GUI_V2_QMLLINT')
        importPath = os.environ.get('GUI_V2_QML_IMPORT_PATH')
        if not qmllint or not importPath:
            self.skipTest('GUI_V2_QMLLINT and GUI_V2_QML_IMPORT_PATH are not set')
        # CI runs ctest with QT_DEBUG_PLUGINS=1. qmllint then logs plugin
        # metadata; that is not a lint error, so do not pass the flag through.
        env = os.environ.copy()
        env.pop('QT_DEBUG_PLUGINS', None)
        for name in self.EXAMPLES:
            with self.subTest(example=name):
                result = subprocess.run([qmllint, '-I', importPath, os.path.join(EXAMPLES_DIR, name, 'Branding.qml')],
                                        capture_output=True, text=True, env=env)
                self.assertEqual((result.returncode, (result.stdout + result.stderr).strip()), (0, ''))


class RccTest(unittest.TestCase):
    """reimpl_qt_rcc writes the same resource as Qt's rcc."""

    REPO_DIR = os.path.join(TOOLS_DIR, '..')
    # Files in different directories, two files with the same name, and files that rcc compresses
    # and does not compress: FullApiExample_Settings.qml compresses by 67% and FullApiExample_Device.qml
    # by 72%, either side of the 70% that rcc needs.
    FILES = [
        'examples/guiv2examples.BrandingExample/Branding.qml',
        'examples/guiv2examples.BrandingExample/logo.svg',
        'examples/guiv2examples.BrandingExample/splash_gauge.gif',
        'examples/guiv2examples.BrandingExample/wordmark.svg',
        'examples/guiv2examples.BrandingMinimalExample/Branding.qml',
        'examples/guiv2examples.FullApiExample/FullApiExample_Device.qml',
        'examples/guiv2examples.FullApiExample/FullApiExample_Settings.qml',
        'tools/branding-properties.json',
    ]

    @staticmethod
    def entries(resource):
        """The header's version and flags, then each tree entry with its name and data instead of
        their offsets, which depend on the order in which the names and data are written."""
        version, tree, data, names, flags = struct.unpack('>IIIII', resource[4:24])

        def name(offset):
            length, name_hash = struct.unpack('>HI', resource[names + offset:names + offset + 6])
            return name_hash, resource[names + offset + 6:names + offset + 6 + 2 * length].decode('utf-16-be')

        entries = [resource[:4], version, flags]
        for index in range((len(resource) - tree) // 22):
            entry = resource[tree + 22 * index:tree + 22 * (index + 1)]
            name_offset, entry_flags = struct.unpack('>IH', entry[:6])
            modified = struct.unpack('>Q', entry[14:])[0]
            entry_name = name(name_offset) if index > 0 else None
            if entry_flags & branding.RCC_FLAG_DIRECTORY:
                entries.append((entry_name, entry_flags, struct.unpack('>II', entry[6:14]), modified))
            else:
                territory, language, data_offset = struct.unpack('>HHI', entry[6:14])
                size = struct.unpack('>I', resource[data + data_offset:data + data_offset + 4])[0]
                payload = resource[data + data_offset + 4:data + data_offset + 4 + size]
                entries.append((entry_name, entry_flags, territory, language, modified, payload))
        return entries

    # tests/CMakeLists.txt sets this to Qt's rcc.
    def test_same_as_qt_rcc(self):
        rcc = os.environ.get('GUI_V2_RCC')
        if not rcc:
            self.skipTest('GUI_V2_RCC is not set')
        qrc = '<RCC><qresource prefix="/Test">%s</qresource></RCC>' % ''.join(
            '<file>%s</file>' % path for path in self.FILES)
        # rcc reads the .qrc from stdin and writes the resource to stdout.
        with patch.dict(os.environ, {'SOURCE_DATE_EPOCH': '1700000000'}):
            expected = subprocess.run([rcc, '-binary', '-compress-algo', 'zlib', '-'], input=qrc.encode(),
                                      cwd=self.REPO_DIR, capture_output=True, check=True).stdout
            written = branding.reimpl_qt_rcc('Test', self.FILES, self.REPO_DIR)
        self.assertEqual(self.entries(written), self.entries(expected))
        file_flags = [entry[1] for entry in self.entries(written)[3:] if len(entry) == 6]
        self.assertIn(branding.RCC_FLAG_COMPRESSED, file_flags)
        self.assertIn(0, file_flags)


if __name__ == '__main__':
    unittest.main()
