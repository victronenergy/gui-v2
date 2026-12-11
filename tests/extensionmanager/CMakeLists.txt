add_single_file_unit_test(extensionmanager)

# The review page's buttons have a press effect that imports Victron.UiTest. The QML import
# scanner does not follow that import, so link the static plugin here or the test cannot create
# the page.
target_link_libraries(tst_extensionmanager PRIVATE
	VictronUiTest
	VictronUiTestplugin
	VictronUiTestplugin_init
	VictronUiTest_resources_1
	VictronUiTest_resources_2
	VictronUiTest_resources_3
)
