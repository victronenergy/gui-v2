#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Checks and compiles a plugin that has a Branding integration, an Installer integration, or both.
# gui-v2-plugin-compiler.py runs this script when --branding or --installer is given. It can also
# be run directly with the same arguments. Packing the plugin JSON uses the helpers in
# gui-v2-plugin-compiler.py. This file does not import that script until a compile needs it, and
# that script does not import this one. It does not need Qt's tools: these plugins have no
# translations, and it writes the resource data itself (see reimpl_qt_rcc). It runs qmllint only
# if it finds both qmllint and the Victron.Branding module.

import importlib.util
import json
import os
import re
import struct
import sys
import subprocess
import argparse
import zlib

# The Branding property list (name and version), generated from src/branding/branding.h by
# tools/brandingproperties.py. It is installed next to this script. The compiler uses it to
# write requiredBrandingVersion. It does not check property values against it. The Installer
# type's version is a separate entry, so a later Branding property does not raise an
# installer-only plugin to that property's version.
BRANDING_PROPERTIES_FILE = 'branding-properties.json'
BRANDING_IMPORTS = ('Victron.Branding', 'QtQml', 'QtQuick')
BRANDING_INTEGRATION_TYPE = 6
INSTALLER_IMPORTS = ('Victron.Branding', 'QtQml', 'QtQuick')
INSTALLER_INTEGRATION_TYPE = 7
INSTALLER_IMAGE_EXTENSIONS = ('.svg', '.png')
# Image, animation and font files packed from the plugin directory. Paths in Branding.qml are not read.
BRANDING_ASSET_EXTENSIONS = ('.svg', '.png', '.gif', '.ttf', '.otf')
# A text search, not a complete ban. See .github/branding-plugins.md.
BRANDING_FORBIDDEN_WORDS = (
    'XMLHttpRequest',
    'createQmlObject',
    'createObject',
    'createComponent',
    'WorkerScript',
    'WebSocket',
    'LocalStorage',
    'openUrlExternally',
    'setContextProperty',
)
# Text in a Branding or Installer file is shown as written: these plugins have no translations.
BRANDING_TRANSLATION_FUNCTIONS = ('qsTr', 'qsTrId', 'qsTranslate')
# The resource data that Qt's rcc writes, in its format version 3. See reimpl_qt_rcc.
RCC_FORMAT_VERSION = 3
RCC_HEADER_SIZE = 24
RCC_FLAG_COMPRESSED = 0x01
RCC_FLAG_DIRECTORY = 0x02
# rcc compresses a file only if that makes it at least this many percent smaller.
RCC_COMPRESS_THRESHOLD = 70
# QLocale::C and QLocale::AnyTerritory: the locale of a file that has no lang attribute.
RCC_LANGUAGE_C = 1
RCC_ANY_TERRITORY = 0
_IMPORT_LINE_RE = re.compile(
    r'^[ \t]*import[ \t]+(?P<module>"[^"]*"|\'[^\']*\'|[A-Za-z_][\w.]*)'
    r'(?:[ \t]+(?P<version>\d+(?:\.\d+)*))?'
    r'(?:[ \t]+as[ \t]+(?P<qualifier>[A-Za-z_]\w*))?'
    r'[ \t]*;?[ \t]*$'
)
_FORBIDDEN_RE = re.compile(
    r'\b(?:%s)\b|\bQt\s*\.\s*(?:include|quit|exit)\b' % '|'.join(BRANDING_FORBIDDEN_WORDS)
)
_TRANSLATION_RE = re.compile(r'\b(?:%s)\b' % '|'.join(BRANDING_TRANSLATION_FUNCTIONS))
_INSTALLER_ASSIGNMENT_RE = re.compile(
    r'(?m)^[ \t]*(icon|wordmark|logo)[ \t]*:[ \t]*(.*)$')
_INSTALLER_STRING_RE = re.compile(r'''^(?P<quote>['"])(?P<value>[^'"\\]*)(?P=quote)[ \t]*$''')
_URL_SCHEME_RE = re.compile(r'[A-Za-z][A-Za-z0-9+.\-]*:')
_PLUGIN_COMPILER = None


def _exists_with_exact_case(base_dir, path):
    """Returns whether a file exists at path ("/" separators) under base_dir. Unlike
    os.path.isfile, the case of each name must match, as on the device."""
    current = base_dir or '.'
    for part in path.split('/'):
        try:
            entries = os.listdir(current)
        except OSError:
            return False
        if part not in entries:
            return False
        current = os.path.join(current, part)
    return os.path.isfile(current)


def check_branding_path(value, extensions, file_exists, file_name='Branding.qml'):
    """Returns an error message if value is not a relative path to an existing file with
    one of the given extensions, else None. file_exists(path) returns whether a file exists
    at path, which is relative and uses "/" separators."""
    if value == '':
        return 'the path must not be empty.'
    if _URL_SCHEME_RE.match(value):
        return ('"%s" is a URL. Write a path relative to %s, for example "%s".'
                % (value, file_name, 'logo' + extensions[0]))
    if value.startswith('/'):
        return '"%s" is absolute. Write a path relative to %s, without the leading "/".' % (value, file_name)
    if '\\' in value:
        return '"%s" contains "\\". Use "/" to separate directories.' % value
    if '?' in value or '#' in value:
        return '"%s" must be a plain file path, without "?" or "#".' % value
    parts = value.split('/')
    if '..' in parts:
        return '"%s" contains "..". Files must be inside the plugin directory.' % value
    if not value.lower().endswith(extensions):
        return '"%s" must be a %s file.' % (value, ' or '.join(extensions))
    if not file_exists('/'.join(part for part in parts if part not in ('', '.'))):
        return ('"%s" was not found relative to %s. Paths are case-sensitive on '
                'the device.' % (value, file_name))
    return None


def _mask_comments(text):
    """Replaces comments with spaces, keeping newlines, so later searches keep line numbers.

    This is not a QML parser. "//" or "/*" inside a string is treated as a comment too.
    """
    def mask(match):
        return re.sub(r'[^\n]', ' ', match.group(0))
    text = re.sub(r'/\*.*?\*/', mask, text, flags=re.S)
    return re.sub(r'//[^\n]*', mask, text)


def _line_col(text, offset):
    line = text.count('\n', 0, offset) + 1
    return line, offset - text.rfind('\n', 0, offset)


def _format_error(filename, line, col, message):
    return '%s:%d:%d: %s' % (filename, line, col, message)


def _property_names(properties):
    if isinstance(properties, dict):
        return list(properties.keys())
    return list(properties)


def _article(noun):
    """"a" or "an", to write before noun."""
    return 'an' if noun[:1] in tuple('AEIOUaeiou') else 'a'


def check_branding_imports(text, allowed_imports=BRANDING_IMPORTS, file_kind='Branding file',
                           required_import='Victron.Branding', root_name='Branding'):
    """Returns (line, col, message) for import and pragma problems."""
    errors = []
    masked = _mask_comments(text)
    seen = {}
    allowed = ', '.join(allowed_imports)
    article = _article(file_kind)
    for line_no, line in enumerate(masked.splitlines(), 1):
        if re.match(r'^[ \t]*pragma\b', line):
            errors.append((line_no, line.find('pragma') + 1,
                           'pragma is not allowed in %s %s. Remove it.' % (article, file_kind)))
            continue
        if not re.match(r'^[ \t]*import\b', line):
            continue
        match = _IMPORT_LINE_RE.match(line)
        col = line.find('import') + 1
        if not match:
            errors.append((line_no, col, 'invalid import. Write "import %s".' % required_import))
            continue
        module = match.group('module')
        if module.startswith('"') or module.startswith("'"):
            errors.append((line_no, col, 'importing a file or directory (%s) is not allowed. %s %s '
                           'may import only %s.' % (module, article.capitalize(), file_kind, allowed)))
            continue
        if match.group('qualifier'):
            errors.append((line_no, col, 'qualified imports ("as") are not allowed. Remove "as" and '
                           'the qualifier, so that the root object is written as %s.' % root_name))
            continue
        if module not in allowed_imports:
            errors.append((line_no, col, 'importing %s is not allowed. %s %s may import only %s.'
                           % (module, article.capitalize(), file_kind, allowed)))
            continue
        if module in seen:
            errors.append((line_no, col, '%s is imported more than once (first on line %d). Remove the '
                           'repeated import.' % (module, seen[module])))
            continue
        seen[module] = line_no
    if required_import not in seen:
        errors.append((1, 1, 'missing "import %s".' % required_import))
    return errors


def check_branding_forbidden(text, file_kind='Branding file'):
    """Returns (line, col, message) for a few obvious calls, and for the translation functions.
    Comments are ignored."""
    errors = []
    masked = _mask_comments(text)
    for match in _FORBIDDEN_RE.finditer(masked):
        line, col = _line_col(text, match.start())
        found = re.sub(r'\s+', '', match.group(0))
        errors.append((line, col, '"%s" is not allowed in %s %s. '
                       'Do not start other objects, load scripts, or do I/O from this file.'
                       % (found, _article(file_kind), file_kind)))
    for match in _TRANSLATION_RE.finditer(masked):
        line, col = _line_col(text, match.start())
        errors.append((line, col, '"%s" is not allowed: text in this %s is not translated, '
                       'so write it as it should be shown.' % (match.group(0), file_kind)))
    return sorted(errors)


def assigned_branding_properties(text, property_names):
    """Property names assigned as `name:` at the start of a line, after spaces."""
    if not property_names:
        return []
    pattern = re.compile(r'(?m)^[ \t]*(%s)[ \t]*:' % '|'.join(
        re.escape(name) for name in sorted(property_names, key=len, reverse=True)))
    seen = []
    for match in pattern.finditer(_mask_comments(text)):
        name = match.group(1)
        if name not in seen:
            seen.append(name)
    return seen


def collect_branding_assets(directory):
    """Image, animation and font files under directory, relative to directory, with "/" separators."""
    if not directory:
        directory = '.'
    found = []
    for root, dirnames, filenames in os.walk(directory):
        dirnames[:] = [name for name in dirnames if not name.startswith('.')]
        for name in filenames:
            if name.lower().endswith(BRANDING_ASSET_EXTENSIONS):
                rel = os.path.relpath(os.path.join(root, name), directory)
                found.append(rel.replace('\\', '/'))
    return sorted(found)


def branding_packed_paths(branding_path, assets):
    """Resource paths for assets next to branding_path, relative to the working directory."""
    base = os.path.dirname(branding_path)
    return [os.path.normpath(os.path.join(base, asset) if base else asset).replace('\\', '/')
            for asset in assets]


def check_branding_text(filename, text, properties, assigned=None):
    """Checks imports and a few obvious calls in a Branding QML file.

    Does not check property values. If assigned is a list, the property names
    written as `name:` at the start of a line are appended to it.
    Returns the formatted error messages.
    """
    errors = check_branding_imports(text) + check_branding_forbidden(text)
    if assigned is not None:
        assigned.extend(assigned_branding_properties(text, _property_names(properties)))
    return [_format_error(filename, line, col, message)
            for line, col, message in sorted(errors, key=lambda item: (item[0], item[1]))]


def check_branding_file(path, properties, assigned=None):
    """Reads a Branding QML file and checks it.

    Returns (errors, files). files are the image, animation and font files under the same
    directory, relative to that directory, to be packed. Paths in the QML are not read.
    """
    try:
        with open(path, encoding='utf-8') as file:
            text = file.read()
    except UnicodeDecodeError:
        return ['%s:1:1: the file is not valid UTF-8.' % path], []
    directory = os.path.dirname(path) or '.'
    return check_branding_text(path, text, properties, assigned), collect_branding_assets(directory)


def _load_json_next_to_script(file_name, description):
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), file_name)
    try:
        with open(path, encoding='utf-8') as file:
            return json.load(file)
    except (OSError, ValueError) as e:
        print("\n\nERROR: cannot read the %s %s: %s" % (description, path, e))
        sys.exit(1)


def load_branding_property_list():
    """Reads the Branding property list that tools/brandingproperties.py generates."""
    return _load_json_next_to_script(BRANDING_PROPERTIES_FILE, 'Branding property list')


def _parse_version(text):
    return tuple(int(part) for part in text.split('.'))


def installer_since(property_list):
    """The Victron.Branding version that added the Installer type, as "major.minor".

    This is not the module version. A later Branding property must not raise an installer-only
    plugin to that property's version.
    """
    for entry in property_list.get('types', []):
        if entry.get('name') == 'Installer':
            return entry['since']
    print("\n\nERROR: branding-properties.json has no Installer type")
    sys.exit(1)


def required_branding_version(property_list, assigned, has_installer=False):
    """Returns the lowest Victron.Branding version, as "major.minor", that this plugin needs.

    That is the latest version that added one of the assigned properties. An Installer file also
    needs the version that added the Installer type. A plugin that requires the result also loads
    on devices with a newer minor version of the same major version.
    """
    added_in = {prop['name']: _parse_version(prop['since']) for prop in property_list['properties']}
    module_major = _parse_version(property_list['version'])[0]
    versions = [(module_major, 0)] + [added_in[name] for name in assigned]
    if has_installer:
        versions.append(_parse_version(installer_since(property_list)))
    return '%d.%d' % max(versions)


def plugin_compiler():
    """The packing helpers in gui-v2-plugin-compiler.py. Loaded on first use, not at import."""
    global _PLUGIN_COMPILER
    if _PLUGIN_COMPILER is None:
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gui-v2-plugin-compiler.py')
        spec = importlib.util.spec_from_file_location('gui_v2_plugin_compiler', path)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        _PLUGIN_COMPILER = module
    return _PLUGIN_COMPILER


def run_qmllint(qml_path, import_path):
    if not os.path.isfile(os.path.join(import_path, 'Victron', 'Branding', 'qmldir')):
        print("    note: Victron.Branding module not found under " + import_path + ", skipping qmllint")
        return
    qmllint_path = plugin_compiler().find_qt_tool('qmllint')
    if qmllint_path is None:
        print("    note: qmllint not found, skipping it")
        return
    result = subprocess.run([qmllint_path, '-I', import_path, qml_path], capture_output=True, text=True)
    output = (result.stdout + result.stderr).strip()
    if output:
        print("    qmllint output:", output)
    if result.returncode != 0:
        print("\n\nERROR: qmllint reported problems in " + qml_path)
        sys.exit(1)


def check_branding(branding_path, import_path):
    """Checks the Branding file of a custom branding plugin. Returns image and font files to pack, and the
    plugin's requiredBrandingVersion from the properties it sets. An Installer file's version is applied
    by the caller."""
    if not branding_path.endswith('.qml'):
        print("\n\nERROR: Invalid custom branding file specified, must be a .qml file")
        sys.exit(1)
    path_error = check_branding_path(branding_path, ('.qml',),
                                     lambda relative_path: _exists_with_exact_case('.', relative_path))
    if path_error:
        print("\n\nERROR: Invalid custom branding file: " + path_error.replace('Branding.qml', 'the plugin directory'))
        sys.exit(1)
    assigned = []
    property_list = load_branding_property_list()
    names = [prop['name'] for prop in property_list['properties']]
    errors, files = check_branding_file(branding_path, names, assigned)
    if errors:
        print("\n\nERROR: " + branding_path + " failed the custom branding check:")
        for error in errors:
            print(error)
        sys.exit(1)
    run_qmllint(branding_path, import_path)
    return branding_packed_paths(branding_path, files), required_branding_version(property_list, assigned)


def installer_string_assignments(text):
    """Same-line string assignments of icon, wordmark and logo.

    Returns (values, errors). values maps a property name to its string. An assignment that is
    not a same-line string literal is an error, not a value. A later assignment replaces an earlier
    one. Comments are ignored."""
    values = {}
    errors = []
    for match in _INSTALLER_ASSIGNMENT_RE.finditer(_mask_comments(text)):
        name = match.group(1)
        literal = _INSTALLER_STRING_RE.match(match.group(2))
        if not literal:
            line, col = _line_col(text, match.start(1))
            errors.append((line, col, '%s must be a string, for example "square.svg".' % name))
            continue
        values[name] = literal.group('value')
    return values, errors


def installer_image_errors(text, file_exists, filename='Installer.qml'):
    """Returns formatted errors for the image paths in an Installer file.

    icon and logo are required. An empty or absent wordmark is omitted. A set path must
    be a relative svg or png inside the plugin directory. file_exists(path) is relative to the
    QML file, with "/" separators."""
    values, problems = installer_string_assignments(text)
    errors = [_format_error(filename, line, col, message) for line, col, message in problems]
    for name in ('icon', 'logo'):
        if name not in values:
            errors.append(_format_error(filename, 1, 1, 'missing %s.' % name))
    images = {}
    for name, value in values.items():
        if name == 'wordmark' and value == '':
            continue
        path_error = check_branding_path(value, INSTALLER_IMAGE_EXTENSIONS, file_exists, 'Installer.qml')
        if path_error:
            errors.append(_format_error(filename, 1, 1, '%s: %s' % (name, path_error)))
        elif name != 'wordmark' or value != '':
            images[name] = value
    return images, errors


def other_integration_options(settings, devicelist, navigation, quickaccess, card):
    """The integration options other than Branding and Installer that were passed."""
    options = []
    if settings:
        options.append('--settings')
    if devicelist:
        options.append('--devicelist')
    if navigation:
        options.append('--navigation')
    if quickaccess:
        options.append('--quickaccess')
    if card:
        options.append('--card')
    return options


def mixed_integration_error(has_branding, has_installer, other_options):
    """Returns an error if a Branding or Installer plugin also has another integration.

    One Branding integration and one Installer integration may be in the same plugin.
    Either of them rejects every other integration. A plugin with neither is not checked.
    """
    if not (has_branding or has_installer) or not other_options:
        return None
    return ('a plugin with a Branding or Installer integration may contain only '
            'one Branding integration and/or one Installer integration, and no other integrations. '
            'Do not pass %s.' % ', '.join(other_options))


def installer_integration(plugin_name, qml_path):
    """The compiled integration for an Installer file. type 7, and the url of the QML file."""
    return {
        "type": INSTALLER_INTEGRATION_TYPE,
        "url": plugin_compiler().resource_url(plugin_name, qml_path),
    }


def check_installer(installer_path, import_path):
    """Checks an Installer file. Returns paths to pack, relative to the working directory.

    Runs qmllint when the Victron.Branding module is available. Does not write files."""
    if not installer_path.endswith('.qml'):
        print("\n\nERROR: Invalid installer file specified, must be a .qml file")
        sys.exit(1)
    normalized = os.path.normpath(installer_path).replace('\\', '/')
    path_error = check_branding_path(normalized, ('.qml',),
                                     lambda relative_path: _exists_with_exact_case('.', relative_path),
                                     'Installer.qml')
    if path_error:
        print("\n\nERROR: Invalid installer file: " + path_error.replace('Installer.qml', 'the plugin directory'))
        sys.exit(1)
    try:
        with open(installer_path, encoding='utf-8') as file:
            text = file.read()
    except UnicodeDecodeError:
        print("\n\nERROR: %s:1:1: the file is not valid UTF-8." % installer_path)
        sys.exit(1)
    import_errors = check_branding_imports(
        text, INSTALLER_IMPORTS, 'Installer file', 'Victron.Branding', 'Installer')
    forbidden_errors = check_branding_forbidden(text, 'Installer file')
    directory = os.path.dirname(installer_path) or '.'

    def file_exists(relative_path):
        return _exists_with_exact_case(directory, relative_path)

    images, image_errors = installer_image_errors(text, file_exists, installer_path)
    errors = ([_format_error(installer_path, line, col, message)
               for line, col, message in sorted(import_errors + forbidden_errors,
                                                 key=lambda item: (item[0], item[1]))]
              + image_errors)
    if errors:
        print("\n\nERROR: " + installer_path + " failed the installer check:")
        for error in errors:
            print(error)
        sys.exit(1)
    run_qmllint(installer_path, import_path)
    packed = [normalized]
    for relative_path in images.values():
        packed.append(os.path.normpath(os.path.join(directory, relative_path)).replace('\\', '/'))
    return packed


def _qt_hash(name):
    """Qt's qt_hash() of name, over its UTF-16 code units. QResource finds an entry with a binary
    search on this hash, so the entries of each directory are sorted by it."""
    h = 0
    data = name.encode('utf-16-be')
    for i in range(0, len(data), 2):
        h = ((h << 4) + int.from_bytes(data[i:i + 2], 'big')) & 0xffffffff
        h ^= (h & 0xf0000000) >> 23
    return h & 0x0fffffff


class _RccEntry:
    """A directory, or a file with its contents, in the resource tree."""
    def __init__(self, name, path=None, content=b'', modified_ms=0):
        self.name = name
        self.path = path
        self.content = content
        self.modified_ms = modified_ms
        self.children = {}
        self.sorted_children = []
        self.first_child = 0
        self.flags = RCC_FLAG_DIRECTORY if path is None else 0
        self.data_offset = 0


def reimpl_qt_rcc(prefix, file_paths, base_dir='.'):
    """Returns the resource data that `rcc -binary -compress-algo zlib` writes for a .qrc file that
    lists file_paths in one <qresource prefix="/prefix">, so that Qt's rcc is not needed.

    file_paths are normalized paths relative to base_dir, with "/" separators. Each keeps its
    directories in the resource. Only what this compiler uses is supported: no aliases, no
    languages, and no other compression. As in rcc, SOURCE_DATE_EPOCH, if set, replaces the
    modification time of every entry."""
    files = []
    for path in file_paths:
        full_path = os.path.join(base_dir, path)
        with open(full_path, 'rb') as file:
            content = file.read()
        files.append((path, content, os.stat(full_path).st_mtime_ns // 1000000))
    return reimpl_qt_rcc_from_memory(prefix, files)


def reimpl_qt_rcc_from_memory(prefix, files):
    """Returns the same resource data as reimpl_qt_rcc, for files that are not read from disk.

    files is a list of (path, contents, modification time in milliseconds since the epoch). path
    is as in reimpl_qt_rcc."""
    root = _RccEntry('')
    for path, content, modified_ms in files:
        parts = [part for part in (prefix + '/' + path).split('/') if part not in ('', '.')]
        directory = root
        for part in parts[:-1]:
            directory = directory.children.setdefault(part, _RccEntry(part))
        directory.children[parts[-1]] = _RccEntry(parts[-1], path, content, modified_ms)

    source_date = os.environ.get('SOURCE_DATE_EPOCH', '')
    source_date_ms = 1000 * int(source_date) if source_date.isascii() and source_date.isdigit() else 0

    # The tree is a list of entries. A directory's entries are next to each other, and the
    # directories are visited from a stack, in the same order as rcc.
    entries = [root]
    pending = [root]
    while pending:
        directory = pending.pop()
        directory.first_child = len(entries)
        directory.sorted_children = sorted(directory.children.values(), key=lambda entry: _qt_hash(entry.name))
        entries.extend(directory.sorted_children)
        pending.extend(entry for entry in directory.sorted_children if entry.path is None)

    # Each name is written once: its length in UTF-16 code units, its hash, then the name.
    names = bytearray()
    name_offsets = {}
    for entry in entries[1:]:
        if entry.name not in name_offsets:
            name_offsets[entry.name] = len(names)
            encoded = entry.name.encode('utf-16-be')
            names += struct.pack('>HI', len(encoded) // 2, _qt_hash(entry.name)) + encoded

    data = bytearray()
    overall_flags = 0
    for entry in entries:
        if entry.path is None:
            continue
        content = entry.content
        if content:
            # The format of qCompress(): the uncompressed size, then a zlib stream.
            compressed = struct.pack('>I', len(content)) + zlib.compress(content)
            if int(100.0 * (len(content) - len(compressed)) / len(content)) >= RCC_COMPRESS_THRESHOLD:
                content = compressed
                entry.flags |= RCC_FLAG_COMPRESSED
                overall_flags |= RCC_FLAG_COMPRESSED
        entry.data_offset = len(data)
        data += struct.pack('>I', len(content)) + content

    tree = bytearray()
    for entry in entries:
        name_offset = 0 if entry is root else name_offsets[entry.name]
        if entry.path is None:
            tree += struct.pack('>IHII', name_offset, entry.flags, len(entry.sorted_children), entry.first_child)
            modified_ms = source_date_ms
        else:
            tree += struct.pack('>IHHHI', name_offset, entry.flags, RCC_ANY_TERRITORY, RCC_LANGUAGE_C,
                                entry.data_offset)
            modified_ms = source_date_ms or entry.modified_ms
        tree += struct.pack('>Q', modified_ms)

    names_offset = RCC_HEADER_SIZE + len(data)
    tree_offset = names_offset + len(names)
    header = b'qres' + struct.pack('>IIIII', RCC_FORMAT_VERSION, tree_offset, RCC_HEADER_SIZE, names_offset,
                                   overall_flags)
    return bytes(header + data + names + tree)


def compile_branding_plugin(args):
    """Checks the Branding and Installer files, then packs the plugin JSON."""
    compiler = plugin_compiler()
    name_error = compiler.plugin_name_error(args.name)
    if name_error:
        print("\n\nERROR:", name_error)
        sys.exit(1)
    if args.name != os.path.basename(os.getcwd()):
        print("\n\nERROR: plugin name does not match working directory name!")
        sys.exit(1)

    mix_error = mixed_integration_error(
        len(args.branding) > 0, len(args.installer) > 0,
        other_integration_options(args.settings, args.devicelist, args.navigation,
                                  args.quickaccess, args.card))
    if mix_error:
        print("\n\nERROR:", mix_error)
        sys.exit(1)

    branding_files = []
    branding_version = ''
    if len(args.branding) > 0:
        print("--- checking custom branding")
        branding_files, branding_version = check_branding(args.branding, args.qml_import_path)
        branding_files.append(os.path.normpath(args.branding).replace('\\', '/'))

    installer_files = []
    if len(args.installer) > 0:
        print("--- checking installer")
        installer_files = check_installer(args.installer, args.qml_import_path)

    property_list = load_branding_property_list()
    required_version = required_branding_version(
        property_list, [], has_installer=len(args.installer) > 0)
    if branding_version:
        required_version = '%d.%d' % max(_parse_version(required_version), _parse_version(branding_version))

    image_files = compiler.collect_filenames('.', '.svg')
    image_files += compiler.collect_filenames('.', '.png')
    font_files = compiler.collect_filenames('.', '.ttf')
    font_files += compiler.collect_filenames('.', '.otf')
    qml_files = compiler.collect_filenames('.', '.qml')
    # collect_filenames only lists the current directory. A file in a subdirectory still has to be
    # checked for the Victron.GuiPlugins version.
    for extra in branding_files + installer_files:
        if extra.endswith('.qml') and extra not in qml_files:
            qml_files.append(extra)

    print("--- checking the Victron.GuiPlugins version")
    required_guiplugins_version = compiler.check_guiplugins_version(qml_files)

    # A file can be in more than one of these lists: a top-level image, for example, is also in
    # the files that the Branding check returns. Pack each file once.
    packed_files = list(dict.fromkeys(qml_files + image_files + font_files + branding_files + installer_files))

    # The .qrc is not used here. With it, Qt's rcc can write <name>.rcc instead: then pass --rcc,
    # and this script packs that file.
    print("--- writing .qrc")
    compiler.write_qrc(packed_files, [], [], args.name)

    print("--- writing .rcc")
    if len(args.rcc) == 0:
        with open(args.name + '.rcc', 'wb') as file:
            file.write(reimpl_qt_rcc(args.name, packed_files))

    print("--- base64 encoding rcc data")
    resource = compiler.b64_encode_rcc(args.name)
    if not resource:
        print("\n\nERROR: no rcc data to pack, so the plugin json was not written")
        sys.exit(1)

    print("--- building integrations dictionary")
    integrations = []
    if len(args.branding) > 0:
        integrations.append({
            "type": BRANDING_INTEGRATION_TYPE,
            "url": compiler.resource_url(args.name, branding_files[-1]),
        })
    if len(args.installer) > 0:
        integrations.append(installer_integration(
            args.name, os.path.normpath(args.installer).replace('\\', '/')))

    print("--- writing compiled json")
    compiler.write_compiled_json(
        args.name, args.version, args.min_required_version, args.max_required_version, [],
        integrations, resource, required_guiplugins_version, required_version)

    if args.install:
        compiler.install_on_gx(args.name, args.install, args.ssh_key)

    print("--- done!")


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog='gui-v2-branding-plugin-compiler',
        description='Compiles a Branding and/or Installer plugin for gui-v2')
    parser.add_argument('--rcc', nargs='?', default='')
    parser.add_argument('-n', '--name', default=os.path.basename(os.getcwd()),
                        help='Plugin name: a letter, then letters, digits and underscores, at most 64 characters')
    parser.add_argument('-v', '--version', default='1.0', help='The version of your plugin')
    parser.add_argument('-z', '--min-required-version', default='', help='The minimum gui-v2 version required for the plugin')
    parser.add_argument('-x', '--max-required-version', default='', help='The maximum gui-v2 version compatible with this plugin')
    parser.add_argument('-s', '--settings', default='', help=argparse.SUPPRESS)
    parser.add_argument('-d', '--devicelist', required=False, nargs='+', action='append', help=argparse.SUPPRESS)
    parser.add_argument('-g', '--navigation', required=False, nargs='+', action='append', help=argparse.SUPPRESS)
    parser.add_argument('-q', '--quickaccess', required=False, nargs='+', action='append', help=argparse.SUPPRESS)
    parser.add_argument('-c', '--card', required=False, nargs='+', action='append', help=argparse.SUPPRESS)
    parser.add_argument('-b', '--branding', default='',
                        help='The Branding .qml file of a custom branding plugin. '
                             'A plugin with this option may also have --installer, and no other integrations')
    parser.add_argument('--installer', default='',
                        help='The Installer .qml file. '
                             'A plugin with this option may also have --branding, and no other integrations')
    parser.add_argument('--qml-import-path', default=os.path.dirname(os.path.abspath(__file__)),
                        help='The directory containing Victron/Branding/qmldir, used by qmllint '
                             '(default: the directory of this script)')
    # gui-v2-plugin-compiler.py passes all of its options on. There are no .ts files to filter here.
    parser.add_argument('-f', '--filter-empty-sources', action='store_true', help=argparse.SUPPRESS)
    parser.add_argument('--install', metavar='HOST', default='',
                        help='For testing only: install the compiled JSON on a GX device as root. '
                             'HOST is the device address, or root@HOST')
    parser.add_argument('--ssh-key', metavar='FILE', default='',
                        help='Private key for --install. Required with --install')
    args = parser.parse_args(argv)
    if bool(args.install) != bool(args.ssh_key):
        print("\n\nERROR: --install and --ssh-key must be given together")
        sys.exit(1)
    if not args.branding and not args.installer:
        print("\n\nERROR: pass --branding, --installer, or both")
        sys.exit(1)
    compile_branding_plugin(args)
    sys.exit(0)


if __name__ == '__main__':
    main()
