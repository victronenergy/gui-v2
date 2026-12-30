add_single_file_unit_test(remotesupport)

# RadioButtonListPage uses ListItemButton, whose press effect imports Victron.UiTest. The QML import
# scanner does not follow that import, so link the static plugin, or the test cannot create
# ListRemoteSupportRadioButtonGroup.
target_link_libraries(tst_remotesupport PRIVATE
	VictronUiTest
	VictronUiTestplugin
	VictronUiTestplugin_init
	VictronUiTest_resources_1
	VictronUiTest_resources_2
	VictronUiTest_resources_3
)
