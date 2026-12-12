/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest

TestCase {
	id: root

	name: "GuiPluginLoaderTest"

	// GuiPluginLoader.PluginSettingsPage and GuiPluginLoader.DeviceListSettingsPage. The enum
	// values are not used directly, as that would create the GuiPluginLoader singleton.
	readonly property int settingsPageType: 1
	readonly property int deviceListSettingsPageType: 2

	function pluginWithEachIntegrationType() {
		return {
			integrations: [
				{ type: root.settingsPageType, url: "qrc:/TestPlugin/SettingsPage.qml" },
				{ type: root.deviceListSettingsPageType, productId: "0xA389", title: "Test",
					url: "qrc:/TestPlugin/DevicePage.qml" },
			]
		}
	}

	function test_pluginName_data() {
		const problem = "plugin name must be <AppId>.<PluginName>, where each part starts with a letter, contains only letters and digits, and is at most 32 characters"
		return [
			{ tag: "letters and digits", name: "App2.PluginName2", problem: "" },
			{ tag: "one letter each", name: "A.B", problem: "" },
			{ tag: "32 characters each", name: "A" + "b".repeat(31) + ".C" + "d".repeat(31), problem: "" },
			{ tag: "test app ID", name: "guiv2tests.Plugin", problem: "" },
			{ tag: "example app ID", name: "guiv2examples.Plugin", problem: "" },
			{ tag: "empty", name: "", problem: problem },
			{ tag: "no app ID", name: "PluginName", problem: problem },
			{ tag: "two dots", name: "App.Plugin.Name", problem: problem },
			{ tag: "empty app ID", name: ".Plugin", problem: problem },
			{ tag: "empty plugin name", name: "App.", problem: problem },
			{ tag: "hyphen", name: "App.Plugin-Name", problem: problem },
			{ tag: "underscore in app ID", name: "My_App.Plugin", problem: problem },
			{ tag: "underscore in plugin name", name: "App.Plugin_Name", problem: problem },
			{ tag: "leading digit in app ID", name: "1App.Plugin", problem: problem },
			{ tag: "leading digit in plugin name", name: "App.1Plugin", problem: problem },
			{ tag: "space", name: "App.Plugin Name", problem: problem },
			{ tag: "33 character app ID", name: "A" + "b".repeat(32) + ".Plugin", problem: problem },
			{ tag: "33 character plugin name", name: "App.A" + "b".repeat(32), problem: problem },
		]
	}

	function test_pluginName(data) {
		compare(GuiPluginLoaderTestHelper.checkPluginName(data.name), data.problem)
	}

	// Unless it runs a test, a build that is not a Debug build does not load the example and test
	// plugins.
	function test_exampleAndTestAppIdsAreRejected() {
		GuiPluginLoaderTestHelper.setAcceptExampleAndTestAppIds(false)
		try {
			compare(GuiPluginLoaderTestHelper.checkPluginName("guiv2tests.Plugin"),
					"the app ID guiv2tests is only for example and test plugins, which only a Debug build or a test loads")
			compare(GuiPluginLoaderTestHelper.checkPluginName("guiv2examples.Plugin"),
					"the app ID guiv2examples is only for example and test plugins, which only a Debug build or a test loads")
			compare(GuiPluginLoaderTestHelper.checkPluginName("guiv2testsX.Plugin"), "")
			compare(GuiPluginLoaderTestHelper.checkPluginName("MyApp.guiv2tests"), "")
		} finally {
			GuiPluginLoaderTestHelper.setAcceptExampleAndTestAppIds(true)
		}
	}

	function test_invalidPluginNameIsSkipped() {
		const json = JSON.stringify([
			{
				name: "Plugin-Name",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [{ type: root.settingsPageType, url: "qrc:/PluginName/Settings.qml" }]
			},
			{
				name: "NoAppId",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [{ type: root.settingsPageType, url: "qrc:/NoAppId/Settings.qml" }]
			},
			{
				name: "guiv2tests.GoodName",
				plugintitle: "Good Name",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [{ type: root.settingsPageType, url: "qrc:/guiv2tests.GoodName/Settings.qml" }]
			}
		])
		ignoreWarning(/^Ignoring plugin with invalid name at index 0 : Plugin-Name -/)
		ignoreWarning(/^Ignoring plugin with invalid name at index 1 : NoAppId -/)
		compare(GuiPluginLoaderTestHelper.pluginNamesFromJson(json), ["guiv2tests.GoodName"])
	}

	// A plugin without a title is not loaded.
	function test_pluginTitle() {
		const plugin = (name, title) => {
			const p = {
				name: name,
				version: "1.0.0",
				resource: "YQ==",
				integrations: [{ type: root.settingsPageType, url: "qrc:/" + name + "/Settings.qml" }]
			}
			if (title !== undefined) {
				p.plugintitle = title
			}
			return p
		}
		const json = JSON.stringify([
			plugin("guiv2tests.Pumps", "Tank Pumps"),
			plugin("guiv2tests.Translated", "pumps_title_id"),
			plugin("guiv2tests.Untitled"),
			plugin("guiv2tests.Blank", "  "),
		])
		ignoreWarning(/^Ignoring invalid plugin at index 2 - name: "guiv2tests\.Untitled" plugintitle: "<missing>"/)
		ignoreWarning(/^Ignoring invalid plugin at index 3 - name: "guiv2tests\.Blank" plugintitle: "<missing>"/)
		compare(GuiPluginLoaderTestHelper.pluginTitlesFromJson(json), ["Tank Pumps", "pumps_title_id"])
	}

	function test_requiredGuiPluginsVersion_data() {
		const parts = GuiPluginLoaderTestHelper.guiPluginsModuleVersion().split(".").map(Number)
		const major = parts[0]
		const minor = parts[1]
		const notAVersion = "requiredGuiPluginsVersion is not a \"major.minor\" string"
		return [
			{ tag: "missing", plugin: {}, problem: "" },
			{ tag: "this version", plugin: { requiredGuiPluginsVersion: major + "." + minor }, problem: "" },
			{ tag: "first minor", plugin: { requiredGuiPluginsVersion: major + ".0" }, problem: "" },
			{ tag: "newer minor", plugin: { requiredGuiPluginsVersion: major + "." + (minor + 1) },
				problem: "it needs Victron.GuiPlugins " + major + "." + (minor + 1) + ", but this GUI only has " + major + "." + minor },
			{ tag: "newer major", plugin: { requiredGuiPluginsVersion: (major + 1) + ".0" },
				problem: "it needs Victron.GuiPlugins " + (major + 1) + ".0, but this GUI has " + major + "." + minor },
			{ tag: "older major", plugin: { requiredGuiPluginsVersion: (major - 1) + ".0" },
				problem: "it needs Victron.GuiPlugins " + (major - 1) + ".0, but this GUI has " + major + "." + minor },
			{ tag: "patch number", plugin: { requiredGuiPluginsVersion: major + ".0.0" }, problem: notAVersion },
			{ tag: "number", plugin: { requiredGuiPluginsVersion: major }, problem: notAVersion },
		]
	}

	function test_requiredGuiPluginsVersion(data) {
		compare(GuiPluginLoaderTestHelper.checkRequiredGuiPluginsVersion(JSON.stringify(data.plugin)), data.problem)
	}

	function test_supportedVersionKeepsEveryIntegration() {
		const plugin = pluginWithEachIntegrationType()
		const allTypes = [root.settingsPageType, root.deviceListSettingsPageType]
		compare(GuiPluginLoaderTestHelper.integrationTypes(JSON.stringify(plugin)), allTypes)

		plugin.requiredGuiPluginsVersion = GuiPluginLoaderTestHelper.guiPluginsModuleVersion()
		compare(GuiPluginLoaderTestHelper.integrationTypes(JSON.stringify(plugin)), allTypes)
	}

	function test_invalidIntegrationTypeIsIgnored_data() {
		return [ { tag: "negative", type: -1 }, { tag: "zero", type: 0 }, { tag: "too large", type: 7 } ]
	}

	function test_invalidIntegrationTypeIsIgnored(data) {
		const plugin = { integrations: [ { type: data.type, url: "qrc:/TestPlugin/Page.qml" } ] }
		ignoreWarning("Ignoring invalid integration at index 0 in plugin TestPlugin - type: " + data.type
				+ " url: qrc:/TestPlugin/Page.qml - invalid type")
		compare(GuiPluginLoaderTestHelper.integrationTypes(JSON.stringify(plugin)), [])
	}

	// GuiPluginLoader.NavigationPage, and NavigationPageLocation_BeforeNotifications
	// and BeforeLevels. The enum values are not used directly, as that would create
	// the GuiPluginLoader singleton.
	readonly property int navigationPageType: 3
	readonly property int beforeNotifications: 5
	readonly property int beforeLevels: 4

	function navigationPlugin(url, location) {
		const integration = {
			type: root.navigationPageType,
			url: url,
			icon: "qrc:/TestPlugin/icon.svg"
		}
		if (location !== undefined) {
			integration.location = location
		}
		return { integrations: [ integration ] }
	}

	function test_omittedNavigationLocationIsBeforeNotifications() {
		const plugin = navigationPlugin("qrc:/TestPlugin/CustomPage.qml")
		compare(GuiPluginLoaderTestHelper.navigationLocations(JSON.stringify(plugin)), [root.beforeNotifications])
	}

	function test_explicitNavigationLocationIsKept() {
		const plugin = navigationPlugin("qrc:/TestPlugin/CustomPage.qml", root.beforeLevels)
		compare(GuiPluginLoaderTestHelper.navigationLocations(JSON.stringify(plugin)), [root.beforeLevels])
	}

	function test_reservedNavigationPageNameIsIgnored() {
		const plugin = navigationPlugin("qrc:/TestPlugin/NotificationsPage.qml", root.beforeNotifications)
		ignoreWarning(/^Ignoring invalid integration at index 0 in plugin TestPlugin - type: 3 url: qrc:\/TestPlugin\/NotificationsPage.qml - navigation page file name matches a built-in page/)
		compare(GuiPluginLoaderTestHelper.integrationTypes(JSON.stringify(plugin)), [])
	}

	function test_reservedNameDoesNotDropASettingsPage() {
		const plugin = {
			integrations: [{
				type: root.settingsPageType,
				url: "qrc:/TestPlugin/NotificationsPage.qml"
			}]
		}
		compare(GuiPluginLoaderTestHelper.integrationTypes(JSON.stringify(plugin)), [root.settingsPageType])
	}

	function test_unsupportedVersionDropsEveryIntegration() {
		const plugin = pluginWithEachIntegrationType()
		const major = Number(GuiPluginLoaderTestHelper.guiPluginsModuleVersion().split(".")[0])
		plugin.requiredGuiPluginsVersion = (major + 1) + ".0"
		ignoreWarning(new RegExp("^Ignoring integration at index 0 in plugin TestPlugin - type: "
				+ root.settingsPageType + " - it needs Victron\\.GuiPlugins "))
		ignoreWarning(new RegExp("^Ignoring integration at index 1 in plugin TestPlugin - type: "
				+ root.deviceListSettingsPageType + " - it needs Victron\\.GuiPlugins "))
		compare(GuiPluginLoaderTestHelper.integrationTypes(JSON.stringify(plugin)), [])
	}

	// GuiPluginLoader.QuickAccessPane, GuiPluginLoader.QuickAccessPaneCard and GuiPluginLoader.Branding.
	readonly property int quickAccessPaneType: 4
	readonly property int quickAccessPaneCardType: 5
	readonly property int brandingType: 6

	function pluginWithIntegrations(name, types) {
		return {
			name: name,
			plugintitle: "Test",
			version: "1.0.0",
			resource: "YQ==",
			integrations: types.map((type, index) => ({
				type: type,
				url: "qrc:/" + name + "/File" + index + ".qml",
				icon: "qrc:/" + name + "/icon.svg"
			}))
		}
	}

	// pluginsFromJson() rejects the mix before it reads integrations, so a bad branding version
	// cannot leave the other integration loaded.
	function test_brandingCannotBeCombinedWithAnotherIntegration() {
		const oldBrandPage = pluginWithIntegrations("guiv2tests.OldBrandPage", [root.brandingType, root.settingsPageType])
		oldBrandPage.requiredBrandingVersion = "99.0"
		const plugins = [
			pluginWithIntegrations("guiv2tests.BrandSettings", [root.brandingType, root.settingsPageType]),
			pluginWithIntegrations("guiv2tests.BrandDevices", [root.brandingType, root.deviceListSettingsPageType]),
			pluginWithIntegrations("guiv2tests.BrandNav", [root.navigationPageType, root.brandingType]),
			pluginWithIntegrations("guiv2tests.BrandPane", [root.brandingType, root.quickAccessPaneType]),
			pluginWithIntegrations("guiv2tests.BrandCard", [root.brandingType, root.quickAccessPaneCardType]),
			oldBrandPage,
			pluginWithIntegrations("guiv2tests.BrandOnly", [root.brandingType]),
			pluginWithIntegrations("guiv2tests.SettingsNav", [root.settingsPageType, root.navigationPageType])
		]
		for (let i = 0; i < 6; ++i) {
			ignoreWarning(new RegExp("^Ignoring plugin " + plugins[i].name.replace(".", "\\.") + " at index " + i
					+ " - a Branding integration cannot be combined with another integration$"))
		}
		compare(GuiPluginLoaderTestHelper.pluginNamesFromJson(JSON.stringify(plugins)),
				["guiv2tests.BrandOnly", "guiv2tests.SettingsNav"])
	}
}
