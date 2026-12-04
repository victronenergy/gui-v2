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
	// GuiPluginLoader.QuickAccessPane and GuiPluginLoader.QuickAccessPaneCard.
	readonly property int quickAccessPaneType: 4
	readonly property int quickAccessPaneCardType: 5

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
		const problem = "plugin name must start with a letter, contain only letters, digits and underscores, and be at most 64 characters"
		return [
			{ tag: "letters and digits", name: "PluginName2", problem: "" },
			{ tag: "underscore", name: "Plugin_Name", problem: "" },
			{ tag: "one letter", name: "A", problem: "" },
			{ tag: "64 characters", name: "A" + "b".repeat(63), problem: "" },
			{ tag: "empty", name: "", problem: problem },
			{ tag: "hyphen", name: "Plugin-Name", problem: problem },
			{ tag: "leading digit", name: "1Plugin", problem: problem },
			{ tag: "dot", name: "Plugin.Name", problem: problem },
			{ tag: "space", name: "Plugin Name", problem: problem },
			{ tag: "65 characters", name: "A" + "b".repeat(64), problem: problem },
			{ tag: "leading underscore", name: "_Plugin", problem: problem },
		]
	}

	function test_pluginName(data) {
		compare(GuiPluginLoaderTestHelper.checkPluginName(data.name), data.problem)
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
				name: "GoodName",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [{ type: root.settingsPageType, url: "qrc:/GoodName/Settings.qml" }]
			}
		])
		ignoreWarning(/^Ignoring plugin with invalid name at index 0 : Plugin-Name -/)
		compare(GuiPluginLoaderTestHelper.pluginNamesFromJson(json), ["GoodName"])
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

	readonly property int installerType: 7
	readonly property int brandingType: 6

	function installerPlugin(name, directory, extraIntegrations) {
		const integrations = extraIntegrations ?? []
		integrations.push({
			type: root.installerType,
			url: "qrc:/installer-test/" + directory + "/Installer.qml"
		})
		return {
			name: name,
			integrations: integrations
		}
	}

	function brandingPlugin(name, extraIntegrations) {
		const integrations = extraIntegrations ?? []
		integrations.unshift({
			type: root.brandingType,
			url: "qrc:/installer-test/branding/Branding.qml"
		})
		return {
			name: name,
			integrations: integrations
		}
	}

	function remainingNamed(result, name) {
		return result.remaining.find(plugin => plugin.name === name) ?? null
	}

	function test_firstInstallerPluginIsActive() {
		const plugins = [
			installerPlugin("First", "valid"),
			installerPlugin("Later", "second")
		]
		ignoreWarning(/Refusing to enable installer plugin Later as a prior installer plugin is already enabled/)
		const result = GuiPluginLoaderTestHelper.loadBrandingAndInstaller(JSON.stringify(plugins))
		compare(result.removed, ["Later"])
		verify(remainingNamed(result, "First") !== null)
		compare(remainingNamed(result, "First").types, [root.installerType])
		verify(remainingNamed(result, "Later") === null)
		verify(result.installer.active)
		compare(result.installer.title, "Installer Co")
		compare(result.installer.contactName, "Ada")
		compare(result.installer.website, "https://example.com/path?q=1")
		compare(result.installer.icon, "qrc:/installer-test/valid/square.svg")
		compare(result.installer.wordmark, "qrc:/installer-test/valid/wordmark.svg")
		compare(result.installer.logo, "qrc:/installer-test/valid/logo.svg")
	}

	function test_invalidInstallerUsesTheNextPlugin_data() {
		return [
			{ tag: "cannot be loaded", directory: "syntax_error" },
			{ tag: "missing logo", directory: "missing_logo" },
			{ tag: "empty title", directory: "empty_title" },
			{ tag: "not Installer", directory: "not_installer" },
		]
	}

	function test_invalidInstallerUsesTheNextPlugin(data) {
		const plugins = [
			installerPlugin("Bad", data.directory),
			installerPlugin("Next", "minimal")
		]
		ignoreWarning(/Cannot load installer plugin "?Bad"?/)
		ignoreWarning(/Ignoring invalid installer integration in plugin "Bad"/)
		ignoreWarning(/Ignoring plugin without valid integrations: "Bad"/)
		const result = GuiPluginLoaderTestHelper.loadBrandingAndInstaller(JSON.stringify(plugins))
		compare(result.removed, ["Bad"])
		verify(remainingNamed(result, "Bad") === null)
		compare(remainingNamed(result, "Next").types, [root.installerType])
		verify(result.installer.active)
		compare(result.installer.title, "Minimal Co")
		compare(result.installer.wordmark, "")
		compare(result.installer.contactName, "")
	}

	function test_extraInstallerIntegrationIsIgnored() {
		const plugin = installerPlugin("One", "valid")
		plugin.integrations.push({
			type: root.installerType,
			url: "qrc:/installer-test/second/Installer.qml"
		})
		ignoreWarning(/Ignoring extra installer integration in plugin One; only the first installer integration is used/)
		const result = GuiPluginLoaderTestHelper.loadBrandingAndInstaller(JSON.stringify([plugin]))
		compare(result.removed, [])
		compare(remainingNamed(result, "One").types, [root.installerType])
		compare(result.installer.title, "Installer Co")
	}

	function test_brandingAndInstallerOnDifferentPlugins() {
		const plugins = [
			brandingPlugin("Brand"),
			installerPlugin("Installer", "minimal")
		]
		const result = GuiPluginLoaderTestHelper.loadBrandingAndInstaller(JSON.stringify(plugins))
		compare(result.removed, [])
		compare(remainingNamed(result, "Brand").types, [root.brandingType])
		compare(remainingNamed(result, "Installer").types, [root.installerType])
		compare(result.brandingCount, 1)
		verify(result.installer.active)
		compare(result.installer.title, "Minimal Co")
	}

	// Branding runs first. A later branding plugin is removed before its Installer file is read.
	function test_laterBrandingPluginInstallerIsNotRead() {
		const later = brandingPlugin("Later", [{
			type: root.installerType,
			url: "qrc:/installer-test/second/Installer.qml"
		}])
		const plugins = [
			brandingPlugin("First"),
			later
		]
		ignoreWarning(/Refusing to enable branding plugin Later as a prior branding plugin is already enabled/)
		const result = GuiPluginLoaderTestHelper.loadBrandingAndInstaller(JSON.stringify(plugins))
		compare(result.removed, ["Later"])
		verify(!result.installer.active)
		compare(result.installer.title, "")
		compare(result.brandingCount, 1)
	}

	// pluginsFromJson() rejects the mix before it reads integrations, so a bad branding version
	// cannot leave the other integration loaded.
	function test_brandingOrInstallerCannotBeCombinedWithAnotherIntegration() {
		const mixWarning = /Ignoring plugin \w+ at index \d+ - a Branding or Installer integration cannot be combined with another integration/
		ignoreWarning(mixWarning)
		ignoreWarning(mixWarning)
		ignoreWarning(mixWarning)
		ignoreWarning(mixWarning)
		ignoreWarning(mixWarning)
		ignoreWarning(mixWarning)
		const oldBrandPage = {
			name: "OldBrandPage",
			version: "1.0.0",
			resource: "YQ==",
			requiredBrandingVersion: "99.0",
			integrations: [
				{ type: root.brandingType, url: "qrc:/OldBrandPage/Branding.qml" },
				{ type: root.settingsPageType, url: "qrc:/OldBrandPage/Settings.qml" }
			]
		}
		const json = JSON.stringify([
			{
				name: "BrandNav",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.brandingType, url: "qrc:/BrandNav/Branding.qml" },
					{ type: root.navigationPageType, url: "qrc:/BrandNav/Page.qml" }
				]
			},
			{
				name: "InstallerSettings",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.installerType, url: "qrc:/InstallerSettings/Installer.qml" },
					{ type: root.settingsPageType, url: "qrc:/InstallerSettings/Settings.qml" }
				]
			},
			{
				name: "BrandDevices",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.brandingType, url: "qrc:/BrandDevices/Branding.qml" },
					{ type: root.deviceListSettingsPageType, url: "qrc:/BrandDevices/Device.qml" }
				]
			},
			{
				name: "InstallerPane",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.installerType, url: "qrc:/InstallerPane/Installer.qml" },
					{ type: root.quickAccessPaneType, url: "qrc:/InstallerPane/Pane.qml" }
				]
			},
			{
				name: "BrandCard",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.brandingType, url: "qrc:/BrandCard/Branding.qml" },
					{ type: root.quickAccessPaneCardType, url: "qrc:/BrandCard/Card.qml" }
				]
			},
			oldBrandPage,
			{
				name: "BrandInstaller",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.brandingType, url: "qrc:/BrandInstaller/Branding.qml" },
					{ type: root.installerType, url: "qrc:/BrandInstaller/Installer.qml" }
				]
			},
			{
				name: "SettingsNav",
				version: "1.0.0",
				resource: "YQ==",
				integrations: [
					{ type: root.settingsPageType, url: "qrc:/SettingsNav/Settings.qml" },
					{ type: root.navigationPageType, url: "qrc:/SettingsNav/Page.qml", icon: "qrc:/SettingsNav/icon.svg" }
				]
			}
		])
		compare(GuiPluginLoaderTestHelper.pluginNamesFromJson(json), ["BrandInstaller", "SettingsNav"])
	}

	// Installer is a Victron.Branding type, so an unsupported Branding version drops it.
	function test_unsupportedBrandingVersionDropsInstaller() {
		ignoreWarning(/Ignoring the installer integration in plugin OldInstaller - it needs Victron\.Branding 99\.0, but this GUI has /)
		ignoreWarning(/Ignoring plugin without integrations at index 0 : "OldInstaller"/)
		const plugin = {
			name: "OldInstaller",
			version: "1.0.0",
			resource: "YQ==",
			requiredBrandingVersion: "99.0",
			integrations: [{
				type: root.installerType,
				url: "qrc:/installer-test/minimal/Installer.qml"
			}]
		}
		compare(GuiPluginLoaderTestHelper.pluginNamesFromJson(JSON.stringify([plugin])), [])
	}
}
