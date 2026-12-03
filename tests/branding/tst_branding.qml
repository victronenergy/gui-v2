/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS
import Victron.Gauges
import Victron.Branding

TestCase {
	id: root

	name: "BrandingTest"

	readonly property var brandingColorThemeKeys: [
		"color_brand", "color_success", "color_warning", "color_critical", "color_info",
		"color_background_primary", "color_background_secondary", "color_page_background",
		"color_font_primary", "color_font_secondary"
	]
	// Victron's Branding colors (the built-in Branding), and the Light scheme colors computed from them.
	readonly property var victronDark: ({
		color_brand: "#387dc5", color_success: "#72b84c", color_warning: "#f0962e", color_critical: "#f35c58",
		color_info: "#387dc5",
		color_background_primary: "#000000", color_background_secondary: "#141414", color_page_background: "#000000",
		color_font_primary: "#ffffff", color_font_secondary: "#969591"
	})
	readonly property var victronLight: ({
		color_brand: "#387dc5", color_success: "#72b84c", color_warning: "#f0962e", color_critical: "#f35c58",
		color_info: "#387dc5",
		color_background_primary: "#ffffff", color_background_secondary: "#f7f7f7", color_page_background: "#e5e5e5",
		color_font_primary: "#262626", color_font_secondary: "#807f7c"
	})
	property var builtInDark
	property var builtInLight
	// The checks only resolve URLs against this URL, so no file needs to exist there.
	readonly property string pluginBrandingFileUrl: "qrc:/TestPlugin/Branding.qml"
	// GuiPluginLoader.PluginSettingsPage and GuiPluginLoader.Branding. The enum values are not
	// used directly, as that would create the GuiPluginLoader singleton.
	readonly property int pluginSettingsPageType: 1
	readonly property int brandingIntegrationType: 6

	function themeBrandingColors() {
		let result = {}
		for (const name of brandingColorThemeKeys) {
			result[name] = Theme[name].toString()
		}
		return result
	}

	VictronBranding {
		id: victronBranding
	}

	function initTestCase() {
		Theme.addBranding(victronBranding)
		BrandingTestHelper.setThemeBranding([])
		Theme.colorScheme = Theme.Light
		builtInLight = themeBrandingColors()
		Theme.colorScheme = Theme.Dark
		builtInDark = themeBrandingColors()
	}

	function init() {
		BrandingTestHelper.setThemeBranding([])
		Theme.colorScheme = Theme.Dark
		themeValuesSpy.clear()
	}

	function cleanupTestCase() {
		BrandingTestHelper.setThemeBranding([])
		Theme.colorScheme = Theme.Dark
	}

	SignalSpy {
		id: themeValuesSpy
		target: Theme
		signalName: "themeValuesChanged"
	}

	QtObject {
		id: boundToTheme
		property color brand: Theme.color_brand
		property color button: Theme.color_button
		// Gauges.statusColor() must not be a C++ function: a binding does not record Theme reads made
		// inside a C++ function, so these would not follow a custom branding change.
		property color info: Gauges.statusColor(Theme.Ok)
		property color infoDark: Gauges.statusColor(Theme.Ok, true)
		property color warning: Gauges.statusColor(Theme.Warning)
		property url splashLogoIcon: Theme.splash_logo_icon
		property bool hasPluginBranding: Theme.hasPluginBranding
	}

	function test_snapshotHasOnlySetProperties() {
		const branding = Qt.createQmlObject(
			'import Victron.Branding; Branding { color_brand: "#003366"; splash_logo_icon_preserve_colors: false }',
			root)
		const data = BrandingTestHelper.snapshot(branding)
		branding.destroy()
		compare(Object.keys(data).sort(), ["color_brand", "splash_logo_icon_preserve_colors"])
		compare(data.color_brand.toString(), "#003366")
		compare(data.splash_logo_icon_preserve_colors, false)
	}

	function test_brandingCannotHoldChildObjects() {
		let failed = false
		try {
			Qt.createQmlObject('import QtQml; import Victron.Branding; Branding { QtObject {} }', root)
		} catch (e) {
			failed = true
		}
		verify(failed)
	}

	function test_noBrandingUsesVictronColors() {
		verify(!Theme.hasPluginBranding)
		compare(themeBrandingColors(), victronDark)
		compare(BrandingTestHelper.resolvedBrandingColors().lightModeBackgroundFactorThousandths, 1120)
		compare(Theme.font_family, "Roboto")
		compare(Theme.quantity_font_family, "Roboto")
		compare(Theme.splash_logo_icon.toString(), "qrc:/images/splash-logo-icon.svg")
		compare(Theme.splash_logo_text.toString(), "qrc:/images/splash-logo-text.svg")
		verify(!Theme.splash_logo_icon_preserve_colors)
		verify(!Theme.splash_logo_text_preserve_colors)
		compare(Theme.splash_gauge_animation.toString(), "")
		compare(Theme.splash_gauge_animation_light.toString(), "")
		Theme.colorScheme = Theme.Light
		compare(themeBrandingColors(), victronLight)
	}

	function test_lastWriterWins() {
		// The loader passes at most one custom branding. This checks the list merge itself.
		BrandingTestHelper.setThemeBranding([
			{ pluginName: "A", color_brand: "#111111", color_critical: "#222222", splash_logo_text: "file:///a/text.svg",
				splash_gauge_animation: "file:///a/gauge.gif" },
			{ pluginName: "B", color_brand: "#333333", splash_logo_icon: "file:///b/icon.svg", splash_logo_icon_preserve_colors: true,
				splash_gauge_animation_light: "file:///b/gauge.gif" },
		])
		compare(themeValuesSpy.count, 1)
		compare(Theme.color_brand.toString(), "#333333")
		compare(Theme.color_critical.toString(), "#222222")
		compare(Theme.color_warning.toString(), builtInDark.color_warning)
		compare(Theme.splash_logo_icon.toString(), "file:///b/icon.svg")
		verify(Theme.hasPluginBranding)
		verify(boundToTheme.hasPluginBranding)
		verify(Theme.splash_logo_icon_preserve_colors)
		compare(Theme.splash_logo_text.toString(), "file:///a/text.svg")
		verify(!Theme.splash_logo_text_preserve_colors)
		compare(Theme.splash_gauge_animation.toString(), "file:///a/gauge.gif")
		compare(Theme.splash_gauge_animation_light.toString(), "file:///b/gauge.gif")
		compare(boundToTheme.brand.toString(), "#333333")
		compare(boundToTheme.splashLogoIcon.toString(), "file:///b/icon.svg")

		BrandingTestHelper.setThemeBranding([])
		compare(themeValuesSpy.count, 2)
		verify(!Theme.hasPluginBranding)
		verify(!boundToTheme.hasPluginBranding)
		compare(themeBrandingColors(), builtInDark)
		compare(boundToTheme.brand.toString(), builtInDark.color_brand)
		compare(Theme.splash_logo_icon.toString(), "qrc:/images/splash-logo-icon.svg")
		compare(Theme.splash_gauge_animation.toString(), "")
		compare(Theme.splash_gauge_animation_light.toString(), "")
	}

	// The background colors of the Branding whose color_background_primary is used, or of a later
	// one, and that Branding's light_mode_background_factor. Each list is background_primary,
	// background_secondary, page background, font_primary and font_secondary.
	function warningListContains(warnings, text) {
		for (let i = 0; i < warnings.length; ++i) {
			if (String(warnings[i]).indexOf(text) >= 0) {
				return true
			}
		}
		return false
	}

	function test_firstBrandingPluginInLoadOrderIsUsed() {
		const refuseZebra = "Refusing to enable branding plugin Zebra as a prior branding plugin is already enabled"
		ignoreWarning(refuseZebra)
		// Apple sorts before Zebra, so a name-sorted last-writer merge would use Zebra.
		const plugins = [
			{
				name: "Before",
				integrations: [{ type: pluginSettingsPageType, url: "qrc:/Before/SettingsPage.qml" }],
			},
			{
				name: "Apple",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("valid") }],
			},
			{
				name: "Zebra",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("BrandingMinimalExample") }],
			},
			{
				name: "After",
				integrations: [{ type: pluginSettingsPageType, url: "qrc:/After/SettingsPage.qml" }],
			},
		]
		const result = BrandingTestHelper.enableFirstBrandingPlugin(JSON.stringify(plugins))
		compare(result.branding.length, 1)
		compare(result.branding[0].pluginName, "Apple")
		compare(result.branding[0].color_brand.toString(), "#003366")
		compare(result.removed, ["Zebra"])
		compare(result.remaining.length, 3)
		compare(result.remaining[0].name, "Before")
		compare(result.remaining[0].types, [pluginSettingsPageType])
		compare(result.remaining[1].name, "Apple")
		compare(result.remaining[1].types, [brandingIntegrationType])
		compare(result.remaining[2].name, "After")
		compare(result.remaining[2].types, [pluginSettingsPageType])
		compare(result.warnings, [refuseZebra])
	}

	function test_invalidBrandingPluginDoesNotBlockTheNextPlugin() {
		ignoreWarning(/Cannot load branding for plugin BrokenOnly : /)
		ignoreWarning(/Ignoring invalid branding integration in plugin "BrokenOnly"/)
		ignoreWarning(/Ignoring plugin without valid integrations: "BrokenOnly"/)
		const plugins = [
			{
				name: "BrokenOnly",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("syntax_error") }],
			},
			{
				name: "Apple",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("valid") }],
			},
		]
		const result = BrandingTestHelper.enableFirstBrandingPlugin(JSON.stringify(plugins))
		compare(result.removed, ["BrokenOnly"])
		compare(result.remaining.length, 1)
		compare(result.remaining[0].name, "Apple")
		compare(result.remaining[0].types, [brandingIntegrationType])
		compare(result.branding.length, 1)
		compare(result.branding[0].pluginName, "Apple")
		compare(result.branding[0].color_brand.toString(), "#003366")
		verify(!warningListContains(result.warnings, "Refusing to enable"))
		verify(warningListContains(result.warnings, "Ignoring invalid branding integration in plugin"))
	}

	function test_failedBrandingIntegrationDoesNotBlockTheNextOnTheSamePlugin() {
		ignoreWarning(/Cannot load branding for plugin Apple : /)
		ignoreWarning(/Ignoring invalid branding integration in plugin "Apple"/)
		const plugins = [{
			name: "Apple",
			integrations: [
				{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("syntax_error") },
				{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("valid") },
			],
		}]
		const result = BrandingTestHelper.enableFirstBrandingPlugin(JSON.stringify(plugins))
		compare(result.removed, [])
		compare(result.branding.length, 1)
		compare(result.branding[0].color_brand.toString(), "#003366")
		compare(result.remaining[0].types, [brandingIntegrationType])
		verify(!warningListContains(result.warnings, "Refusing to enable"))
		verify(!warningListContains(result.warnings, "Ignoring extra branding integration"))
	}

	function test_extraBrandingIntegrationOnTheSamePluginIsNotUsed() {
		const extra = "Ignoring extra branding integration in plugin Apple; only the first branding integration is used"
		ignoreWarning(extra)
		const plugins = [{
			name: "Apple",
			integrations: [
				{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("valid") },
				{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("BrandingMinimalExample") },
			],
		}]
		const result = BrandingTestHelper.enableFirstBrandingPlugin(JSON.stringify(plugins))
		compare(result.removed, [])
		compare(result.branding.length, 1)
		compare(result.branding[0].color_brand.toString(), "#003366")
		compare(result.remaining[0].types, [brandingIntegrationType])
		compare(result.warnings, [extra])
	}

	function test_brandingPluginWithOtherIntegrationsIsIgnored() {
		ignoreWarning(/Ignoring plugin at index 0 : "Mixed" - a plugin with a custom branding integration cannot have other integrations/)
		const plugins = [
			{
				name: "Mixed",
				integrations: [
					{ type: pluginSettingsPageType, url: "qrc:/Mixed/SettingsPage.qml" },
					{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("BrandingMinimalExample") },
				],
			},
			{
				name: "Apple",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("valid") }],
			},
		]
		const result = BrandingTestHelper.enableFirstBrandingPlugin(JSON.stringify(plugins))
		compare(result.remaining.length, 1)
		compare(result.remaining[0].name, "Apple")
		compare(result.branding.length, 1)
		compare(result.branding[0].pluginName, "Apple")
	}

	function test_selectedBrandingPlugin_data() {
		return [
			{ tag: "second in load order", selected: "Zebra", branding: ["Zebra"] },
			{ tag: "first in load order", selected: "Apple", branding: ["Apple"] },
			{ tag: "none selected", selected: "", branding: [] },
			{ tag: "not installed", selected: "Missing", branding: [] },
			{ tag: "not a branding plugin", selected: "Before", branding: [] },
		]
	}

	function test_selectedBrandingPlugin(data) {
		const plugins = [
			{
				name: "Before",
				integrations: [{ type: pluginSettingsPageType, url: "qrc:/Before/SettingsPage.qml" }],
			},
			{
				name: "Apple",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("valid") }],
			},
			{
				name: "Zebra",
				integrations: [{ type: brandingIntegrationType, url: BrandingTestHelper.brandingFileUrl("BrandingMinimalExample") }],
			},
		]
		const result = BrandingTestHelper.enableSelectedBrandingPlugin(JSON.stringify(plugins), data.selected)
		compare(result.branding.map(b => b.pluginName), data.branding)
		// The branding plugins that are not selected stay loaded, so that selecting one needs no reload.
		compare(result.removed, [])
		compare(result.remaining.map(p => p.name), ["Before", "Apple", "Zebra"])
		compare(result.warnings, [])
	}

	function test_backgroundColors_data() {
		const victronDarkScheme = ["#000000", "#141414", "#000000", "#ffffff", "#969591"]
		const victronLightScheme = ["#ffffff", "#f7f7f7", "#e5e5e5", "#262626", "#807f7c"]
		const grayDarkScheme = ["#1a1a1a", "#2c2c2c", "#1a1a1a", "#ffffff", "#969591"]
		const grayLightScheme = ["#e5e5e5", "#d3d3d3", "#cecece", "#222222", "#737370"]
		return [
			{
				tag: "color_brand only",
				pluginBranding: [{ pluginName: "A", color_brand: "#f28c28" }],
				darkScheme: victronDarkScheme, lightScheme: victronLightScheme, factorThousandths: 1120
			},
			{
				// Matching Victron's background_primary does not restore Victron's secondary or factor.
				tag: "Victron black without a factor",
				pluginBranding: [{ pluginName: "A", color_background_primary: "#000000" }],
				darkScheme: victronDarkScheme,
				lightScheme: ["#ffffff", "#ebebeb", "#e5e5e5", "#262626", "#807f7c"],
				factorThousandths: 1000
			},
			{
				tag: "background_primary only",
				pluginBranding: [{ pluginName: "A", color_background_primary: "#1a1a1a" }],
				darkScheme: grayDarkScheme, lightScheme: grayLightScheme, factorThousandths: 1000
			},
			{
				tag: "later background_secondary",
				pluginBranding: [
					{ pluginName: "A", color_background_primary: "#1a1a1a" },
					{ pluginName: "B", color_background_secondary: "#333333" },
				],
				darkScheme: ["#1a1a1a", "#333333", "#1a1a1a", "#ffffff", "#969591"],
				lightScheme: ["#e5e5e5", "#cccccc", "#cecece", "#222222", "#6d6d6a"], factorThousandths: 1000
			},
			{
				tag: "earlier background_secondary and page",
				pluginBranding: [
					{ pluginName: "A", color_background_secondary: "#333333", color_background_page: "#101010" },
					{ pluginName: "B", color_background_primary: "#1a1a1a" },
				],
				darkScheme: grayDarkScheme, lightScheme: grayLightScheme, factorThousandths: 1000
			},
			{
				tag: "factor 0.45",
				pluginBranding: [
					{ pluginName: "A", color_background_primary: "#1a1a1a", light_mode_background_factor: 0.45 },
				],
				darkScheme: grayDarkScheme,
				lightScheme: ["#adadad", "#a5a5a5", "#9b9b9b", "#1a1a1a", "#4c4b4a"],
				factorThousandths: 450
			},
			{
				// The green channel of font_secondary is exactly 61.5: integer mixing rounds it up.
				tag: "factor 0.3",
				pluginBranding: [
					{ pluginName: "A", color_background_primary: "#1a1a1a", light_mode_background_factor: 0.3 },
				],
				darkScheme: grayDarkScheme,
				lightScheme: ["#9e9e9e", "#999999", "#8e8e8e", "#181818", "#3e3e3c"],
				factorThousandths: 300
			},
			{
				tag: "factor before the background_primary that is used",
				pluginBranding: [
					{ pluginName: "A", color_background_primary: "#1a1a1a", light_mode_background_factor: 0.45 },
					{ pluginName: "B", color_background_primary: "#1a1a1a" },
				],
				darkScheme: grayDarkScheme, lightScheme: grayLightScheme, factorThousandths: 1000
			},
			{
				tag: "factor without background_primary",
				pluginBranding: [
					{ pluginName: "A", color_background_primary: "#1a1a1a" },
					{ pluginName: "B", light_mode_background_factor: 0.45 },
				],
				darkScheme: grayDarkScheme, lightScheme: grayLightScheme, factorThousandths: 1000
			},
			{
				tag: "factor only",
				pluginBranding: [{ pluginName: "A", light_mode_background_factor: 0.45 }],
				darkScheme: victronDarkScheme, lightScheme: victronLightScheme, factorThousandths: 1120
			},
		]
	}

	function test_backgroundColors(data) {
		const names = [
			"color_background_primary", "color_background_secondary", "color_page_background",
			"color_font_primary", "color_font_secondary"
		]
		BrandingTestHelper.setThemeBranding(data.pluginBranding)
		compare(BrandingTestHelper.resolvedBrandingColors().lightModeBackgroundFactorThousandths,
			data.factorThousandths)
		compare(names.map(name => Theme[name].toString()), data.darkScheme)
		Theme.colorScheme = Theme.Light
		compare(names.map(name => Theme[name].toString()), data.lightScheme)
	}

	// The Branding colors are the Dark scheme's, however light they are: a light background_primary
	// gives a dark Light scheme.
	function test_lightBackgroundIsForDarkScheme() {
		ignoreWarning("Branding from plugin Pale: color_font_primary on color_background_primary has a contrast ratio of 1.32:1 in the Dark color scheme, below 4.5:1")
		ignoreWarning("Branding from plugin Pale: color_font_primary on color_background_primary has a contrast ratio of 1.24:1 in the Light color scheme, below 4.5:1")
		BrandingTestHelper.setThemeBranding([{ pluginName: "Pale", color_background_primary: "#e0e0e0" }])
		compare(Theme.color_background_primary.toString(), "#e0e0e0")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_background_primary.toString(), "#1f1f1f")
	}

	// font_primary is inverted for Light. font_secondary is not: each scheme moves it toward its
	// font_primary, in 5% steps, until it is readable.
	function test_fontColors() {
		BrandingTestHelper.setThemeBranding([{ color_font_primary: "#eeeeee", color_font_secondary: "#222222" }])
		compare(Theme.color_font_primary.toString(), "#eeeeee")
		compare(Theme.color_font_secondary.toString(), "#696969")

		Theme.colorScheme = Theme.Light
		compare(Theme.color_font_primary.toString(), "#353535")
		compare(Theme.color_font_secondary.toString(), "#222222")
	}

	function test_secondaryTextIsReadable() {
		compare(Theme.color_font_secondary.toString(), "#969591")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_font_secondary.toString(), "#807f7c")
		for (const background of [Theme.color_page_background, Theme.color_background_secondary]) {
			verify(BrandingTestHelper.contrastRatio(Theme.color_font_secondary.toString(), background.toString()) >= 3.0)
		}
	}

	// The dim and dark colors are the color blended onto background_primary, and are opaque.
	function test_dimAndDarkColors() {
		compare(BrandingTestHelper.blendOnto("#387dc5", 0x4d, "#000000"), "#11263b")
		compare(BrandingTestHelper.blendOnto("#387dc5", 0xb3, "#000000"), "#27588a")
		compare(Theme.color_darkBlue.toString(), "#11263b")
		compare(Theme.color_dimBlue.toString(), "#27588a")
		// Not the old hand-picked #592220: the formula gives a lighter red.
		compare(Theme.color_dimCritical.toString(), "#ab413e")
		compare(Theme.color_darkBlue.a, 1)
		compare(Theme.color_critical_background.a, 1)
		// The translucent exceptions.
		verify(Theme.color_dimWhite2.a < 1)
		verify(Theme.color_darkGray2.a < 1)

		Theme.colorScheme = Theme.Light
		compare(Theme.color_button_down.toString(), "#73a4d6")
		compare(Theme.color_darkBlue.a, 1)
	}

	// The dim and dark colors are recomputed on a custom branding background, even with the Victron brand color.
	function test_dimAndDarkColorsFollowTheBackground() {
		BrandingTestHelper.setThemeBranding([{ pluginName: "A", color_background_primary: "#1a1a1a" }])
		compare(Theme.color_darkBrand.toString(), "#23384e")
		compare(Theme.color_darkInfo.toString(), "#23384e")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_darkBrand.toString(), "#b1c6db")
		compare(Theme.color_darkInfo.toString(), "#b1c6db")
	}

	function test_brandColorChangesOnlyColorsThatUseIt() {
		const before = {
			success: Theme.color_success.toString(),
			warning: Theme.color_warning.toString(),
			critical: Theme.color_critical.toString(),
			info: Theme.color_info.toString(),
			blue: Theme.color_blue.toString(),
			page: Theme.color_page_background.toString(),
		}
		BrandingTestHelper.setThemeBranding([{ color_brand: "#003366" }])
		compare(Theme.color_button.toString(), "#003366")
		compare(Theme.color_navigationBar_button_on.toString(), "#003366")
		compare(Theme.color_darkBrand.toString(), "#000f1f")
		compare(Theme.color_info.toString(), before.info)
		compare({
			success: Theme.color_success.toString(),
			warning: Theme.color_warning.toString(),
			critical: Theme.color_critical.toString(),
			info: Theme.color_info.toString(),
			blue: Theme.color_blue.toString(),
			page: Theme.color_page_background.toString(),
		}, before)
	}

	// Text on colored fills is white if white reaches 3.0:1 on every listed fill, else the darker font_primary.
	function test_textColorOnFills() {
		compare(Theme.color_button_down_text.toString(), "#ffffff")
		compare(Theme.color_button_pressed_text.toString(), "#ffffff")
		compare(Theme.color_dimCritical_text.toString(), "#ffffff")
		// color_dimSuccess_text is text_color_on(color_dimSuccess) only, so it stays #ffffff.
		compare(Theme.color_dimSuccess_text.toString(), "#ffffff")
		compare(Theme.color_toastNotification_foreground_informative.toString(), "#ffffff")
		// Victron orange is 2.3:1 with white. The text sits on the dimmed background, where white
		// passes, in both schemes. Do not include the status strip.
		compare(Theme.color_toastNotification_foreground_warning.toString(), "#ffffff")
		compare(Theme.color_toastNotification_foreground_error.toString(), "#ffffff")
		compare(Theme.color_solarHistoryErrorView_primaryText.toString(), "#ffffff")
		// "Last" / "2nd last" are drawn on the error fill, not the page. color_font_secondary
		// does not have 3:1 there. Do not set this back to color_font_secondary.
		compare(Theme.color_solarHistoryErrorView_secondaryText.toString(), "#b9b9b6")
		verify(BrandingTestHelper.contrastRatio(Theme.color_solarHistoryErrorView_secondaryText.toString(),
				Theme.color_toastNotification_background_error.toString()) >= 3)
		Theme.colorScheme = Theme.Light
		compare(Theme.color_solarHistoryErrorView_secondaryText.toString(), "#b9b9b7")
		// Only the brand color is checked, not the lighter background of the pressed button.
		compare(Theme.color_button_down_text.toString(), "#ffffff")
		compare(Theme.color_button_pressed_text.toString(), "#262626")
		compare(Theme.color_demoModeIndicator_foreground.toString(), "#262626")
		compare(Theme.color_toastNotification_foreground_warning.toString(), "#ffffff")

		BrandingTestHelper.setThemeBranding([{ color_brand: "#72b84c" }])
		compare(Theme.color_button_down_text.toString(), "#262626")
		compare(Theme.color_button_pressed_text.toString(), "#262626")
		Theme.colorScheme = Theme.Dark
		compare(Theme.color_button_down_text.toString(), "#262626")
		compare(Theme.color_button_pressed_text.toString(), "#ffffff")

		BrandingTestHelper.setThemeBranding([{ color_brand: "#ffffff" }])
		compare(Theme.color_button_down_text.toString(), "#262626")
		compare(Theme.color_button_pressed_text.toString(), "#ffffff")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_button_pressed_text.toString(), "#262626")

		BrandingTestHelper.setThemeBranding([{ color_success: "#ffff00" }])
		Theme.colorScheme = Theme.Dark
		compare(Theme.color_dimSuccess_text.toString(), "#262626")
		compare(Theme.color_dimCritical_text.toString(), "#ffffff")

		// #cccccc is 1.6:1 with white, but its dimmed background is 3.2:1. Toast text stays white.
		// Do not include the status strip.
		BrandingTestHelper.setThemeBranding([{ color_info: "#cccccc" }])
		compare(Theme.color_toastNotification_foreground_informative.toString(), "#ffffff")
		compare(Theme.color_toastNotification_foreground_error.toString(), "#ffffff")

		// SilenceAlarmButton uses this for its enabled label, including while pressed.
		// A light critical color must not leave that label white.
		BrandingTestHelper.setThemeBranding([{ color_critical: "#ffff00" }])
		compare(Theme.color_dimCritical_text.toString(), "#262626")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_dimCritical_text.toString(), "#262626")
		Theme.colorScheme = Theme.Dark

		// A light warning must darken only the warning toast. The old shared foreground turned the
		// informative toast dark as well.
		BrandingTestHelper.setThemeBranding([{ color_warning: "#ffff00" }])
		compare(Theme.color_toastNotification_foreground_warning.toString(), "#262626")
		compare(Theme.color_toastNotification_foreground_informative.toString(), "#ffffff")
		compare(Theme.color_toastNotification_foreground_error.toString(), "#ffffff")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_toastNotification_foreground_informative.toString(), "#ffffff")
		compare(Theme.color_toastNotification_foreground_warning.toString(), "#262626")

		// #969696: white is 2.96:1 on the status strip, but 5.5:1 on the dimmed background.
		// Toast text is judged on the background only, so it stays white. Do not add the strip.
		// The solar-history title is drawn on both fills, so it is darkened to #1f1f1f.
		// Both schemes blend the toast background onto the dark background.
		BrandingTestHelper.setThemeBranding([{
			color_info: "#969696",
			color_warning: "#969696",
			color_critical: "#969696"
		}])
		for (const scheme of [Theme.Dark, Theme.Light]) {
			Theme.colorScheme = scheme
			compare(Theme.color_toastNotification_foreground_informative.toString(), "#ffffff")
			compare(Theme.color_toastNotification_foreground_warning.toString(), "#ffffff")
			compare(Theme.color_toastNotification_foreground_error.toString(), "#ffffff")
			compare(Theme.color_solarHistoryErrorView_primaryText.toString(), "#1f1f1f")
			verify(BrandingTestHelper.contrastRatio(
					Theme.color_toastNotification_foreground_informative.toString(),
					Theme.color_toastNotification_background_informative.toString()) >= 3)
			verify(BrandingTestHelper.contrastRatio(
					Theme.color_toastNotification_foreground_warning.toString(),
					Theme.color_toastNotification_background_warning.toString()) >= 3)
			verify(BrandingTestHelper.contrastRatio(
					Theme.color_toastNotification_foreground_error.toString(),
					Theme.color_toastNotification_background_error.toString()) >= 3)
			verify(BrandingTestHelper.contrastRatio(
					Theme.color_solarHistoryErrorView_primaryText.toString(),
					Theme.color_toastNotification_background_error.toString()) >= 3)
			verify(BrandingTestHelper.contrastRatio(
					Theme.color_solarHistoryErrorView_primaryText.toString(),
					Theme.color_toastNotification_highlight_error.toString()) >= 3)
		}
		compare(Theme.color_toastNotification_highlight_informative.toString(), "#969696")
		compare(Theme.color_toastNotification_background_informative.toString(), "#696969")
	}

	// The selected Off side of a switch draws color_button_down_text on color_button_off_background.
	// Unpair draws color_darkCritical_text on color_darkCritical, including while pressed.
	// Apply-all draws color_button_on_background_modified_text on that modified fill.
	function test_fillsStayReadableForTheirLabels() {
		compare(Theme.color_button_off_background.toString(), "#27588a")
		compare(Theme.color_darkCritical_text.toString(), "#ffffff")
		compare(Theme.color_button_on_background_modified_text.toString(), "#ffffff")
		Theme.colorScheme = Theme.Light
		// Plain dim(color_brand) is #73a4d6, which is 2.62:1 with the white brand label.
		compare(Theme.color_button_off_background.toString(), "#6b98c7")
		compare(Theme.color_darkCritical_text.toString(), "#262626")
		compare(Theme.color_button_on_background_modified_text.toString(), "#262626")
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_down_text.toString(), Theme.color_button_off_background.toString()) >= 3)
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_darkCritical_text.toString(), Theme.color_darkCritical.toString()) >= 3)
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_on_background_modified_text.toString(),
				Theme.color_button_on_background_modified.toString()) >= 3)

		// #888888: the Light dimmed brand is #ababab, and white on it is 2.30:1.
		BrandingTestHelper.setThemeBranding([{ color_brand: "#888888" }])
		compare(Theme.color_button_down_text.toString(), "#ffffff")
		compare(Theme.color_button_off_background.toString(), "#949494")
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_down_text.toString(), Theme.color_button_off_background.toString()) >= 3)

		// #959595: white is under 3:1, so the label is #262626. The Dark dimmed brand is #696969.
		BrandingTestHelper.setThemeBranding([{ color_brand: "#959595" }])
		Theme.colorScheme = Theme.Dark
		compare(Theme.color_button_down_text.toString(), "#262626")
		compare(Theme.color_button_off_background.toString(), "#6f6f6f")
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_down_text.toString(), Theme.color_button_off_background.toString()) >= 3)

		// A white brand does not change the critical fill, but the pressed label must stay on it.
		BrandingTestHelper.setThemeBranding([{ color_brand: "#ffffff" }])
		compare(Theme.color_darkCritical_text.toString(), "#ffffff")
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_darkCritical_text.toString(), Theme.color_darkCritical.toString()) >= 3)
		Theme.colorScheme = Theme.Light
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_on_background_modified_text.toString(),
				Theme.color_button_on_background_modified.toString()) >= 3)

		BrandingTestHelper.setThemeBranding([{ color_critical: "#ffff00", color_warning: "#ffff00" }])
		Theme.colorScheme = Theme.Dark
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_darkCritical_text.toString(), Theme.color_darkCritical.toString()) >= 3)
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_on_background_modified_text.toString(),
				Theme.color_button_on_background_modified.toString()) >= 3)
		Theme.colorScheme = Theme.Light
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_darkCritical_text.toString(), Theme.color_darkCritical.toString()) >= 3)
		verify(BrandingTestHelper.contrastRatio(
				Theme.color_button_on_background_modified_text.toString(),
				Theme.color_button_on_background_modified.toString()) >= 3)
	}

	function test_batteryGaugeText() {
		compare(Theme.color_overviewPage_widget_battery_background.toString(), "#387dc5")
		compare(Theme.color_overviewPage_widget_battery_font_secondary.toString(), "#b8ffffff")
		Theme.colorScheme = Theme.Light
		compare(Theme.color_overviewPage_widget_battery_background.toString(), "#73a4d6")
		compare(Theme.color_overviewPage_widget_battery_font_secondary.toString(), "#a3272622")

		// Readings use color_font_primary, on both the fill and the unfilled part. No text color
		// has 3:1 on both a white fill and the unfilled gray, so the fill is darkened. Do not set
		// it back to color_brand.
		BrandingTestHelper.setThemeBranding([{ color_brand: "#ffffff" }])
		Theme.colorScheme = Theme.Dark
		compare(Theme.color_overviewPage_widget_battery_background.toString(), "#949494")
		compare(Theme.color_overviewPage_widget_background.toString(), "#4d4d4d")
		compare(Theme.color_overviewPage_widget_battery_font_secondary.toString(), "#fcffffff")
		verify(BrandingTestHelper.contrastRatio("#ffffff", "#949494") >= 3)
		verify(BrandingTestHelper.contrastRatio(
				BrandingTestHelper.blendOnto("#ffffff", 0xfc, "#949494"), "#949494") >= 3)
		verify(BrandingTestHelper.contrastRatio(
				BrandingTestHelper.blendOnto("#ffffff", 0xfc, "#4d4d4d"), "#4d4d4d") >= 3)

		BrandingTestHelper.setThemeBranding([{ color_brand: "#000000" }])
		Theme.colorScheme = Theme.Light
		compare(Theme.color_overviewPage_widget_battery_background.toString(), "#6f6f6f")
		compare(Theme.color_overviewPage_widget_battery_font_secondary.toString(), "#fe272622")
		verify(BrandingTestHelper.contrastRatio("#262626", "#6f6f6f") >= 3)
		verify(BrandingTestHelper.contrastRatio("#262626", Theme.color_overviewPage_widget_background.toString()) >= 3)
		verify(BrandingTestHelper.contrastRatio(
				BrandingTestHelper.blendOnto("#272622", 0xfe, "#6f6f6f"), "#6f6f6f") >= 3)
	}

	function test_lightModeBackgroundColor_data() {
		return [
			{ tag: "factor 1.12 #000000", color: "#000000", factor: 1120, expected: "#ffffff" },
			{ tag: "factor 1.12 #050505", color: "#050505", factor: 1120, expected: "#fefefe" },
			{ tag: "factor 1.12 #0a0a0a", color: "#0a0a0a", factor: 1120, expected: "#fdfdfd" },
			{ tag: "factor 1.12 #0f0f0f", color: "#0f0f0f", factor: 1120, expected: "#fafafa" },
			{ tag: "factor 1.12 #141414", color: "#141414", factor: 1120, expected: "#f7f7f7" },
			{ tag: "factor 1.12 #1e1e1e", color: "#1e1e1e", factor: 1120, expected: "#ededed" },
			{ tag: "factor 1 #141414", color: "#141414", factor: 1000, expected: "#ebebeb" },
			{ tag: "factor 1 #e0e0e0", color: "#e0e0e0", factor: 1000, expected: "#1f1f1f" },
			// Exactly 113.5 per channel: the double operations, in this order, give 113.
			{ tag: "factor 1.12 tie", color: "#8c8c8c", factor: 1120, expected: "#717171" },
		]
	}

	function test_lightModeBackgroundColor(data) {
		compare(BrandingTestHelper.lightModeBackgroundColor(data.color, data.factor), data.expected)
	}

	function test_lightModeBackgroundColorOfGrays() {
		const gray = value => "#" + value.toString(16).padStart(2, "0").repeat(3)
		// Up to a factor of 1, the result is exactly 0.5 + factor * (0.5 - lightness).
		for (const factorThousandths of [1, 300, 450, 999, 1000]) {
			const factor = factorThousandths / 1000
			for (let value = 0; value < 256; ++value) {
				const expected = Math.max(0, Math.min(255,
					Math.floor((0.5 + factor * (0.5 - value / 255)) * 255 + 0.5)))
				compare(BrandingTestHelper.lightModeBackgroundColor(gray(value), factorThousandths), gray(expected),
					"factor " + factor + " " + gray(value))
			}
		}
		// Above it, the softening near black and white keeps black white, and never reverses the order.
		for (const factorThousandths of [1001, 1120, 1500, 2000]) {
			compare(BrandingTestHelper.lightModeBackgroundColor("#000000", factorThousandths), "#ffffff")
			compare(BrandingTestHelper.lightModeBackgroundColor("#ffffff", factorThousandths), "#000000")
			let previous = 256
			for (let value = 0; value < 256; ++value) {
				const result = parseInt(
					BrandingTestHelper.lightModeBackgroundColor(gray(value), factorThousandths).substring(1, 3), 16)
				verify(result <= previous, "factor " + factorThousandths / 1000 + " " + gray(value))
				previous = result
			}
		}
	}

	// A color that aliases a Branding color follows it, also through another alias. A palette color
	// (such as color_blue) does not.
	function test_aliasesFollowTheirBrandingColor() {
		const blue = Theme.color_blue.toString()
		BrandingTestHelper.setThemeBranding([{ color_brand: "#003366", color_success: "#00ff00", color_warning: "#ff00ff" }])
		compare(Theme.color_button.toString(), "#003366")
		compare(Theme.color_settings_breadcrumb_background_top_page.toString(), "#003366")
		compare(boundToTheme.button.toString(), "#003366")
		compare(Theme.color_blue.toString(), blue)
		compare(Theme.color_focus_highlight.toString(), "#00ff00")

		Theme.colorScheme = Theme.Light
		compare(Theme.color_button.toString(), "#003366")
		compare(Theme.color_focus_highlight.toString(), "#ff00ff")
	}

	// Gauges.statusColor() is JavaScript, so a binding records the Theme colors it reads. A C++ lookup
	// would leave these properties stuck on the colors from when the binding was first evaluated.
	function test_statusColorBindingFollowsTheTheme() {
		compare(boundToTheme.info.toString(), Theme.color_info.toString())
		compare(boundToTheme.infoDark.toString(), Theme.color_darkInfo.toString())
		compare(boundToTheme.warning.toString(), Theme.color_warning.toString())

		BrandingTestHelper.setThemeBranding([{ color_info: "#112233", color_warning: "#ff00ff" }])
		compare(boundToTheme.info.toString(), "#112233")
		compare(boundToTheme.warning.toString(), "#ff00ff")
		compare(boundToTheme.infoDark.toString(), Theme.color_darkInfo.toString())

		Theme.colorScheme = Theme.Light
		compare(boundToTheme.info.toString(), "#112233")
		compare(boundToTheme.infoDark.toString(), Theme.color_darkInfo.toString())
		compare(boundToTheme.warning.toString(), "#ff00ff")
	}

	function test_fontFamilies() {
		verify(BrandingTestHelper.setBuiltInFontRegistered(true))
		BrandingTestHelper.setThemeBranding([{ font_family: "Roboto", quantity_font_family: "Roboto" }])
		compare(Theme.font_family, "Roboto")
		compare(Theme.quantity_font_family, "Roboto")
	}

	function test_fontFamilyThatDoesNotCoverTheLanguageIsNotUsed() {
		ignoreWarning(/Branding font family "NoSuchBrandingFamily" does not cover language/)
		BrandingTestHelper.setThemeBranding([{ font_family: "NoSuchBrandingFamily" }])
		compare(Theme.font_family, "")
	}

	// Fontconfig will not call this font English unless it also has these Latin-1 letters.
	// Those letters are not enough for the other Latin languages. English has no further sample letters.
	function test_basicLatinFontDoesNotCoverLanguagesThatNeedMoreLetters() {
		verify(BrandingTestHelper.setBuiltInFontRegistered(true))
		verify(BrandingTestHelper.setAsciiFontRegistered(true))
		const codes = ["af", "cs", "da", "de", "es", "fr", "it", "nl", "pl", "pt", "ro", "sv", "tr"]
		for (const code of codes) {
			verify(!BrandingTestHelper.fontFamilyCovers("AsciiF", code), code)
		}
		verify(BrandingTestHelper.fontFamilyCovers("AsciiF", "en"))
		verify(BrandingTestHelper.fontFamilyCovers("Roboto", "de"))
		verify(BrandingTestHelper.fontFamilyCovers("Roboto", "fr"))
		verify(BrandingTestHelper.setAsciiFontRegistered(false))
	}

	function test_snapshotFromFile() {
		const result = BrandingTestHelper.loadBrandingFile("valid")
		verify(result.valid)
		compare(result.pluginName, "TestPlugin")
		compare(Object.keys(result.data).sort(), ["color_brand", "splash_logo_icon"])
		compare(result.data.color_brand.toString(), "#003366")
		compare(result.data.splash_logo_icon, "qrc:/branding-test/valid/images/icon.svg")
	}

	// The app loads custom branding plugins before any QML file has imported QtQuick, and the colors
	// in the Branding file must still be read then.
	function test_snapshotBeforeQtQuickImported() {
		const result = BrandingTestHelper.brandingLoadedBeforeQtQuick()
		verify(result.valid)
		compare(Object.keys(result.data).sort(), ["color_brand", "splash_logo_icon"])
		compare(result.data.color_brand.toString(), "#003366")
	}

	Image {
		id: exampleLogo
		sourceSize: Qt.size(285, 54)
	}

	// examples/BrandingExample loads without warnings, and gives the colors that its README describes.
	function test_brandingExample() {
		failOnWarning(/./)
		const result = BrandingTestHelper.loadBrandingFile("BrandingExample")
		verify(result.valid)
		BrandingTestHelper.setThemeBranding([Object.assign({ pluginName: result.pluginName }, result.data)])

		// Theme color: [Dark, Light]
		const expected = {
			color_background_primary: ["#1a1a1a", "#adadad"],
			color_background_secondary: ["#2c2c2c", "#a5a5a5"],
			color_page_background: ["#1a1a1a", "#9b9b9b"],
			color_font_primary: ["#ffffff", "#1a1a1a"],
			color_font_secondary: ["#969591", "#4c4b4a"],
			color_brand: ["#f28c28", "#f28c28"],
			color_button_off_background: ["#b26a24", "#dd9650"],  // dimmed brand; already readable, so not adjusted
			color_darkBrand: ["#5b3c1e", "#c2a385"],  // dark(color_brand)
			color_button_down_text: ["#1a1a1a", "#1a1a1a"],  // the label on a brand fill
			color_warning: ["#f2c200", "#f2c200"],
			color_success: ["#67b03f", "#67b03f"],
			color_critical: ["#f35c58", "#f35c58"],
		}
		const names = Object.keys(expected)
		compare(names.map(name => Theme[name].toString()), names.map(name => expected[name][0]))
		Theme.colorScheme = Theme.Light
		compare(names.map(name => Theme[name].toString()), names.map(name => expected[name][1]))
		// The label on a warning fill.
		compare(Theme.color_demoModeIndicator_foreground.toString(), "#1a1a1a")

		verify(Theme.splash_logo_icon_preserve_colors)
		verify(!Theme.splash_logo_text_preserve_colors)
		for (const logo of [Theme.splash_logo_icon, Theme.splash_logo_text]) {
			exampleLogo.source = logo
			tryCompare(exampleLogo, "status", Image.Ready)
		}
		compare(exampleLogo.source.toString(), "qrc:/branding-test/BrandingExample/wordmark.svg")
		compare(Theme.splash_gauge_animation.toString(), "qrc:/branding-test/BrandingExample/splash_gauge.gif")
		compare(Theme.splash_gauge_animation_light.toString(), "")
	}

	// examples/BrandingMinimalExample changes the brand color and nothing else.
	function test_brandingMinimalExample() {
		failOnWarning(/./)
		const result = BrandingTestHelper.loadBrandingFile("BrandingMinimalExample")
		verify(result.valid)
		compare(Object.keys(result.data), ["color_brand"])
		BrandingTestHelper.setThemeBranding([Object.assign({ pluginName: result.pluginName }, result.data)])
		compare(themeBrandingColors(), Object.assign({}, builtInDark, { color_brand: "#f28c28" }))
		Theme.colorScheme = Theme.Light
		compare(themeBrandingColors(), Object.assign({}, builtInLight, { color_brand: "#f28c28" }))
	}

	function test_disallowedImportWarns() {
		ignoreWarning(/imports Victron\.VenusOS - only Victron\.Branding, QtQml and QtQuick are supported/)
		const result = BrandingTestHelper.loadBrandingFile("import")
		verify(result.valid)
	}

	function test_invalidBrandingFile_data() {
		return [
			{ tag: "child object", warning: /Cannot load branding for plugin TestPlugin : / },
			{ tag: "not a Branding", warning: /does not declare a Branding object/ },
			{ tag: "syntax error", warning: /Cannot load branding for plugin TestPlugin : / },
		]
	}

	function test_invalidBrandingFile(data) {
		ignoreWarning(data.warning)
		const result = BrandingTestHelper.loadBrandingFile(data.tag.replace(/ /g, "_"))
		verify(!result.valid)
	}

	function test_requiredBrandingVersion_data() {
		const parts = BrandingTestHelper.brandingModuleVersion().split(".").map(Number)
		const major = parts[0]
		const minor = parts[1]
		return [
			{ tag: "missing", plugin: {}, problem: "" },
			{ tag: "this version", plugin: { requiredBrandingVersion: major + "." + minor }, problem: "" },
			{ tag: "first minor", plugin: { requiredBrandingVersion: major + ".0" }, problem: "" },
			{ tag: "newer minor", plugin: { requiredBrandingVersion: major + "." + (minor + 1) },
				problem: "it needs Victron.Branding " + major + "." + (minor + 1) + ", but this GUI only has " + major + "." + minor },
			{ tag: "newer major", plugin: { requiredBrandingVersion: (major + 1) + ".0" },
				problem: "it needs Victron.Branding " + (major + 1) + ".0, but this GUI has " + major + "." + minor },
			{ tag: "older major", plugin: { requiredBrandingVersion: (major - 1) + ".0" },
				problem: "it needs Victron.Branding " + (major - 1) + ".0, but this GUI has " + major + "." + minor },
			{ tag: "no minor", plugin: { requiredBrandingVersion: "" + major }, problem: "requiredBrandingVersion is not a \"major.minor\" string" },
			{ tag: "patch number", plugin: { requiredBrandingVersion: major + ".0.0" }, problem: "requiredBrandingVersion is not a \"major.minor\" string" },
			{ tag: "spaces", plugin: { requiredBrandingVersion: " " + major + ".0" }, problem: "requiredBrandingVersion is not a \"major.minor\" string" },
			{ tag: "number", plugin: { requiredBrandingVersion: major }, problem: "requiredBrandingVersion is not a \"major.minor\" string" },
			{ tag: "null", plugin: { requiredBrandingVersion: null }, problem: "requiredBrandingVersion is not a \"major.minor\" string" },
		]
	}

	function test_requiredBrandingVersion(data) {
		compare(BrandingTestHelper.checkRequiredBrandingVersion(JSON.stringify(data.plugin)), data.problem)
	}

	function test_unsupportedBrandingVersionDropsOnlyTheBrandingIntegration() {
		// GuiPluginLoader.PluginSettingsPage and GuiPluginLoader.Branding. The enum values are not
		// used directly, as that would create the GuiPluginLoader singleton.
		const settingsPageType = 1
		const brandingType = 6
		const major = Number(BrandingTestHelper.brandingModuleVersion().split(".")[0])
		const plugin = {
			integrations: [
				{ type: settingsPageType, url: "qrc:/TestPlugin/SettingsPage.qml" },
				{ type: brandingType, url: "qrc:/TestPlugin/Branding.qml" },
			]
		}
		compare(BrandingTestHelper.integrationTypes(JSON.stringify(plugin)), [settingsPageType, brandingType])

		plugin.requiredBrandingVersion = (major + 1) + ".0"
		ignoreWarning(/^Ignoring the branding integration in plugin TestPlugin - it needs Victron\.Branding /)
		compare(BrandingTestHelper.integrationTypes(JSON.stringify(plugin)), [settingsPageType])
	}

	function test_colorThatIsNotOpaqueIsIgnored() {
		ignoreWarning(/Ignoring branding color "color_success" in plugin "TestPlugin" : it must be opaque/)
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot(
			{ color_brand: "#003366", color_success: "#80ff0000" }, pluginBrandingFileUrl)
		compare(Object.keys(result.data), ["color_brand"])
	}

	function test_backgroundFactorRangeAndRounding_data() {
		return [
			{ tag: "rounded", value: 1.1204, expected: 1.12 },
			{ tag: "smallest", value: 0.0006, expected: 0.001 },
			{ tag: "largest", value: 2, expected: 2 },
			{ tag: "zero", value: 0 },
			{ tag: "rounds to zero", value: 0.0004 },
			{ tag: "negative", value: -1 },
			{ tag: "too large", value: 2.0001 },
		]
	}

	function test_backgroundFactorRangeAndRounding(data) {
		if (data.expected === undefined) {
			ignoreWarning(/Ignoring branding light_mode_background_factor .* in plugin "TestPlugin" : it must be more than 0 and at most 2/)
		}
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot(
			{ light_mode_background_factor: data.value }, pluginBrandingFileUrl)
		compare(result.data.light_mode_background_factor, data.expected)
	}

	function test_logoUrlsAreResolvedAgainstTheBrandingFile() {
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot(
			{ splash_logo_icon: "images/icon.svg", splash_logo_text: "qrc:/other/text.svg" }, pluginBrandingFileUrl)
		compare(result.data.splash_logo_icon, "qrc:/TestPlugin/images/icon.svg")
		compare(result.data.splash_logo_text, "qrc:/other/text.svg")
	}

	function test_gaugeAnimationUrlsAreResolvedAgainstTheBrandingFile() {
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot({
			splash_gauge_animation: "anim/gauge.gif",
			splash_gauge_animation_light: "qrc:/other/gauge.gif"
		}, pluginBrandingFileUrl)
		compare(result.data.splash_gauge_animation, "qrc:/TestPlugin/anim/gauge.gif")
		compare(result.data.splash_gauge_animation_light, "qrc:/other/gauge.gif")
	}

	function test_fontFilesAreResolvedAndRegistered() {
		ignoreWarning(/Cannot register branding font QUrl\("qrc:\/fonts\/Missing\.ttf"\) in plugin "TestPlugin"/)
		// The built-in font is in the test executable's resources, next to this Branding file URL.
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot(
			{ font_files: ["Roboto-Regular.ttf", "Missing.ttf"] }, "qrc:/fonts/Branding.qml")
		compare(result.fontCount, 1)
		compare(result.data.font_files, ["qrc:/fonts/Roboto-Regular.ttf"])
	}

	// A family that another registration already installed is not enough: this plugin must
	// provide the file. The whole custom branding integration is ignored, not only the family.
	function test_fontFamilyFromAnotherRegistrationIsRejected() {
		verify(BrandingTestHelper.setBrandFontRegistered(true))
		ignoreWarning(/Ignoring branding in plugin "TestPlugin" : font family "BrandF" is not provided by a font file in this plugin/)
		ignoreWarning(/Ignoring branding in plugin "TestPlugin" : font family "NoSuchQuantityFamily" is not provided by a font file in this plugin/)
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot(
			{ color_brand: "#003366", font_family: "BrandF", quantity_font_family: "NoSuchQuantityFamily" },
			pluginBrandingFileUrl)
		verify(BrandingTestHelper.setBrandFontRegistered(false))
		compare(result.valid, false)
		compare(result.fontCount, 0)
	}

	// Naming a font that is only installed on the device, without listing its file, is the same error.
	function test_fontFamilyInstalledOnTheDeviceIsRejected() {
		ignoreWarning(/Ignoring branding in plugin "TestPlugin" : font family "Roboto" is not provided by a font file in this plugin/)
		ignoreWarning(/Ignoring branding in plugin "TestPlugin" : font family "roboto" is not provided by a font file in this plugin/)
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot(
			{ font_family: "Roboto", quantity_font_family: "roboto" }, pluginBrandingFileUrl)
		compare(result.valid, false)
		compare(result.fontCount, 0)
	}

	// The file this plugin lists provides Roboto. The stored name is the one the file registered.
	function test_fontFamilyFromThisPluginsFileIsKept() {
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot({
			font_files: ["Roboto-Regular.ttf"],
			font_family: "roboto",
			quantity_font_family: "Roboto",
		}, "qrc:/fonts/Branding.qml")
		compare(result.valid, true)
		compare(result.fontCount, 1)
		compare(result.data.font_family, "Roboto")
		compare(result.data.quantity_font_family, "Roboto")
		compare(result.data.font_files, ["qrc:/fonts/Roboto-Regular.ttf"])
	}

	// One family that this plugin's file does not provide rejects the custom branding, and unregisters the file.
	function test_quantityFontFamilyNotInThisPluginsFileIsRejected() {
		ignoreWarning(/Ignoring branding in plugin "TestPlugin" : font family "NoSuchQuantityFamily" is not provided by a font file in this plugin/)
		const result = BrandingTestHelper.checkAndResolveBrandingSnapshot({
			font_files: ["Roboto-Regular.ttf"],
			font_family: "Roboto",
			quantity_font_family: "NoSuchQuantityFamily",
		}, "qrc:/fonts/Branding.qml")
		compare(result.valid, false)
		compare(result.fontCount, 0)
	}

	// The key navigation highlight art is #72b84c. Tinting it with its own color keeps its transparency, and
	// changes the color of anti-aliased edge pixels by at most 1, from rounding. The larger size is
	// the art at a device pixel ratio of 1.5.
	function test_tintedImageWithItsOwnColor_data() {
		return [
			{ tag: "1x", width: 144, height: 65 },
			{ tag: "1.5x", width: 216, height: 98 },
		]
	}

	function test_tintedImageWithItsOwnColor(data) {
		const result = BrandingTestHelper.compareTintedImage("#72b84c", "images/key_navigation_highlight.svg",
				data.width, data.height)
		verify(result.valid)
		verify(result.visiblePixels > 0)
		compare(result.alphaDifferences, 0)
		verify(result.maxDifferenceFromOriginal <= 1, "max difference: " + result.maxDifferenceFromOriginal)
	}

	// Tinting keeps each pixel's transparency, and paints it in the tint color.
	function test_tintedImageWithAnotherColorKeepsTransparency() {
		const result = BrandingTestHelper.compareTintedImage("#f0962e", "images/key_navigation_highlight.svg",
				144, 65)
		verify(result.valid)
		verify(result.visiblePixels > 0)
		compare(result.alphaDifferences, 0)
		verify(result.maxDifferenceFromTint <= 1, "max difference: " + result.maxDifferenceFromTint)
	}

	function test_tintedImageSize_data() {
		return [
			{ tag: "not set", width: 0, height: 0, expectedWidth: 144, expectedHeight: 65 },
			{ tag: "width and height", width: 100, height: 100, expectedWidth: 100, expectedHeight: 100 },
			{ tag: "width only", width: 288, height: 0, expectedWidth: 288, expectedHeight: 130 },
			{ tag: "height only", width: 0, height: 130, expectedWidth: 288, expectedHeight: 130 },
		]
	}

	function test_tintedImageSize(data) {
		const result = BrandingTestHelper.tintedImage("72b84c/images/key_navigation_highlight.svg",
				data.width, data.height)
		verify(result.valid)
		compare(result.width, data.expectedWidth)
		compare(result.height, data.expectedHeight)
		compare(result.originalWidth, 144)
		compare(result.originalHeight, 65)
	}

	function test_tintedImageWithBadUrl_data() {
		return [
			{ tag: "no color", id: "images/key_navigation_highlight.svg", warning: /Tinted image: expected/ },
			{ tag: "not a color", id: "zzzzzz/images/key_navigation_highlight.svg", warning: /Tinted image: expected/ },
			{ tag: "no path", id: "72b84c/", warning: /Tinted image: expected/ },
			{ tag: "missing file", id: "72b84c/images/no_such_image.svg", warning: /Tinted image: cannot read/ },
		]
	}

	function test_tintedImageWithBadUrl(data) {
		ignoreWarning(data.warning)
		verify(!BrandingTestHelper.tintedImage(data.id, 0, 0).valid)
	}
}
