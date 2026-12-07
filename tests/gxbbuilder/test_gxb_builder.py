#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/gui-v2-gxb-builder.py: the custom branding plugin it builds or packs, the
# installer's logo and the SSH keys it packs, the values it rejects, and a start-up logo given
# without the other one. The .gxb files are built in memory.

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
spec = importlib.util.spec_from_file_location('gxbbuilder', os.path.join(TOOLS_DIR, 'gui-v2-gxb-builder.py'))
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)
branding_compiler = builder.branding_compiler

BRANDING = 6
SETTINGS = 1


LOGO = ('Logo.SVG', b'<svg xmlns="http://www.w3.org/2000/svg" width="200" height="40"/>')
INSTALLER = {'company': 'Example Co', 'logo': LOGO}
SSH_KEY = ('authorized_keys', b'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5 installer@example.com\n')
LICENSE = b'license text'
BRAND_ICON = ('splash-icon.svg', b'<svg>brand icon</svg>')
BRAND_WORDMARK = ('splash-text.png', b'brand wordmark png')


def compiled_plugin(name, types):
    """Returns a (file name, contents) pair of a compiled plugin with integrations of these types."""
    data = {
        'name': name,
        'version': '1.0',
        'integrations': [{'type': t, 'url': 'qrc:/%s/File.qml' % name} for t in types],
        'resource': base64.b64encode(b'resource data').decode('ascii'),
    }
    return (name + '.json', json.dumps(data).encode('utf-8'))


def build(app_id='Example', app_name='Example brand', license_data=LICENSE, **kwargs):
    return builder.build_gxb(app_id, app_name, license_data, **kwargs)


def unzip(data):
    return zipfile.ZipFile(io.BytesIO(data))


def contents_of(data):
    """The manifest in a .gxb file, and the files in its <AppId>.zip, by path."""
    outer = unzip(data)
    manifest = json.loads(outer.read('gxapp.json'))
    inner = unzip(outer.read(manifest['AppId'] + '.zip'))
    return manifest, {path: inner.read(path) for path in inner.namelist()}


def resource_files(resource, plugin_name):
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
    assert directories == [plugin_name], directories
    return files


BUILT_PLUGIN_PATH = 'gui-v2/Example.Branding.json'


def built_plugin_of(data):
    """The plugin Example.Branding that a .gxb file holds, and the files in its resource."""
    _, files = contents_of(data)
    plugin = json.loads(files[BUILT_PLUGIN_PATH])
    return plugin, resource_files(base64.b64decode(plugin['resource']), 'Example.Branding')


def qml_values(text):
    """The values that a generated QML file assigns, as Python values."""
    return {name.strip(): json.loads(value) for name, value in
            (line.split(':', 1) for line in text.splitlines() if line.startswith('\t'))}


class BuildTest(unittest.TestCase):
    def assertBranding(self, data, values, images):
        """Checks the built plugin Example.Branding: its Branding.qml assigns values, and its
        resource holds Branding.qml and images, a dict of contents by path."""
        manifest, files = contents_of(data)
        self.assertEqual(manifest['Components']['Gui'], ['Example.Branding'])
        self.assertIn(BUILT_PLUGIN_PATH, files)

        plugin, resource = built_plugin_of(data)
        self.assertEqual(plugin['name'], 'Example.Branding')
        self.assertEqual(plugin['integrations'], [{'type': BRANDING, 'url': 'qrc:/Example.Branding/Branding.qml'}])
        self.assertEqual(plugin['translations'], [])
        self.assertEqual(plugin['requiredBrandingVersion'], '1.0')
        self.assertEqual(sorted(resource), sorted(['Branding.qml'] + list(images)))
        for path, image in images.items():
            self.assertEqual(resource[path], image)

        text = resource['Branding.qml'].decode('utf-8')
        property_names = [prop['name'] for prop in branding_compiler.load_branding_property_list()['properties']]
        assigned = []
        self.assertEqual(branding_compiler.check_branding_text('Branding.qml', text, property_names, assigned), [])
        self.assertEqual(assigned, list(values))
        self.assertEqual(qml_values(text), values)
        return manifest, files, plugin

    def test_built_branding(self):
        data, warnings = build(version='2.3', brand_color='#5A189A', brand_icon=BRAND_ICON,
                               brand_wordmark=BRAND_WORDMARK)
        self.assertEqual(warnings, [])
        manifest, files, plugin = self.assertBranding(
            data,
            {'color_brand': '#5A189A', 'color_info': '#5A189A', 'splash_logo_icon': 'brand_icon.svg',
             'splash_logo_text': 'brand_wordmark.png'},
            {'brand_icon.svg': BRAND_ICON[1], 'brand_wordmark.png': BRAND_WORDMARK[1]})
        self.assertEqual(plugin['version'], '2.3')
        self.assertEqual(manifest, {
            'AppName': 'Example brand',
            'AppId': 'Example',
            'Version': '2.3',
            'SchemaVersion': '1.0',
            'Components': {'Gui': ['Example.Branding']},
        })
        self.assertEqual(list(files), [BUILT_PLUGIN_PATH])

    def test_brand_color_only(self):
        data, warnings = build(brand_color='#5a189a')
        self.assertEqual(warnings, [])
        self.assertBranding(data, {'color_brand': '#5a189a', 'color_info': '#5a189a'}, {})

    def test_start_up_logos_only(self):
        data, warnings = build(brand_icon=BRAND_ICON, brand_wordmark=BRAND_WORDMARK)
        self.assertEqual(warnings, [])
        self.assertBranding(data, {'splash_logo_icon': 'brand_icon.svg', 'splash_logo_text': 'brand_wordmark.png'},
                            {'brand_icon.svg': BRAND_ICON[1], 'brand_wordmark.png': BRAND_WORDMARK[1]})

    def test_same_input_gives_the_same_file(self):
        def build_branding():
            return build(brand_color='#5A189A', brand_icon=BRAND_ICON, brand_wordmark=BRAND_WORDMARK)

        with patch.dict(os.environ):
            # SOURCE_DATE_EPOCH would fix the time in the resource anyway.
            os.environ.pop('SOURCE_DATE_EPOCH', None)
            first = build_branding()
            # A build at another time gives the same file.
            with patch('time.time', return_value=4102444800.0):
                self.assertEqual(build_branding(), first)

    def test_compiled_branding_plugin(self):
        branding_plugin = compiled_plugin('Example.MyBranding', [BRANDING])
        data, warnings = build(branding_plugin=branding_plugin)
        self.assertEqual(warnings, [])
        manifest, files = contents_of(data)
        self.assertEqual(manifest['Components'], {'Gui': ['Example.MyBranding']})
        self.assertEqual(files, {'gui-v2/Example.MyBranding.json': branding_plugin[1]})

    def test_installer_only(self):
        data, warnings = build(company_address='1 Example Street', contact='A. Person', email='a@example.com',
                               website='https://example.com', phone='+31 10', **INSTALLER)
        self.assertEqual(warnings, [])
        outer = unzip(data)
        self.assertEqual(outer.namelist(), ['gxapp.json', 'LICENSE', 'Example.zip', 'SHA256SUMS'])
        self.assertEqual(outer.read('LICENSE'), LICENSE)
        manifest, files = contents_of(data)
        self.assertEqual(manifest, {
            'AppName': 'Example brand',
            'AppId': 'Example',
            'Version': '1.0',
            'SchemaVersion': '1.0',
            'Company': 'Example Co',
            'CompanyAddress': '1 Example Street',
            'Contact': 'A. Person',
            'Email': 'a@example.com',
            'Website': 'https://example.com',
            'Phone': '+31 10',
            'Components': {'Logo': 'Logo.SVG'},
        })
        self.assertEqual(files, {'logos/Logo.SVG': LOGO[1]})

    def test_logo_without_a_company(self):
        data, warnings = build(logo=LOGO)
        self.assertEqual(len(warnings), 1)
        self.assertIn('--logo is not shown without --company', warnings[0])
        manifest, files = contents_of(data)
        self.assertNotIn('Company', manifest)
        self.assertEqual(manifest['Components'], {'Logo': 'Logo.SVG'})
        self.assertEqual(files, {'logos/Logo.SVG': LOGO[1]})

    def test_component_file_names(self):
        logo = ('Example-Co_logo.2.svg', LOGO[1])
        ssh_key = ('installer-keys_2.pub', SSH_KEY[1])
        _, files = contents_of(build(logo=logo, ssh_key=ssh_key, company='Example Co')[0])
        self.assertEqual(sorted(files), ['logos/' + logo[0], 'ssh/' + ssh_key[0]])

    def test_ssh_key_size(self):
        ssh_key = ('authorized_keys', b'k' * 64 * 1024)
        _, files = contents_of(build(ssh_key=ssh_key)[0])
        self.assertEqual(files, {'ssh/authorized_keys': ssh_key[1]})

    def test_ssh_key_only(self):
        data, warnings = build(ssh_key=SSH_KEY)
        self.assertEqual(warnings, [])
        manifest, files = contents_of(data)
        self.assertEqual(manifest['Components'], {'Sshkey': 'authorized_keys'})
        self.assertEqual(files, {'ssh/authorized_keys': SSH_KEY[1]})

    def test_branding_installer_and_ssh_key(self):
        data, warnings = build(brand_color='#5A189A', ssh_key=SSH_KEY, **INSTALLER)
        self.assertEqual(warnings, [])
        manifest, files, _ = self.assertBranding(data, {'color_brand': '#5A189A', 'color_info': '#5A189A'}, {})
        self.assertEqual(manifest['Components'],
                         {'Gui': ['Example.Branding'], 'Logo': 'Logo.SVG', 'Sshkey': 'authorized_keys'})
        self.assertEqual(list(files), [BUILT_PLUGIN_PATH, 'logos/Logo.SVG', 'ssh/authorized_keys'])

    def test_company_without_a_logo_is_only_the_maker(self):
        data, _ = build(brand_color='#5A189A', company='Example Co')
        manifest, files = contents_of(data)
        self.assertEqual(manifest['Company'], 'Example Co')
        self.assertEqual(manifest['Components'], {'Gui': ['Example.Branding']})
        self.assertEqual(list(files), [BUILT_PLUGIN_PATH])

    def test_one_start_up_logo_is_ignored(self):
        for kwargs, given in (({'brand_icon': BRAND_ICON}, '--brand-icon'),
                              ({'brand_wordmark': BRAND_WORDMARK}, '--brand-wordmark')):
            with self.subTest(given=given):
                data, warnings = build(**dict(INSTALLER, **kwargs))
                self.assertEqual(len(warnings), 1)
                self.assertIn(given, warnings[0])
                manifest, files = contents_of(data)
                self.assertEqual(list(manifest['Components']), ['Logo'])
                self.assertEqual(sorted(files), ['logos/Logo.SVG'])

        data, warnings = build(brand_color='#5A189A', brand_icon=BRAND_ICON)
        self.assertEqual(len(warnings), 1)
        self.assertBranding(data, {'color_brand': '#5A189A', 'color_info': '#5A189A'}, {})


class RejectTest(unittest.TestCase):
    def assertRejected(self, **kwargs):
        with self.assertRaises(builder.PackageError):
            build(**kwargs)

    def test_needs_a_component(self):
        self.assertRejected()
        self.assertRejected(company='Example Co')
        self.assertRejected(brand_icon=BRAND_ICON)

    def test_needs_a_license(self):
        for license_data in (None, b''):
            with self.subTest(license_data=license_data):
                self.assertRejected(license_data=license_data, **INSTALLER)

    def test_logo_files(self):
        for logo in (('logo.gif', b'gif'), ('logo', b'<svg/>')):
            with self.subTest(logo=logo[0]):
                self.assertRejected(**dict(INSTALLER, logo=logo))

    def test_component_file_names(self):
        for name in ('my logo.svg', 'logo+1.svg', 'l\u00f6go.svg', 'logo\u00a0.png'):
            with self.subTest(logo=name):
                with self.assertRaisesRegex(builder.PackageError, 'rename the --logo file'):
                    build(**dict(INSTALLER, logo=(name, LOGO[1])))
        for name in ('installer keys.pub', 'keys~'):
            with self.subTest(ssh_key=name):
                with self.assertRaisesRegex(builder.PackageError, 'rename the --ssh-key file'):
                    build(ssh_key=(name, SSH_KEY[1]))

    def test_ssh_key_size(self):
        with self.assertRaisesRegex(builder.PackageError, 'must be at most 64 KiB'):
            build(ssh_key=('authorized_keys', b'k' * (64 * 1024 + 1)))

    def test_brand_color(self):
        for brand_color in ('5A189A', '#5A189', '#5A189A80', 'purple', '#5A189G'):
            with self.subTest(brand_color=brand_color):
                self.assertRejected(brand_color=brand_color)

    def test_start_up_logo_files(self):
        self.assertRejected(brand_icon=('icon.jpg', b'jpg'), brand_wordmark=BRAND_WORDMARK)
        self.assertRejected(brand_icon=BRAND_ICON, brand_wordmark=('wordmark', b'svg'))

    def test_app_fields(self):
        build(app_id='E' * 32, brand_color='#5A189A')
        for kwargs in ({'app_id': 'Example-App'}, {'app_id': 'Example_App'}, {'app_id': 'Example.App'},
                       {'app_id': 'E' * 33}, {'app_name': ' '}, {'version': '1'}, {'version': '1.0~beta'},
                       {'min_venus_os': '3'}, {'company': 'C' * 65}, {'description': 'two\nlines'}):
            with self.subTest(**kwargs):
                self.assertRejected(**dict(INSTALLER, **kwargs))

    def test_compiled_plugin_or_built_plugin(self):
        branding_plugin = compiled_plugin('Example.Branding', [BRANDING])
        for kwargs in ({'brand_color': '#5A189A'}, {'brand_icon': BRAND_ICON, 'brand_wordmark': BRAND_WORDMARK}):
            with self.subTest(**{key: str(value) for key, value in kwargs.items()}):
                self.assertRejected(branding_plugin=branding_plugin, **kwargs)

    def test_compiled_plugin_has_only_branding_integrations(self):
        for types in ([], [SETTINGS], [BRANDING, SETTINGS]):
            with self.subTest(types=types):
                self.assertRejected(branding_plugin=compiled_plugin('Example.Branding', types))

    def test_compiled_plugin_name_starts_with_the_app_id(self):
        for name in ('Other.Branding', 'Example_Branding', 'ExampleX.Branding'):
            with self.subTest(name=name):
                self.assertRejected(branding_plugin=compiled_plugin(name, [BRANDING]))


class MainTest(unittest.TestCase):
    LOGO_PATH = os.path.join('images', 'Logo.SVG')
    SSH_KEY_PATH = os.path.join('ssh', 'authorized_keys')
    FILES = {
        LOGO_PATH: LOGO[1],
        SSH_KEY_PATH: SSH_KEY[1],
        'Example.Branding.json': compiled_plugin('Example.Branding', [BRANDING])[1],
        'LICENSE.txt': LICENSE,
    }

    def run_main(self, arguments):
        # Read the property list before open() is replaced.
        property_list = branding_compiler.load_branding_property_list()
        opened = mock_open()
        with patch.object(builder, 'read_file', side_effect=lambda path, what: self.FILES[path]), \
                patch.object(branding_compiler, 'load_branding_property_list', return_value=property_list), \
                patch('builtins.open', opened), contextlib.redirect_stdout(io.StringIO()), \
                contextlib.redirect_stderr(io.StringIO()) as stderr:
            result = builder.main(arguments)
        return result, opened, stderr.getvalue()

    def test_writes_the_gxb(self):
        result, opened, _ = self.run_main(['--appid', 'Example', '--appname', 'Example brand',
                                           '--license', 'LICENSE.txt', '--brand-color', '#5A189A',
                                           '--company', 'Example Co', '--logo', self.LOGO_PATH,
                                           '--ssh-key', self.SSH_KEY_PATH])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('Example.gxb', 'wb')
        data = opened().write.call_args[0][0]
        manifest, files = contents_of(data)
        self.assertEqual(manifest['Version'], '1.0')
        self.assertEqual(manifest['Company'], 'Example Co')
        self.assertEqual(manifest['Components'],
                         {'Gui': ['Example.Branding'], 'Logo': 'Logo.SVG', 'Sshkey': 'authorized_keys'})
        self.assertEqual(files['logos/Logo.SVG'], LOGO[1])
        self.assertEqual(files['ssh/authorized_keys'], SSH_KEY[1])
        self.assertEqual(unzip(data).read('LICENSE'), LICENSE)
        plugin, _ = built_plugin_of(data)
        self.assertEqual(plugin['version'], '1.0')

    def test_packs_a_compiled_branding_plugin(self):
        result, opened, _ = self.run_main(['--appid', 'Example', '--appname', 'Example brand',
                                           '--license', 'LICENSE.txt', '-b', 'Example.Branding.json',
                                           '--output', 'out.gxb'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('out.gxb', 'wb')
        _, files = contents_of(opened().write.call_args[0][0])
        self.assertEqual(files, {BUILT_PLUGIN_PATH: self.FILES['Example.Branding.json']})

    def test_error_writes_nothing(self):
        result, opened, stderr = self.run_main(['--appid', 'Example', '--appname', 'Example brand',
                                                '--license', 'LICENSE.txt', '--brand-color', 'purple'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('purple', stderr)

    def test_output_extension(self):
        arguments = ['--appid', 'Example', '--appname', 'Example brand', '--license', 'LICENSE.txt',
                     '--brand-color', '#5A189A', '--output']
        result, opened, _ = self.run_main(arguments + ['out'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('out.gxb', 'wb')
        result, opened, stderr = self.run_main(arguments + ['out.gxa'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('the output file out.gxa must end in .gxb', stderr)


if __name__ == '__main__':
    unittest.main()
