/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

// Tests which plugins GuiPluginLoader loads, depending on the apps that venus-app-manager lists.
// A plugin of the acmeapp app is added to the plugins compiled by tests/plugins. Its resource is
// a dummy rcc, so the test writes nothing. The tests set the app values on the mock backend, at
// the paths that venus-app-manager publishes.
TestCase {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("appmanager")
	readonly property string acmeAppUid: serviceUid + "/GxApps/acmeapp"
	readonly property string testsAppUid: serviceUid + "/GxApps/guiv2tests"
	readonly property string acmePluginName: "acmeapp.Settings"
	readonly property string testPluginName: "guiv2tests.TestCards"
	// The dummy rcc of tests/ui/plugins/tst_plugins.qml.
	readonly property string dummyResource: "cXJlcwAAAAMAAABfAAAAGAAAAC8AAAAAAAAAE3N0YXJ0LXBhZ2UgVUkgdGVzdAoADA0ot6YAUwB0AGEAcgB0AFAAYQBnAGUATgBhAHYABgVpWRUAUgBFAEEARABNAEUAAAAAAAIAAAABAAAAAQAAAAAAAAAAAAAAAAACAAAAAQAAAAIAAAAAAAAAAAAAAB4AAAAAAAEAAAAAAAABoRUTDYM="
	property string initialJson

	name: "AppPluginsTest"

	function loaded(pluginName) {
		const plugins = GuiPluginLoader.plugins
		for (let i = 0; i < plugins.length; ++i) {
			if (plugins[i].name === pluginName) {
				return true
			}
		}
		return false
	}

	function listTestsApp(enable) {
		MockManager.setValue(testsAppUid + "/Name", "guiv2tests")
		MockManager.setValue(testsAppUid + "/Enable", enable)
	}

	// Waits until the plugins are reloaded without the acmeapp plugin.
	function reloadWithoutAcmePlugin() {
		MockManager.setValue(acmeAppUid + "/Enable", 0)
		tryVerify(function() { return !root.loaded(root.acmePluginName) })
	}

	function initTestCase() {
		// Services.ready waits for the mock setup, which has the mock app manager.
		tryVerify(function() { return Services.ready && !!Services.platform && !!Services.settings }, 20000)
		tryVerify(function() { return root.loaded(root.testPluginName) })
		initialJson = GuiPluginLoader.pluginsJson
		const plugins = JSON.parse(initialJson)
		plugins.push({
			name: acmePluginName,
			version: "1.0",
			resource: dummyResource,
			integrations: [ {
				type: GuiPluginLoader.PluginSettingsPage,
				url: "qrc:/" + acmePluginName + "/SettingsPage.qml"
			} ]
		})
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
	}

	function cleanupTestCase() {
		GuiPluginLoader.pluginsJson = initialJson
		MockManager.removeValue(acmeAppUid)
		MockManager.removeValue(testsAppUid)
	}

	function init() {
		MockManager.setValue(acmeAppUid + "/Name", "acmeapp")
		MockManager.setValue(acmeAppUid + "/Enable", 1)
		tryVerify(function() { return root.loaded(root.acmePluginName) })
	}

	function cleanup() {
		listTestsApp(1)
	}

	function test_enabledApp() {
		verify(loaded(acmePluginName))
		verify(loaded(testPluginName))
	}

	function test_disabledApp() {
		MockManager.setValue(acmeAppUid + "/Enable", 0)
		tryVerify(function() { return !root.loaded(root.acmePluginName) })
		MockManager.setValue(acmeAppUid + "/Enable", 1)
		tryVerify(function() { return root.loaded(root.acmePluginName) })
	}

	function test_enableNotPublished() {
		// venus-app-manager does not publish Enable in safe mode.
		MockManager.removeValue(acmeAppUid + "/Enable")
		tryVerify(function() { return !root.loaded(root.acmePluginName) })
	}

	function test_removedApp() {
		MockManager.removeValue(acmeAppUid)
		tryVerify(function() { return !root.loaded(root.acmePluginName) })
	}

	function test_disabledTestsApp() {
		listTestsApp(0)
		reloadWithoutAcmePlugin()
		verify(loaded(testPluginName))
	}

	function test_unlistedTestsApp() {
		MockManager.removeValue(testsAppUid)
		reloadWithoutAcmePlugin()
		verify(loaded(testPluginName))
	}
}
