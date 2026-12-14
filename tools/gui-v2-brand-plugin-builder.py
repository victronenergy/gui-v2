#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Builds a custom branding plugin from a brand color and other common values, so that you do not
# have to write a Branding.qml. The script makes the Branding.qml and packs it, with the given
# images, in memory, and writes only the compiled plugin, <AppId>.<PluginName>.json. For other
# values, such as fonts, write a Branding.qml and compile it with gui-v2-plugin-compiler.py
# --branding. It needs only Python 3, and these files next to it:
# gui-v2-branding-plugin-compiler.py, gui-v2-plugin-compiler.py and branding-properties.json.
# See .github/branding-plugins.md.

import argparse
import base64
import calendar
import importlib.util
import json
import math
import os
import re
import sys

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
LOGO_EXTENSIONS = ('.svg', '.png')
ANIMATION_EXTENSIONS = ('.gif',)
DEFAULT_PLUGIN_NAME = 'Branding'
DEFAULT_PLUGIN_TITLE = 'Branding'
_COLOR_RE = re.compile(r'#[0-9A-Fa-f]{6}')
# rcc stores each file's modification time. The files are made here, so they get this fixed time,
# and the same input gives the same file.
DATE = (2026, 1, 1, 0, 0, 0)

# The colors, in the order they are written: each with its Branding property and option.
COLORS = (
    ('color_brand', '--brand-color'),
    ('color_success', '--success-color'),
    ('color_warning', '--warning-color'),
    ('color_critical', '--critical-color'),
    ('color_info', '--info-color'),
    ('color_background_primary', '--background-primary-color'),
    ('color_background_secondary', '--background-secondary-color'),
    ('color_background_page', '--background-page-color'),
    ('color_font_primary', '--font-primary-color'),
    ('color_font_secondary', '--font-secondary-color'),
)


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


branding_compiler = _load_tool('gui-v2-branding-plugin-compiler.py', 'gui_v2_branding_plugin_compiler')


class BuildError(Exception):
    """A problem that stops the build."""


def _option_name(property_name):
    return dict(COLORS)[property_name]


def _file_error(option, file, extensions):
    """Returns an error if file, a (file name, contents) pair, does not have one of extensions, or
    None."""
    if os.path.splitext(file[0])[1].lower() in extensions:
        return None
    return '%s %s must be a %s file' % (option, file[0], ' or '.join(extensions))


def build_plugin(app_id, colors, plugin_name=DEFAULT_PLUGIN_NAME, plugin_title=DEFAULT_PLUGIN_TITLE,
                 version='1.0', light_mode_background_factor=None, brand_icon=None, brand_wordmark=None,
                 preserve_icon_colors=False, preserve_wordmark_colors=False, gauge_animation=None,
                 gauge_animation_light=None):
    """Returns the (file name, contents) pair of the compiled custom branding plugin
    <app_id>.<plugin_name>.

    colors gives the colors, #RRGGBB, by Branding property, such as 'color_brand', which is
    required. color_info is the brand color unless it is given. The images are (file name,
    contents) pairs: brand_icon and brand_wordmark are .svg or .png files, and are both given or
    both left out, and the gauge animations are .gif files. Raises BuildError if the plugin cannot
    be built.
    """
    compiler = branding_compiler.plugin_compiler()
    name, error = compiler.resolved_plugin_name(app_id, plugin_name)
    errors = [error, compiler.plugin_title_error(plugin_title)]
    # gui-v2 does not load a plugin with an empty version, and a version of only spaces is a mistake.
    if not version.strip():
        errors.append('--version is required: the plugin\'s version, for example 1.0')

    colors = {property_name: value for property_name, value in colors.items() if value}
    if 'color_brand' not in colors:
        errors.append('--brand-color is required')
    for property_name, value in colors.items():
        if not _COLOR_RE.fullmatch(value):
            errors.append('%s %r must be #RRGGBB, for example #5A189A' % (_option_name(property_name), value))
    if 'color_brand' in colors:
        colors.setdefault('color_info', colors['color_brand'])

    if light_mode_background_factor is not None:
        if not (math.isfinite(light_mode_background_factor) and 0 < light_mode_background_factor <= 2):
            errors.append('--light-mode-background-factor must be more than 0, and at most 2')
        if 'color_background_primary' not in colors:
            errors.append('--light-mode-background-factor needs --background-primary-color: the factor is read '
                          'only from the plugin whose primary background is used')

    if bool(brand_icon) != bool(brand_wordmark):
        errors.append('give both --brand-icon and --brand-wordmark, or neither: with only one, the start-up screen '
                      'still shows Victron\'s other image next to it')
    for option, given, image, image_option in (
            ('--preserve-icon-colors', preserve_icon_colors, brand_icon, '--brand-icon'),
            ('--preserve-wordmark-colors', preserve_wordmark_colors, brand_wordmark, '--brand-wordmark')):
        if given and not image:
            errors.append('%s needs %s' % (option, image_option))
    images = (
        ('splash_logo_icon', '--brand-icon', brand_icon, 'brand_icon', LOGO_EXTENSIONS),
        ('splash_logo_text', '--brand-wordmark', brand_wordmark, 'brand_wordmark', LOGO_EXTENSIONS),
        ('splash_gauge_animation', '--gauge-animation', gauge_animation, 'gauge_animation', ANIMATION_EXTENSIONS),
        ('splash_gauge_animation_light', '--gauge-animation-light', gauge_animation_light, 'gauge_animation_light',
         ANIMATION_EXTENSIONS),
    )
    for _, option, image, _, extensions in images:
        if image:
            errors.append(_file_error(option, image, extensions))

    errors = [error for error in errors if error]
    if errors:
        raise BuildError('; '.join(errors))

    modified_ms = calendar.timegm(DATE) * 1000
    files = []
    assignments = [(property_name, colors[property_name]) for property_name, _ in COLORS
                   if property_name in colors]
    if light_mode_background_factor is not None:
        assignments.append(('light_mode_background_factor', light_mode_background_factor))
    for property_name, _, image, resource_stem, _ in images:
        if image:
            # The file is packed under this name, so its own name does not matter.
            resource_name = resource_stem + os.path.splitext(image[0])[1].lower()
            files.append((resource_name, image[1], modified_ms))
            assignments.append((property_name, resource_name))
    if preserve_icon_colors:
        assignments.append(('splash_logo_icon_preserve_colors', True))
    if preserve_wordmark_colors:
        assignments.append(('splash_logo_text_preserve_colors', True))

    # A JSON string is also a QML string: it escapes quotes, backslashes and control characters.
    lines = ['import Victron.Branding', '', 'Branding {']
    lines += ['\t%s: %s' % (property_name, json.dumps(value)) for property_name, value in assignments]
    files.append(('Branding.qml', ('\n'.join(lines) + '\n}\n').encode('utf-8'), modified_ms))

    required_version = branding_compiler.required_branding_version(
        branding_compiler.load_branding_property_list(), [property_name for property_name, _ in assignments])
    resource = base64.b64encode(branding_compiler.reimpl_qt_rcc_from_memory(name, files)).decode('ascii')
    integrations = [{
        'type': branding_compiler.BRANDING_INTEGRATION_TYPE,
        'url': compiler.resource_url(name, 'Branding.qml'),
    }]
    text = compiler.compiled_json_text(name, version, '', '', [], integrations, resource, '', required_version,
                                       plugin_title)
    return name + '.json', text.encode('utf-8')


def read_file(path, what):
    try:
        with open(path, 'rb') as file:
            return file.read()
    except OSError as e:
        raise BuildError('cannot read the %s %s: %s' % (what, path, e.strerror or e))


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


def output_path(path):
    """Returns path, with .json added if path has no extension. Raises BuildError if path has
    another extension."""
    given = os.path.splitext(path)[1]
    if not given:
        return path + '.json'
    if given != '.json':
        raise BuildError('the output file %s must end in .json' % path)
    return path


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog='gui-v2-brand-plugin-builder',
        description='Builds a custom branding plugin for gui-v2 from a brand color and other common values, '
                    'and writes the compiled plugin. Colors are #RRGGBB. For other values, such as fonts, '
                    'write a Branding.qml and compile it with gui-v2-plugin-compiler.py --branding.')
    parser.add_argument('--appid', required=True,
                        help='The app ID: a letter, then letters and digits, at most 32 characters')
    parser.add_argument('-n', '--pluginname', default=DEFAULT_PLUGIN_NAME,
                        help='The plugin\'s own name: a letter, then letters and digits, at most 32 characters. '
                             'The plugin name is the app ID, a dot, and this name (default: %s)'
                             % DEFAULT_PLUGIN_NAME)
    parser.add_argument('--plugintitle', default=DEFAULT_PLUGIN_TITLE,
                        help='The plugin\'s name as users see it. One line, at most 64 characters (default: %s)'
                             % DEFAULT_PLUGIN_TITLE)
    parser.add_argument('-v', '--version', default='1.0', help='The version of the plugin (default: 1.0)')
    parser.add_argument('-o', '--output', metavar='FILE', default='',
                        help='The file to write, ending in .json, which is added if the name has no extension '
                             '(default: <app ID>.<plugin name>.json)')

    colors = parser.add_argument_group('colors')
    colors.add_argument('--brand-color', required=True, help='The brand color, for color_brand')
    colors.add_argument('--info-color', help='The info color, for color_info (default: the brand color)')
    colors.add_argument('--success-color', help='The success color, for color_success')
    colors.add_argument('--warning-color', help='The warning color, for color_warning')
    colors.add_argument('--critical-color', help='The color of errors and alarms, for color_critical')
    colors.add_argument('--background-primary-color',
                        help='The main background in the Dark scheme, for color_background_primary')
    colors.add_argument('--background-secondary-color',
                        help='The background of cards and list items in the Dark scheme, for '
                             'color_background_secondary')
    colors.add_argument('--background-page-color',
                        help='The page background in the Dark scheme, for color_background_page')
    colors.add_argument('--light-mode-background-factor', type=float, metavar='FACTOR',
                        help='How the Light scheme\'s backgrounds are computed from the Dark scheme\'s: more than 0, '
                             'and at most 2. Give --background-primary-color too')
    colors.add_argument('--font-primary-color', help='The main text color in the Dark scheme, for color_font_primary')
    colors.add_argument('--font-secondary-color',
                        help='The secondary text color in the Dark scheme, for color_font_secondary')

    start_up = parser.add_argument_group('start-up screen')
    start_up.add_argument('--brand-icon', metavar='FILE',
                          help='The start-up screen icon, an .svg or .png file, on a 285 by 54 canvas, at the left. '
                               'Give --brand-wordmark too')
    start_up.add_argument('--brand-wordmark', metavar='FILE',
                          help='The start-up screen wordmark, an .svg or .png file, on a 285 by 54 canvas, to the '
                               'right of the icon. Give --brand-icon too')
    start_up.add_argument('--preserve-icon-colors', action='store_true',
                          help='Draw the icon in its own colors, rather than in the main text color')
    start_up.add_argument('--preserve-wordmark-colors', action='store_true',
                          help='Draw the wordmark in its own colors, rather than in the main text color')
    start_up.add_argument('--gauge-animation', metavar='FILE',
                          help='The start-up screen gauge animation, a .gif file')
    start_up.add_argument('--gauge-animation-light', metavar='FILE',
                          help='The start-up screen gauge animation in the Light scheme, a .gif file')
    args = parser.parse_args(argv)

    try:
        def read(path, what):
            return (os.path.basename(path), read_file(path, what)) if path else None

        file_name, data = build_plugin(
            args.appid,
            {property_name: getattr(args, option[2:].replace('-', '_')) for property_name, option in COLORS},
            plugin_name=args.pluginname, plugin_title=args.plugintitle, version=args.version,
            light_mode_background_factor=args.light_mode_background_factor,
            brand_icon=read(args.brand_icon, 'brand icon'), brand_wordmark=read(args.brand_wordmark, 'brand wordmark'),
            preserve_icon_colors=args.preserve_icon_colors, preserve_wordmark_colors=args.preserve_wordmark_colors,
            gauge_animation=read(args.gauge_animation, 'gauge animation'),
            gauge_animation_light=read(args.gauge_animation_light, 'light gauge animation'))
        output = output_path(args.output) if args.output else file_name
    except BuildError as e:
        print('ERROR: %s' % e, file=sys.stderr)
        return 1
    return write_file(output, data)


if __name__ == '__main__':
    sys.exit(main())
