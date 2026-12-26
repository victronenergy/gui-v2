# Fail the WebAssembly configure step when the QML import scan links a Qt
# module the static build must not contain. Include this in the top-level
# CMakeLists.txt right after qt_import_qml_plugins(${PROJECT_NAME}).
#
# qt_import_qml_plugins() runs qmlimportscanner over the whole source tree: its
# -rootPath is the target's SOURCE_DIR, which is the repository root, and the
# -exclude option does nothing (QTBUG-149507). So an unqualified
# "import QtQuick.Controls" in any .qml file, including a test, a tool or a
# submodule's examples that are not part of the build, statically links every
# Controls style plugin (Fusion, Imagine, Material, Universal, FluentWinUI3,
# iOS, macOS, Windows) into the binary. Qt.labs.platform links QtWidgets, and
# QtQuick.Dialogs depends on QtQuick.Dialogs.quickimpl, which pulls in all the
# styles again. Together that is about 7 MiB of uncompressed wasm that nothing
# uses. The app only needs the Basic style. This has regressed once already, so
# check it here instead of remembering to run the scanner by hand.
#
# The scan result is the file qt_import_qml_plugins() includes itself:
# <binary dir>/.qt/qml_imports/<target>_conf.cmake.

if(NOT EMSCRIPTEN)
    return()
endif()

set(_victron_qml_imports_file
    "${CMAKE_CURRENT_BINARY_DIR}/.qt/qml_imports/${PROJECT_NAME}_conf.cmake")
if(NOT EXISTS "${_victron_qml_imports_file}")
    message(FATAL_ERROR "QML import scan result not found: ${_victron_qml_imports_file}\n"
        "Include cmake/CheckQmlImports.cmake after qt_import_qml_plugins(${PROJECT_NAME}).")
endif()
include("${_victron_qml_imports_file}")

# The only Controls modules the wasm build may link.
set(_victron_allowed_controls_imports
    QtQuick.Controls.Basic
    QtQuick.Controls.Basic.impl
    QtQuick.Controls.impl
)

set(_victron_forbidden_imports "")
if(qml_import_scanner_imports_count GREATER 0)
    math(EXPR _victron_last_index "${qml_import_scanner_imports_count} - 1")
    foreach(_victron_index RANGE 0 ${_victron_last_index})
        # Each entry is a flat key;value list, such as
        # "CLASSNAME;QtQuick2Plugin;LINKTARGET;Qt6::qtquick2plugin;NAME;QtQuick;...".
        set(_victron_entry "${qml_import_scanner_import_${_victron_index}}")
        if(NOT _victron_entry MATCHES "(^|;)NAME;([^;]+)(;|$)")
            continue()
        endif()
        set(_victron_name "${CMAKE_MATCH_2}")
        if(_victron_name MATCHES "^QtQuick\\.Controls(\\.|$)")
            if(NOT _victron_name IN_LIST _victron_allowed_controls_imports)
                list(APPEND _victron_forbidden_imports "${_victron_name}")
            endif()
        elseif(_victron_name STREQUAL "Qt.labs.platform"
                OR _victron_name MATCHES "^QtQuick\\.Dialogs(\\.|$)")
            list(APPEND _victron_forbidden_imports "${_victron_name}")
        endif()
    endforeach()
endif()

if(_victron_forbidden_imports)
    list(REMOVE_DUPLICATES _victron_forbidden_imports)
    list(SORT _victron_forbidden_imports)
    list(JOIN _victron_forbidden_imports "\n  " _victron_forbidden_list)
    message(FATAL_ERROR
        "The QML import scan links Qt modules the wasm build must not contain:\n"
        "  ${_victron_forbidden_list}\n"
        "qmlimportscanner scans every .qml file under the repository root, including "
        "tests, tools and submodules. Some file imports QtQuick.Controls without a "
        "style, Qt.labs.platform or QtQuick.Dialogs. Qualify the Controls import as "
        "QtQuick.Controls.Basic and avoid the other two. To find the file, run:\n"
        "  git grep --recurse-submodules -n -E "
        "'^\\s*import (QtQuick\\.Controls|Qt\\.labs\\.platform|QtQuick\\.Dialogs)( |$)' -- '*.qml'\n"
        "See cmake/CheckQmlImports.cmake.")
endif()

message(STATUS "QML import scan links only the Basic Controls style")
