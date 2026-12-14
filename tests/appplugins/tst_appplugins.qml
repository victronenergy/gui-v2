/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

// Tests that the plugins of an app share a color. The test adds two plugins of the acmeapp app to
// the plugins that tests/plugins compiles.
TestCase {
	id: root

	readonly property string acmePluginName: "acmeapp.Settings"
	readonly property string acmePagesPluginName: "acmeapp.Pages"
	readonly property string testPluginName: "guiv2tests.TestCards"
	// A plugin is not loaded without a resource. This is the dummy rcc of
	// tests/ui/plugins/tst_plugins.qml.
	readonly property string dummyResource: "cXJlcwAAAAMAAABfAAAAGAAAAC8AAAAAAAAAE3N0YXJ0LXBhZ2UgVUkgdGVzdAoADA0ot6YAUwB0AGEAcgB0AFAAYQBnAGUATgBhAHYABgVpWRUAUgBFAEEARABNAEUAAAAAAAIAAAABAAAAAQAAAAAAAAAAAAAAAAACAAAAAQAAAAIAAAAAAAAAAAAAAB4AAAAAAAEAAAAAAAABoRUTDYM="
	property string initialJson

	name: "AppPluginsTest"

	function plugin(pluginName) {
		const plugins = GuiPluginLoader.plugins
		for (let i = 0; i < plugins.length; ++i) {
			if (plugins[i].name === pluginName) {
				return plugins[i]
			}
		}
		return null
	}

	function loaded(pluginName) {
		return plugin(pluginName) !== null
	}

	function initTestCase() {
		tryVerify(function() { return root.loaded(root.testPluginName) })
		initialJson = GuiPluginLoader.pluginsJson
		const plugins = JSON.parse(initialJson)
		for (const pluginName of [acmePluginName, acmePagesPluginName]) {
			plugins.push({
				name: pluginName,
				plugintitle: pluginName,
				version: "1.0",
				resource: dummyResource,
				integrations: [ {
					type: GuiPluginLoader.PluginSettingsPage,
					url: "qrc:/" + pluginName + "/SettingsPage.qml"
				} ]
			})
		}
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
		tryVerify(function() { return root.loaded(root.acmePluginName) && root.loaded(root.acmePagesPluginName) })
	}

	function cleanupTestCase() {
		GuiPluginLoader.pluginsJson = initialJson
	}

	// The plugins of one app share a color, which differs from the color of another app's plugins.
	function test_appColor() {
		const acmeColor = plugin(acmePluginName).color
		verify(Qt.colorEqual(plugin(acmePagesPluginName).color, acmeColor))
		verify(!Qt.colorEqual(plugin(testPluginName).color, acmeColor))
	}
}