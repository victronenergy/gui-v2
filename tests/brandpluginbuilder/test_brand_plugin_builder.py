#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/gui-v2-brand-plugin-builder.py: the custom branding plugin it builds, and the
# values it rejects. The plugins are built in memory.

import base64
import contextlib
import importlib.util
import io
import json
import os
import struct
import sys
import unittest
import zlib
from unittest.mock import mock_open, patch

TOOLS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools')

# Do not leave a __pycache__ directory in the source tree.
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('brandpluginbuilder',
                                              os.path.join(TOOLS_DIR, 'gui-v2-brand-plugin-builder.py'))
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)
branding_compiler = builder.branding_compiler

BRANDING = 6
BRAND_ICON = ('splash-icon.svg', b'<svg>brand icon</svg>')
BRAND_WORDMARK = ('splash-text.PNG', b'brand wordmark png')
GAUGE_ANIMATION = ('gauge.gif', b'gauge animation gif')
GAUGE_ANIMATION_LIGHT = ('gauge-light.GIF', b'light gauge animation gif')


def build(app_id='Example', colors=None, **kwargs):
    return builder.build_plugin(app_id, {'color_brand': '#5A189A'} if colors is None else colors, **kwargs)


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


def qml_values(text):
    """The values that a generated QML file assigns, as Python values."""
    return {name.strip(): json.loads(value) for name, value in
            (line.split(':', 1) for line in text.splitlines() if line.startswith('\t'))}


class BuildTest(unittest.TestCase):
    def assertBranding(self, built, name, title, values, images):
        """Checks a built plugin: it is called name and title, its Branding.qml assigns values, and
        its resource holds Branding.qml and images, a dict of contents by path. Returns the plugin."""
        file_name, data = built
        self.assertEqual(file_name, name + '.json')
        plugin = json.loads(data)
        self.assertEqual(plugin['name'], name)
        self.assertEqual(plugin['plugintitle'], title)
        self.assertEqual(plugin['integrations'], [{'type': BRANDING, 'url': 'qrc:/%s/Branding.qml' % name}])
        self.assertEqual(plugin['translations'], [])
        self.assertEqual(plugin['requiredBrandingVersion'], '1.0')

        resource = resource_files(base64.b64decode(plugin['resource']), name)
        self.assertEqual(sorted(resource), sorted(['Branding.qml'] + list(images)))
        for path, image in images.items():
            self.assertEqual(resource[path], image)

        text = resource['Branding.qml'].decode('utf-8')
        property_names = [prop['name'] for prop in branding_compiler.load_branding_property_list()['properties']]
        assigned = []
        self.assertEqual(branding_compiler.check_branding_text('Branding.qml', text, property_names, assigned), [])
        self.assertEqual(assigned, list(values))
        self.assertEqual(qml_values(text), values)
        return plugin

    def test_brand_color_only(self):
        plugin = self.assertBranding(build(), 'Example.Branding', 'Branding',
                                     {'color_brand': '#5A189A', 'color_info': '#5A189A'}, {})
        self.assertEqual(plugin['version'], '1.0')

    def test_every_value(self):
        colors = {property_name: '#%06X' % index for index, (property_name, _) in enumerate(builder.COLORS)}
        built = build(app_id='OemApp', colors=colors, plugin_name='Look', plugin_title='Oem look', version='2.3',
                      light_mode_background_factor=0.45, brand_icon=BRAND_ICON, brand_wordmark=BRAND_WORDMARK,
                      preserve_icon_colors=True, preserve_wordmark_colors=True, gauge_animation=GAUGE_ANIMATION,
                      gauge_animation_light=GAUGE_ANIMATION_LIGHT)
        values = dict(colors)
        values.update({
            'light_mode_background_factor': 0.45,
            'splash_logo_icon': 'brand_icon.svg',
            'splash_logo_text': 'brand_wordmark.png',
            'splash_gauge_animation': 'gauge_animation.gif',
            'splash_gauge_animation_light': 'gauge_animation_light.gif',
            'splash_logo_icon_preserve_colors': True,
            'splash_logo_text_preserve_colors': True,
        })
        plugin = self.assertBranding(built, 'OemApp.Look', 'Oem look', values, {
            'brand_icon.svg': BRAND_ICON[1],
            'brand_wordmark.png': BRAND_WORDMARK[1],
            'gauge_animation.gif': GAUGE_ANIMATION[1],
            'gauge_animation_light.gif': GAUGE_ANIMATION_LIGHT[1],
        })
        self.assertEqual(plugin['version'], '2.3')
        self.assertNotEqual(colors['color_info'], colors['color_brand'])

    def test_same_input_gives_the_same_file(self):
        def build_branding():
            return build(brand_icon=BRAND_ICON, brand_wordmark=BRAND_WORDMARK)

        with patch.dict(os.environ):
            # If SOURCE_DATE_EPOCH were set, the test would pass even if the builder did not fix the
            # time in the resource.
            os.environ.pop('SOURCE_DATE_EPOCH', None)
            first = build_branding()
            # A build at another time gives the same file.
            with patch('time.time', return_value=4102444800.0):
                self.assertEqual(build_branding(), first)


class RejectTest(unittest.TestCase):
    def assertRejected(self, message, **kwargs):
        with self.assertRaisesRegex(builder.BuildError, message):
            build(**kwargs)

    def test_needs_a_brand_color(self):
        self.assertRejected('--brand-color is required', colors={})
        self.assertRejected('--brand-color is required', colors={'color_brand': '', 'color_info': '#5A189A'})

    def test_colors(self):
        for value in ('5A189A', '#5A189', '#5A189A80', 'purple', '#5A189G'):
            for property_name, option in (('color_brand', '--brand-color'),
                                          ('color_font_secondary', '--font-secondary-color')):
                with self.subTest(option=option, value=value):
                    self.assertRejected(option, colors={'color_brand': '#5A189A', property_name: value})

    def test_light_mode_background_factor(self):
        colors = {'color_brand': '#5A189A', 'color_background_primary': '#101010'}
        build(colors=colors, light_mode_background_factor=2)
        for factor in (0, -1, 2.01, float('nan'), float('inf')):
            with self.subTest(factor=factor):
                self.assertRejected('must be more than 0, and at most 2', colors=colors,
                                    light_mode_background_factor=factor)
        self.assertRejected('needs --background-primary-color', light_mode_background_factor=1)

    def test_start_up_logos(self):
        self.assertRejected('give both', brand_icon=BRAND_ICON)
        self.assertRejected('give both', brand_wordmark=BRAND_WORDMARK)
        self.assertRejected('--preserve-icon-colors needs --brand-icon', preserve_icon_colors=True)
        self.assertRejected('--preserve-wordmark-colors needs --brand-wordmark', preserve_wordmark_colors=True)

    def test_image_files(self):
        self.assertRejected('--brand-icon icon.jpg', brand_icon=('icon.jpg', b'jpg'), brand_wordmark=BRAND_WORDMARK)
        self.assertRejected('--brand-wordmark wordmark', brand_icon=BRAND_ICON, brand_wordmark=('wordmark', b'svg'))
        self.assertRejected('--brand-icon gauge.gif', brand_icon=GAUGE_ANIMATION, brand_wordmark=BRAND_WORDMARK)
        self.assertRejected('--gauge-animation gauge.svg', gauge_animation=('gauge.svg', b'<svg/>'))
        self.assertRejected('--gauge-animation-light gauge.png', gauge_animation_light=('gauge.png', b'png'))

    def test_names(self):
        build(app_id='E' * 32, plugin_name='P' * 32, plugin_title='T' * 64)
        for kwargs in ({'app_id': 'Example-App'}, {'app_id': 'Example.App'}, {'app_id': 'E' * 33},
                       {'plugin_name': 'My Branding'}, {'plugin_name': ''}, {'plugin_title': ' '},
                       {'plugin_title': 'two\nlines'}, {'plugin_title': 'T' * 65}):
            with self.subTest(**kwargs):
                with self.assertRaises(builder.BuildError):
                    build(**kwargs)

    def test_version(self):
        for version in ('', ' '):
            with self.subTest(version=version):
                self.assertRejected('--version is required', version=version)


class MainTest(unittest.TestCase):
    FILES = {
        'icon.svg': BRAND_ICON[1],
        'wordmark.png': BRAND_WORDMARK[1],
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

    def test_writes_the_plugin(self):
        result, opened, _ = self.run_main(['--appid', 'Example', '--brand-color', '#5A189A',
                                           '--warning-color', '#E0A020', '--brand-icon', 'icon.svg',
                                           '--brand-wordmark', 'wordmark.png', '--preserve-icon-colors'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('Example.Branding.json', 'wb')
        data = opened().write.call_args[0][0]
        self.assertEqual(data, build(colors={'color_brand': '#5A189A', 'color_warning': '#E0A020'},
                                     brand_icon=('icon.svg', BRAND_ICON[1]),
                                     brand_wordmark=('wordmark.png', BRAND_WORDMARK[1]),
                                     preserve_icon_colors=True)[1])
        self.assertEqual(json.loads(data)['plugintitle'], 'Branding')

    def test_names_and_version(self):
        result, opened, _ = self.run_main(['--appid', 'OemApp', '--pluginname', 'Look', '--plugintitle', 'Oem look',
                                           '--version', '2.3', '--brand-color', '#5A189A'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('OemApp.Look.json', 'wb')
        plugin = json.loads(opened().write.call_args[0][0])
        self.assertEqual((plugin['name'], plugin['plugintitle'], plugin['version']), ('OemApp.Look', 'Oem look', '2.3'))

    def test_output_extension(self):
        arguments = ['--appid', 'Example', '--brand-color', '#5A189A', '--output']
        result, opened, _ = self.run_main(arguments + ['out'])
        self.assertEqual(result, 0)
        opened.assert_called_once_with('out.json', 'wb')
        result, opened, stderr = self.run_main(arguments + ['out.zip'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('the output file out.zip must end in .json', stderr)

    def test_error_writes_nothing(self):
        result, opened, stderr = self.run_main(['--appid', 'Example', '--brand-color', 'purple'])
        self.assertEqual(result, 1)
        opened.assert_not_called()
        self.assertIn('purple', stderr)


if __name__ == '__main__':
    unittest.main()
