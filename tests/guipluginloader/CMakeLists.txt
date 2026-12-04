add_single_file_unit_test(guipluginloader)

# Installer and Branding files that the loader tests use. They are compiled into the test, so the
# tests load them from qrc, as the loader loads a plugin file from its resource.
qt_add_resources(tst_guipluginloader "tst_guipluginloader_installer"
    PREFIX "/installer-test"
    BASE data
    FILES
        data/valid/Installer.qml
        data/minimal/Installer.qml
        data/empty_title/Installer.qml
        data/missing_logo/Installer.qml
        data/not_installer/Installer.qml
        data/syntax_error/Installer.qml
        data/second/Installer.qml
        data/branding/Branding.qml
)

# The Victron.GuiPlugins module version (see cmake/ModuleGuiPlugins.cmake), so that the tests check
# that the plugin loader compares plugins against it.
target_compile_definitions(tst_guipluginloader PRIVATE
    VICTRON_GUIPLUGINS_VERSION_MAJOR=${VICTRON_GUIPLUGINS_VERSION_MAJOR}
    VICTRON_GUIPLUGINS_VERSION_MINOR=${VICTRON_GUIPLUGINS_VERSION_MINOR}
)
