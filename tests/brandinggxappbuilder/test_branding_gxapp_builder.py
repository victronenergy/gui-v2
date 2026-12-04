#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/gui-v2-branding-gxapp-builder.py: the plugin it builds from the given values and
# images, the values it rejects, and the start-up logo given without the other one. The .gxapp
# files are built in memory.

import base64
import contextlib
import importlib.util
import io
import json
import os
import struct
import sys
import unittest
import zipfile
import zlib
from unittest.mock import mock_open, patch

TOOLS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools')

# Do not leave a __pycache__ directory in the source tree.
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location(
    'brandinggxappbuilder', os.path.join(TOOLS_DIR, 'gui-v2-branding-gxapp-builder.py'))
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)
branding_compiler = builder.branding_compiler

BRANDING = 6
INSTALLER = 7
ICON = ('square.svg', b'<svg>icon</svg>')
LOGO = ('Logo.PNG', b'logo png')
WORDMARK = ('wordmark.svg', b'<svg>wordmark</svg>')
BRAND_ICON = ('splash-icon.svg', b'<svg>brand icon</svg>')
BRAND_WORDMARK = ('splash-text.png', b'brand wordmark png')


def build(name='Example', version='1.0', title='Example Co', icon=ICON, logo=LOGO, **kwargs):
    return builder.build_branding_gxapp(name, version, title, icon, logo, **kwargs)


def plugin_of(data):
    """The compiled plugin in a .gxapp file, and the files in its resource, by path."""
    outer = zipfile.ZipFile(io.BytesIO(data))
    inner = zipfile.ZipFile(io.BytesIO(outer.read('Example.zip')))
    plugin = json.loads(inner.read('gui-v2/Example_Branding.json'))
    return plugin, resource_files(base64.b64decode(plugin['resource']))


def resource_files(resource):
    """The files in resource data that holds one directory of files."""
    _, tree, data, names, _ = struct.unpack('>IIIII', resource[4:24])

    def name(offset):
        length = struct.unpack('>H', resource[names + offset:names + offset + 2])[0]
        return resource[names + offset + 6:names + offset + 6 + 2 * length].decode('utf-16-be')

    directories = []
    files = {}
    for index in range(1, (len(resource) - tree) // 22):
        entry = resource[tree + 22 * index:tree + 22 * (index + 1)]
        name_offset, flags = struct.unpack('>IH', entry[:6])
        if flags & branding_compiler.RCC_FLAG_DIRECTORY:
            directories.append(name(name_offset))
            continue
        data_offset = struct.unpack('>I', entry[10:14])[0]
        size = struct.unpack('>I', resource[data + data_offset:data + data_offset + 4])[0]
        content = resource[data + data_offset + 4:data + data_offset + 4 + size]
        if flags & branding_compiler.RCC_FLAG_COMPRESSED:
            content = zlib.decompress(content[4:])
        files[name(name_offset)] = content
    assert directories == ['Example_Branding'], directories
    return files


def qml_values(text):
    """The values that a generated QML file assigns, as Python values."""
    return {name.strip(): json.loads(value) for name, value in
            (line.split(':', 1) for line in text.splitlines() if line.startswith('\t'))}


class BuildTest(unittest.TestCase):
    def setUp(self):
        property_list = branding_compiler.load_branding_property_list()
        self.installer_version = branding_compiler.installer_since(property_list)
        self.property_names = [prop['name'] for prop in property_list['properties']]

    def assertInstallerPasses(self, text, files):
        errors = (branding_compiler.check_branding_imports(
            text, branding_compiler.INSTALLER_IMPORTS, 'Installer file', 'Victron.Branding', 'Installer')
            + branding_compiler.check_branding_forbidden(text, 'Installer file'))
        self.assertEqual(errors, [])
        _, image_errors = branding_compiler.installer_image_errors(text, lambda path: path in files)
        self.assertEqual(image_errors, [])

    def test_installer_and_branding(self):
        title = 'Example "Co" \\ Müller\n'
        data, warnings = build(title=title, version='2.3', wordmark=WORDMARK, contact_name='Alex',
                               phone='+31 10', email='a@example.com', website='https://example.com',
                               brand_color='#5A189A', brand_icon=BRAND_ICON, brand_wordmark=BRAND_WORDMARK)
        self.assertEqual(warnings, [])
        self.assertEqual(json.loads(zipfile.ZipFile(io.BytesIO(data)).read('gxapp.json'))['title'], title)
        plugin, files = plugin_of(data)
        self.assertEqual(plugin['name'], 'Example_Branding')
        self.assertEqual(plugin['version'], '2.3')
        self.assertEqual(plugin['requiredBrandingVersion'], self.installer_version)
        self.assertEqual(plugin['integrations'], [
            {'type': BRANDING, 'url': 'qrc:/Example_Branding/Branding.qml'},
            {'type': INSTALLER, 'url': 'qrc:/Example_Branding/Installer.qml'},
        ])
        self.assertEqual(sorted(files), ['Branding.qml', 'Installer.qml', 'brand_icon.svg', 'brand_wordmark.png',
                                         'icon.svg', 'logo.png', 'wordmark.svg'])

        installer = files['Installer.qml'].decode('utf-8')
        self.assertInstallerPasses(installer, files)
        self.assertEqual(qml_values(installer), {
            'icon': 'icon.svg', 'wordmark': 'wordmark.svg', 'logo': 'logo.png', 'title': title,
            'contactName': 'Alex', 'phone': '+31 10', 'email': 'a@example.com', 'website': 'https://example.com'})
        for path, image in (('icon.svg', ICON), ('wordmark.svg', WORDMARK), ('logo.png', LOGO),
                            ('brand_icon.svg', BRAND_ICON), ('brand_wordmark.png', BRAND_WORDMARK)):
            self.assertEqual(files[path], image[1])

        branding = files['Branding.qml'].decode('utf-8')
        assigned = []
        self.assertEqual(branding_compiler.check_branding_text('Branding.qml', branding, self.property_names,
                                                               assigned), [])
        self.assertEqual(assigned, ['color_brand', 'color_info', 'splash_logo_icon', 'splash_logo_text'])
        self.assertEqual(qml_values(branding), {
            'color_brand': '#5A189A', 'color_info': '#5A189A', 'splash_logo_icon': 'brand_icon.svg',
            'splash_logo_text': 'brand_wordmark.png'})

    def test_installer_only(self):
        data, warnings = build()
        self.assertEqual(warnings, [])
        plugin, files = plugin_of(data)
        self.assertEqual(plugin['requiredBrandingVersion'], self.installer_version)
        self.assertEqual(plugin['integrations'], [{'type': INSTALLER, 'url': 'qrc:/Example_Branding/Installer.qml'}])
        self.assertEqual(sorted(files), ['Installer.qml', 'icon.svg', 'logo.png'])
        installer = files['Installer.qml'].decode('utf-8')
        self.assertInstallerPasses(installer, files)
        self.assertEqual(qml_values(installer), {'icon': 'icon.svg', 'logo': 'logo.png', 'title': 'Example Co'})

    def test_one_start_up_logo_is_ignored(self):
        for kwargs, given in (({'brand_icon': BRAND_ICON}, '--brand-icon'),
                              ({'brand_wordmark': BRAND_WORDMARK}, '--brand-wordmark')):
            with self.subTest(given=given):
                data, warnings = build(**kwargs)
                self.assertEqual(len(warnings), 1)
                self.assertIn(given, warnings[0])
                plugin, files = plugin_of(data)
                self.assertEqual([integration['type'] for integration in plugin['integrations']], [INSTALLER])
                self.assertEqual(sorted(files), ['Installer.qml', 'icon.svg', 'logo.png'])

        data, warnings = build(brand_color='#5A189A', brand_icon=BRAND_ICON)
        self.assertEqual(len(warnings), 1)
        _, files = plugin_of(data)
        self.assertEqual(qml_values(files['Branding.qml'].decode('utf-8')),
                         {'color_brand': '#5A189A', 'color_info': '#5A189A'})
        self.assertNotIn('brand_icon.svg', files)

    def test_rejects(self):
        for kwargs in ({'name': 'Example-App'}, {'name': 'E' * 56}, {'version': '1'}, {'title': ' '},
                       {'icon': None}, {'logo': None}, {'icon': ('icon.gif', b'gif')},
                       {'wordmark': ('wordmark', b'svg')},
                       {'brand_icon': ('icon.jpg', b'jpg'), 'brand_wordmark': BRAND_WORDMARK},
                       {'brand_color': '5A189A'}, {'brand_color': '#5A189'}, {'brand_color': '#5A189A80'},
                       {'brand_color': 'purple'}, {'brand_color': '#5A189G'}):
            with self.subTest(**{key: str(value) for key, value in kwargs.items()}):
                with self.assertRaises(builder.GxappError):
                    build(**kwargs)
        build(name='E' * 55)


class MainTest(unittest.TestCase):
    def test_writes_the_gxapp(self):
        files = {os.path.join('images', 'square.svg'): ICON[1], 'Logo.PNG': LOGO[1]}
        property_list = branding_compiler.load_branding_property_list()
        opened = mock_open()
        with patch.object(builder, '_read', side_effect=lambda path, what: files[path]), \
                patch.object(branding_compiler, 'load_branding_property_list', return_value=property_list), \
                patch('builtins.open', opened), contextlib.redirect_stdout(io.StringIO()):
            result = builder.main(['--name', 'Example', '--title', 'Example Co',
                                   '--icon', os.path.join('images', 'square.svg'), '--logo', 'Logo.PNG'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('Example.gxapp', 'wb')
        plugin, resource = plugin_of(opened().write.call_args[0][0])
        self.assertEqual(plugin['version'], '1.0')
        self.assertEqual(resource['icon.svg'], ICON[1])
        self.assertEqual(resource['logo.png'], LOGO[1])

    def test_error_writes_nothing(self):
        opened = mock_open()
        with patch.object(builder, '_read', return_value=b'<svg/>'), patch('builtins.open', opened), \
                contextlib.redirect_stderr(io.StringIO()) as stderr:
            result = builder.main(['--name', 'Example', '--title', 'Example Co', '--icon', 'icon.svg',
                                   '--logo', 'logo.svg', '--brand-color', 'purple'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('purple', stderr.getvalue())


if __name__ == '__main__':
    unittest.main()
