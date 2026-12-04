add_single_file_unit_test(quickaccesspane)

# Installer files the status-bar tests load. The icon sources are real files in this resource.
qt_add_resources(tst_quickaccesspane "tst_quickaccesspane_installer"
    PREFIX "/quickaccess-test"
    BASE data
    FILES
        data/full/Installer.qml
        data/full/square.svg
        data/full/wordmark.svg
        data/full/logo.svg
        data/minimal/Installer.qml
        data/minimal/square.svg
        data/minimal/logo.svg
)

# The test loads the plugins that tests/plugins compiles.
add_dependencies(tst_quickaccesspane test_plugins)
target_compile_definitions(tst_quickaccesspane PRIVATE
	VENUS_TEST_PLUGINS_DIR="${TEST_PLUGINS_DIR}"
)

# The status bar buttons use the button press effect, which imports Victron.UiTest. The QML import
# scanner does not follow that import, so link the static plugin here or the test cannot create them.
target_link_libraries(tst_quickaccesspane PRIVATE
	VictronUiTest
	VictronUiTestplugin
	VictronUiTestplugin_init
	VictronUiTest_resources_1
	VictronUiTest_resources_2
	VictronUiTest_resources_3
)
