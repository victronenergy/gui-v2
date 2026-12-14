add_single_file_unit_test(emergencychargecard)

# The card and dialog buttons use a press effect that imports Victron.UiTest. The QML import
# scanner does not follow that import, so link the static plugin here or the test cannot create them.
target_link_libraries(tst_emergencychargecard PRIVATE
	VictronUiTest
	VictronUiTestplugin
	VictronUiTestplugin_init
	VictronUiTest_resources_1
	VictronUiTest_resources_2
	VictronUiTest_resources_3
)
