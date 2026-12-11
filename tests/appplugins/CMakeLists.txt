add_single_file_unit_test(appplugins)

# The test loads the plugins that tests/plugins compiles.
add_dependencies(tst_appplugins test_plugins)
target_compile_definitions(tst_appplugins PRIVATE
	VENUS_TEST_PLUGINS_DIR="${TEST_PLUGINS_DIR}"
)

# The test plugin's cards use buttons, whose press effect imports Victron.UiTest. The QML import
# scanner does not follow that import, so link the static plugin here, or the cards cannot be
# compiled and the plugin is not loaded.
target_link_libraries(tst_appplugins PRIVATE
	VictronUiTest
	VictronUiTestplugin
	VictronUiTestplugin_init
	VictronUiTest_resources_1
	VictronUiTest_resources_2
	VictronUiTest_resources_3
)
