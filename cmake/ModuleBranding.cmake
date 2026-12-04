# Victron.Branding: the Branding type that custom branding plugins instantiate.
# This module depends only on Qt. Do not import, include or link any other
# Victron module here: Victron.VenusOS depends on this module, not the reverse.

# The module version, which a plugin's requiredBrandingVersion is checked against.
# tools/brandingproperties.py reads these two lines. When adding a Branding
# property, or a type such as Installer, increase the minor version. Tag a new
# property with REVISION(major, minor). The Installer type's version is recorded
# separately in tools/brandingproperties.py, so a later property does not raise
# an installer-only plugin to that property's version. After a vX.Y.Z release
# includes this module, that script rejects a new property that is not a newer
# version than the latest such release. See .github/branding-plugins.md.
set(VICTRON_BRANDING_VERSION_MAJOR 1)
set(VICTRON_BRANDING_VERSION_MINOR 1)

# Keep the file name flat in the module, so that the qmldir lists Installer.qml
# rather than src/branding/Installer.qml.
foreach(qml_file ${VictronBranding_QML_MODULE_SOURCES})
    get_filename_component(qml_file_name ${qml_file} NAME)
    set_source_files_properties(${qml_file} PROPERTIES QT_RESOURCE_ALIAS ${qml_file_name})
endforeach()

qt_add_library(VictronBranding STATIC)
qt_add_qml_module(VictronBranding
    ${QML_MODULE_OPTARGS}
    URI Victron.Branding
    VERSION ${VICTRON_BRANDING_VERSION_MAJOR}.${VICTRON_BRANDING_VERSION_MINOR}
    OUTPUT_DIRECTORY Victron/Branding
    QML_FILES ${VictronBranding_QML_MODULE_SOURCES}
    SOURCES ${VictronBranding_CPP_SOURCES}
    # QtQuick provides the QML "color" type used by the Branding properties.
    # Importing it (not just declaring it as a dependency) loads it whenever a
    # Branding file is loaded: the app loads custom branding plugins before anything
    # else has imported QtQuick, and without it the color strings in a Branding
    # file are silently ignored. It also lets qmllint check color assignments.
    IMPORTS QtQuick
)

target_include_directories(VictronBranding PUBLIC ${PROJECT_SOURCE_DIR}/src/branding)
target_compile_definitions(VictronBranding PUBLIC
    VICTRON_BRANDING_VERSION_MAJOR=${VICTRON_BRANDING_VERSION_MAJOR}
    VICTRON_BRANDING_VERSION_MINOR=${VICTRON_BRANDING_VERSION_MINOR})

target_link_libraries(VictronBranding PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
)

# The app loads Victron QML files from the install directory when that exists,
# so Installer.qml is installed next to the qmldir. The qmldir and qmltypes are
# also installed next to the plugin compiler, so that it can run qmllint against
# this module.
qt_query_qml_module(VictronBranding
    QML_FILES module_qml_files
    QMLDIR module_qmldir
    TYPEINFO module_typeinfo
)
install(
    FILES ${module_qmldir} ${module_typeinfo} ${module_qml_files}
    DESTINATION ${VENUS_QML_INSTALL_DIR}/Victron/Branding
)
