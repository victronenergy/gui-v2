/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

// Tests the quick access buttons in the status bar (QuickAccessView), with the TestQuickAccess
// plugin that tests/plugins compiles. The plugin adds three QuickAccessPane integrations: panes A
// and B have an active icon, and pane C does not. The TestCards plugin, which is also compiled
// there, adds switches cards, so that the Switches button has something to open.
//
// The view is created as the status bars create it, with the same model as MainView. Stand-ins
// for MainView and PageManager record which pane is open.
TestCase {
	id: root

	property var initialMainView
	property var initialPageManager
	property var initialDialogLayer
	property bool initialAllPagesLoaded
	property string initialPluginsJson
	property int initialScreenSize

	readonly property real buttonWidth: Theme.geometry_statusBar_button_height
	readonly property string pluginName: "TestQuickAccess"
	readonly property string moreIcon: "qrc:/images/icon_more_dots.svg"

	name: "QuickAccessPaneTest"
	when: windowShown
	// TestCase is invisible, so a child cannot take active focus. The key tests need that.
	visible: true
	width: 1100
	height: 900

	// Stands in for MainView: the properties that QuickAccessView uses.
	QtObject {
		id: mockMainView

		property bool cardsActive

		// Stands in for MainView.cardsLoader. Like it, show() loads the Controls and Switches
		// panes by source, and plugin panes by pluginUrl.
		readonly property QtObject cardsLoader: QtObject {
			property string source
			property string pluginUrl
			property var shownName
			property int showCount

			function show(name, url) {
				shownName = name
				if (name === "control" || name === "aux") {
					pluginUrl = ""
					source = String(url)
				} else {
					pluginUrl = String(url)
					source = ""
				}
				mockMainView.cardsActive = true
				++showCount
			}

			function hide() {
				mockMainView.cardsActive = false
			}
		}
	}

	QtObject {
		id: mockPageManager

		property int interactivity: VenusOS.PageManager_InteractionMode_Interactive
	}

	// The same model as MainView.cardsLoader.quickAccessModel.
	CombinedListModel {
		id: quickAccessModel

		firstModel: ListModel {
			ListElement { buttonId: "control"; url: "ControlCardsPage.qml"; icon: "qrc:/images/icon_controls_off_32.svg"; iconActive: "qrc:/images/icon_controls_on_32.svg" }
			ListElement { buttonId: "aux"; url: "AuxCardsPage.qml"; icon: "qrc:/images/icon_smartswitch_off_32.svg"; iconActive: "qrc:/images/icon_smartswitch_on_32.svg" }
		}
		secondModel: GuiPluginIntegrationModel {
			type: GuiPluginLoader.QuickAccessPane
		}
	}

	GuiPluginIntegrationModel {
		id: paneIntegrations

		type: GuiPluginLoader.QuickAccessPane
	}

	GuiPluginIntegrationModel {
		id: switchCards

		type: GuiPluginLoader.QuickAccessPaneCard
		cardType: GuiPluginLoader.SwitchesCard
	}

	Component {
		id: viewComponent

		QuickAccessView {
			model: quickAccessModel
		}
	}

	DialogLayer {
		id: dialogLayer
	}

	Component {
		id: installerDialogComponent

		InstallerDialog {}
	}

	function initTestCase() {
		root.initialMainView = Global.mainView
		root.initialPageManager = Global.pageManager
		root.initialDialogLayer = Global.dialogLayer
		root.initialAllPagesLoaded = Global.allPagesLoaded
		root.initialScreenSize = Theme.screenSize
		Global.mainView = mockMainView
		Global.pageManager = mockPageManager
		Global.dialogLayer = dialogLayer
		// The plugin buttons are only shown once the pages are loaded.
		Global.allPagesLoaded = true

		tryVerify(function() { return Services.ready }, 20000)

		root.initialPluginsJson = GuiPluginLoader.pluginsJson
		compare(paneIntegrations.count, 3, "The TestQuickAccess plugin, which tests/plugins compiles, was not loaded")
		verify(switchCards.count > 0, "The TestCards plugin, which tests/plugins compiles, was not loaded")
		// Without the TestCards plugin, the Switches button must have nothing to open.
		compare(Services.ioChannels.groups.count, 0)
	}

	function cleanupTestCase() {
		Global.mainView = root.initialMainView
		Global.pageManager = root.initialPageManager
		Global.dialogLayer = root.initialDialogLayer
		Global.allPagesLoaded = root.initialAllPagesLoaded
		Theme.screenSize = root.initialScreenSize
	}

	function init() {
		mockMainView.cardsActive = false
		mockMainView.cardsLoader.source = ""
		mockMainView.cardsLoader.pluginUrl = ""
		mockMainView.cardsLoader.shownName = undefined
		mockMainView.cardsLoader.showCount = 0
		mockPageManager.interactivity = VenusOS.PageManager_InteractionMode_Interactive
		Global.keyNavigationEnabled = false
	}

	function cleanup() {
		Global.keyNavigationEnabled = false
		// Clear the layer's reference first. Changing the screen size also destroys the open dialog.
		if (dialogLayer.currentDialog) {
			const dialog = dialogLayer.currentDialog
			dialogLayer.currentDialog = null
			dialog.destroy()
		}
		Theme.screenSize = root.initialScreenSize
		if (GuiPluginLoader.pluginsJson !== root.initialPluginsJson) {
			GuiPluginLoader.pluginsJson = root.initialPluginsJson
		}
		tryCompare(paneIntegrations, "count", 3)
		tryCompare(GuiPluginLoader.installer, "active", false)
	}

	// Loads the plugins with only the given panes ("PaneA", "PaneB", "PaneC") of the
	// TestQuickAccess plugin, and the TestCards plugin only if withSwitchCards is true.
	function usePlugins(paneNames, withSwitchCards) {
		let plugins = JSON.parse(root.initialPluginsJson)
		const plugin = plugins.find(p => p.name === root.pluginName)
		plugin.integrations = plugin.integrations.filter(
				integration => paneNames.some(name => integration.url.endsWith("_" + name + ".qml")))
		// A plugin without integrations is not loaded, with a warning, so leave it out.
		if (plugin.integrations.length === 0) {
			plugins = plugins.filter(p => p !== plugin)
		}
		if (!withSwitchCards) {
			plugins = plugins.filter(p => p.name !== "TestCards")
		}
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
		tryCompare(paneIntegrations, "count", paneNames.length)
		tryCompare(switchCards, "count", withSwitchCards ? 2 : 0)
	}

	// The properties that StatusBar_Landscape and StatusBar_Portrait give the view. In landscape,
	// the status bar gives the view a width, and the buttons that do not fit are in the popup. The
	// width here leaves room for more buttons than the tests have.
	function viewProperties(layout) {
		if (layout === "landscape") {
			const firstLeftInset = Theme.geometry_statusBar_horizontalMargin
			const lastRightInset = Theme.geometry_statusBar_spacing
			return {
				width: firstLeftInset + lastRightInset + 8 * root.buttonWidth,
				firstLeftInset: firstLeftInset,
				lastRightInset: lastRightInset,
			}
		}
		return {
			width: 800,
			widthForButtons: 800,
			maximumVisibleButtonCount: 3,
			collapseHiddenButtons: true,
			firstLeftInset: Theme.geometry_statusBar_spacing / 2,
			lastRightInset: 0,
			buttonInset: Theme.geometry_statusBar_spacing / 2,
		}
	}

	function createView(properties) {
		const view = createTemporaryObject(viewComponent, root, properties)
		verify(view !== null)
		waitForRowLayout(view)
		return view
	}

	// Waits until the row has placed its visible buttons side by side, from its left edge. A Row
	// places its children on its next polish, so a button that was just created or shown may not
	// be in place, and a click on it would go to another button.
	function waitForRowLayout(view) {
		tryVerify(function() {
			const buttons = []
			const installer = installerButton(view)
			if (installer && installer.visible) {
				buttons.push(installer)
			}
			buttons.push(...rowButtons(view).filter(b => b.visible))
			// The overflow button is in a Loader, which the row places.
			buttons.push(overflowButton(view).parent)
			let x = 0
			for (const button of buttons) {
				if (Math.abs(button.x - x) > 0.5) {
					return false
				}
				x += button.width
			}
			return true
		}, 5000, "The row did not place its buttons")
	}

	function installerButton(view) {
		const row = buttonRow(view)
		for (let i = 0; i < row.children.length; ++i) {
			const child = row.children[i]
			if (child instanceof StatusBarButton && child.index === -1) {
				return child
			}
		}
		return null
	}

	function buttonRow(view) {
		return view.children.find(child => child instanceof Row)
	}

	// The buttons in the row, in order, not including the overflow button.
	function rowButtons(view) {
		const row = buttonRow(view)
		const buttons = []
		for (let i = 0; i < row.children.length; ++i) {
			const child = row.children[i]
			if (child instanceof StatusBarButton && child.row !== undefined) {
				buttons.push(child)
			}
		}
		return buttons.sort((a, b) => a.index - b.index)
	}

	function overflowButton(view) {
		const loader = buttonRow(view).children.find(child => child instanceof Loader)
		return loader.item
	}

	function popup(view) {
		const loader = view.children.find(child => child instanceof Loader)
		return loader.item
	}

	// The popup's buttons, which only exist while it is loaded.
	function popupButtons(view) {
		return view._popupButtons
	}

	function popupOpened(view) {
		return popup(view)?.opened ?? false
	}

	function openPopup(view) {
		mouseClick(overflowButton(view))
		tryVerify(function() { return popupOpened(view) }, 5000, "The popup did not open")
	}

	function closePopup(view) {
		mouseClick(overflowButton(view))
		tryVerify(function() { return !popupOpened(view) }, 5000, "The popup did not close")
	}

	// "control", "aux", or the name of the plugin pane, e.g. "PaneA".
	function buttonName(button) {
		return button.row.buttonId ?? String(button.row.url).replace(/^.*_(\w+)\.qml$/, "$1")
	}

	function findButton(buttons, name) {
		const button = buttons.find(b => buttonName(b) === name) ?? null
		verify(button !== null, "Cannot find the %1 button".arg(name))
		return button
	}

	function rowNames(view) {
		return rowButtons(view).map(buttonName)
	}

	function popupNames(view) {
		return popupButtons(view).map(buttonName)
	}

	function shownRowNames(view) {
		return rowButtons(view).filter(b => b.shown).map(buttonName)
	}

	// The icons of the button with the given name, when its pane is closed and open, from the
	// quick access model and the compiled plugin.
	function expectedIcons(name) {
		if (name === "control") {
			return [ "qrc:/images/icon_controls_off_32.svg", "qrc:/images/icon_controls_on_32.svg" ]
		} else if (name === "aux") {
			return [ "qrc:/images/icon_smartswitch_off_32.svg", "qrc:/images/icon_smartswitch_on_32.svg" ]
		}
		const plugin = JSON.parse(root.initialPluginsJson).find(p => p.name === root.pluginName)
		const integration = plugin.integrations.find(i => i.url.endsWith("_" + name + ".qml"))
		// Without an active icon, the button keeps its icon while its pane is open.
		return [ integration.icon, integration.iconActive ?? integration.icon ]
	}

	function test_buttons_data() {
		return [
			{ tag: "landscape, three panes", layout: "landscape", panes: [ "PaneA", "PaneB", "PaneC" ],
				row: [ "control", "aux", "PaneA", "PaneB", "PaneC" ], popup: [] },
			{ tag: "landscape, no panes", layout: "landscape", panes: [],
				row: [ "control", "aux" ], popup: [] },
			{ tag: "portrait, one pane", layout: "portrait", panes: [ "PaneA" ],
				row: [ "control", "aux", "PaneA" ], popup: [] },
			// Portrait shows three buttons. With more, the third and later are in the popup.
			{ tag: "portrait, two panes", layout: "portrait", panes: [ "PaneA", "PaneB" ],
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB" ] },
			{ tag: "portrait, three panes", layout: "portrait", panes: [ "PaneA", "PaneB", "PaneC" ],
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB", "PaneC" ] },
			{ tag: "portrait, no panes", layout: "portrait", panes: [],
				row: [ "control", "aux" ], popup: [] },
		]
	}

	// The built-in Controls and Switches buttons come first, then a button for each QuickAccessPane
	// integration, in the row or in the overflow popup.
	function test_buttons(data) {
		usePlugins(data.panes, true)
		const view = createView(viewProperties(data.layout))

		compare(rowNames(view), data.row)
		compare(shownRowNames(view), data.row)
		verify(!popupOpened(view))
		for (const button of rowButtons(view)) {
			const name = buttonName(button)
			compare(String(button.icon.source), expectedIcons(name)[0], "Icon of the %1 button".arg(name))
		}

		openPopup(view)
		compare(popupNames(view), data.popup)
		for (const button of popupButtons(view)) {
			const name = buttonName(button)
			compare(String(button.icon.source), expectedIcons(name)[0], "Icon of the %1 button".arg(name))
		}
		closePopup(view)
	}

	function test_openAndClosePane_data() {
		const rows = []
		for (const layout of [ "landscape", "portrait" ]) {
			for (const name of [ "control", "aux", "PaneA", "PaneC" ]) {
				rows.push({ tag: "%1, %2".arg(layout).arg(name), layout: layout, name: name })
			}
		}
		return rows
	}

	// A button opens its pane, by url, with the plugin's name for a plugin pane. While the pane is
	// open, the button shows its active icon, and the other buttons are hidden. In landscape,
	// hidden buttons keep their space, so the button does not move. In portrait, hidden buttons
	// take no space. Clicking the button again closes the pane.
	function test_openAndClosePane(data) {
		// One pane, so that portrait shows its button in the row.
		const isPlugin = data.name.startsWith("Pane")
		usePlugins([ isPlugin ? data.name : "PaneA" ], true)
		const view = createView(viewProperties(data.layout))
		const landscape = data.layout === "landscape"
		const loader = mockMainView.cardsLoader

		const button = findButton(rowButtons(view), data.name)
		const closedX = button.x
		const others = rowButtons(view).filter(b => b !== button)
		verify(others.length > 0)

		mouseClick(button)
		compare(loader.showCount, 1)
		compare(loader.shownName, isPlugin ? root.pluginName : data.name)
		compare(isPlugin ? loader.pluginUrl : loader.source, String(button.row.url))
		verify(button.paneOpened)
		verify(button.shown)
		verify(button.enabled)
		compare(String(button.icon.source), expectedIcons(data.name)[1])

		for (const other of others) {
			const name = buttonName(other)
			verify(!other.shown, "%1 is shown while %2 is open".arg(name).arg(data.name))
			verify(!other.enabled, "%1 is enabled while %2 is open".arg(name).arg(data.name))
			compare(other.visible, landscape, "Whether %1 keeps its space".arg(name))
		}
		if (landscape) {
			compare(button.x, closedX)
		}

		mouseClick(button)
		compare(loader.showCount, 1)
		verify(!mockMainView.cardsActive)
		verify(!button.paneOpened)
		compare(String(button.icon.source), expectedIcons(data.name)[0])
		compare(shownRowNames(view), rowNames(view))
		tryCompare(button, "x", closedX)
	}

	function test_noSwitches_data() {
		return [
			{ tag: "landscape", layout: "landscape" },
			{ tag: "portrait", layout: "portrait" },
		]
	}

	// Without switches, the Switches button is not shown, and takes no space, in either layout.
	// If the switches go away while its pane is open, it stays, so that the pane can be closed.
	function test_noSwitches(data) {
		usePlugins([ "PaneA" ], false)
		const view = createView(viewProperties(data.layout))

		// When the model changes, the row may create its buttons again, so find them again then.
		let aux = findButton(rowButtons(view), "aux")
		let control = findButton(rowButtons(view), "control")
		const pane = findButton(rowButtons(view), "PaneA")
		verify(!aux.shown)
		verify(!aux.visible)
		compare(shownRowNames(view), [ "control", "PaneA" ])
		compare(pane.x, control.x + control.width)

		// The switches come back.
		usePlugins([ "PaneA" ], true)
		tryVerify(function() {
			aux = rowButtons(view).find(b => buttonName(b) === "aux")
			return aux?.shown && aux?.visible
		})
		compare(shownRowNames(view), [ "control", "aux", "PaneA" ])
		// The row places the button on its next polish, so wait for that before clicking it.
		waitForRowLayout(view)
		control = findButton(rowButtons(view), "control")
		compare(aux.x, control.x + control.width)

		// They go away while the Switches pane is open.
		mouseClick(aux)
		verify(aux.paneOpened)
		usePlugins([ "PaneA" ], false)
		aux = findButton(rowButtons(view), "aux")
		verify(aux.paneOpened)
		verify(aux.shown)
		verify(aux.visible)
		verify(aux.enabled)

		mouseClick(aux)
		verify(!mockMainView.cardsActive)
		tryVerify(function() { return !aux.visible })
		compare(shownRowNames(view), [ "control", "PaneA" ])
	}

	function test_width_data() {
		// The row has as many buttons as fit in the view's width, less one for the overflow
		// button if any do not fit. Each button is buttonWidth wide, as the insets are 0.
		return [
			{ tag: "all fit", buttons: 5,
				row: [ "control", "aux", "PaneA", "PaneB", "PaneC" ], popup: [] },
			{ tag: "two move", buttons: 4.5,
				row: [ "control", "aux", "PaneA" ], popup: [ "PaneB", "PaneC" ] },
			{ tag: "all plugin buttons move", buttons: 3.5,
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB", "PaneC" ] },
		]
	}

	// In landscape, buttons that do not fit in the view's width move into the overflow popup, along
	// with the buttons after them, and come back when the view is wide enough.
	function test_width(data) {
		usePlugins([ "PaneA", "PaneB", "PaneC" ], true)
		const view = createView({ width: 8 * root.buttonWidth })
		const all = [ "control", "aux", "PaneA", "PaneB", "PaneC" ]
		compare(rowNames(view), all)

		view.width = data.buttons * root.buttonWidth
		compare(rowNames(view), data.row)
		openPopup(view)
		compare(popupNames(view), data.popup)
		closePopup(view)

		view.width = 8 * root.buttonWidth
		compare(rowNames(view), all)
	}

	// Clicking the overflow button opens the popup, and clicking it again closes it. Clicking a
	// button in the popup opens its pane and closes the popup. While that pane is open, the
	// overflow button shows the pane's active icon, and clicking it closes the pane.
	function test_overflowPopup() {
		usePlugins([ "PaneA", "PaneB" ], true)
		const view = createView(viewProperties("portrait"))
		const overflow = overflowButton(view)
		const loader = mockMainView.cardsLoader
		verify(overflow.visible)
		compare(String(overflow.icon.source), root.moreIcon)

		openPopup(view)
		closePopup(view)

		openPopup(view)
		const paneB = findButton(popupButtons(view), "PaneB")
		mouseClick(paneB)
		compare(loader.showCount, 1)
		compare(loader.shownName, root.pluginName)
		compare(loader.pluginUrl, String(paneB.row.url))
		tryVerify(function() { return !popupOpened(view) })

		verify(paneB.paneOpened)
		verify(overflow.visible)
		verify(overflow.enabled)
		compare(String(overflow.icon.source), expectedIcons("PaneB")[1])
		compare(shownRowNames(view), [])

		mouseClick(overflow)
		verify(!mockMainView.cardsActive)
		verify(!popupOpened(view))
		compare(String(overflow.icon.source), root.moreIcon)
		compare(shownRowNames(view), [ "control", "aux" ])
	}

	// The popup closes when a pane opens, e.g. from elsewhere in the UI.
	function test_overflowPopupClosesWhenPaneOpens() {
		usePlugins([ "PaneA", "PaneB" ], true)
		const view = createView(viewProperties("portrait"))

		openPopup(view)
		mockMainView.cardsLoader.show("control", "ControlCardsPage.qml")
		tryVerify(function() { return !popupOpened(view) })
	}

	function test_rowKeyNavigation_data() {
		return [
			{ tag: "with switches", switches: true, names: [ "control", "aux", "PaneA", "PaneB", "PaneC" ] },
			{ tag: "no switches", switches: false, names: [ "control", "PaneA", "PaneB", "PaneC" ] },
		]
	}

	// Right and left move between the shown buttons of the row.
	function test_rowKeyNavigation(data) {
		usePlugins([ "PaneA", "PaneB", "PaneC" ], data.switches)
		Global.keyNavigationEnabled = true
		const view = createView(viewProperties("landscape"))
		const buttons = data.names.map(name => findButton(rowButtons(view), name))
		compare(view.focusableButtons.map(buttonName), data.names)
		compare(view.firstFocusableButton, buttons[0])
		compare(view.lastFocusableButton, buttons[buttons.length - 1])

		buttons[0].forceActiveFocus()
		for (let i = 1; i < buttons.length; ++i) {
			keyClick(Qt.Key_Right)
			tryVerify(function() { return buttons[i].activeFocus }, 5000, "Focus did not move to " + data.names[i])
		}
		for (let i = buttons.length - 2; i >= 0; --i) {
			keyClick(Qt.Key_Left)
			tryVerify(function() { return buttons[i].activeFocus }, 5000, "Focus did not move to " + data.names[i])
		}
	}

	// A QuickAccessPane integration without an icon is left out, with a warning. The plugin's
	// other panes are kept.
	function test_integrationWithoutIcon() {
		const plugins = JSON.parse(root.initialPluginsJson)
		plugins.find(p => p.name === root.pluginName).integrations.push({
			type: GuiPluginLoader.QuickAccessPane,
			url: "qrc:/TestQuickAccess/TestQuickAccess_PaneA.qml",
		})
		ignoreWarning(/^Ignoring invalid integration at index 3 in plugin TestQuickAccess .*- missing icon$/)
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
		compare(paneIntegrations.count, 3)
	}

	// Loads the plugins and a TestInstaller plugin, whose only integration is the Installer.qml
	// file in the given directory of this test's resource. A plugin with an Installer integration
	// may also have a Branding integration, but no other, so the TestQuickAccess plugin cannot have
	// it. The loader ignores a plugin without a valid resource, so TestInstaller has a copy of the
	// TestQuickAccess plugin's resource.
	function loadInstaller(directory) {
		const plugins = JSON.parse(root.initialPluginsJson)
		plugins.push({
			name: "TestInstaller",
			version: "1.0",
			resource: plugins.find(p => p.name === root.pluginName).resource,
			integrations: [{
				type: GuiPluginLoader.Installer,
				url: "qrc:/quickaccess-test/" + directory + "/Installer.qml"
			}]
		})
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
		tryVerify(function() { return GuiPluginLoader.installer.active })
	}

	function findNamed(item, objectName) {
		if (!item) {
			return null
		}
		if (item.objectName === objectName) {
			return item
		}
		const kids = item.children
		for (let i = 0; i < kids.length; ++i) {
			const found = findNamed(kids[i], objectName)
			if (found) {
				return found
			}
		}
		return null
	}

	// The Installer button is not a row of the quick access model, and a press does not open a pane.
	function test_installerButtonIsNotAQuickAccessRow() {
		// Unit tests do not register the QZXing image provider. Qt lowercases the provider id in the warning.
		ignoreWarning(/Invalid image provider: image:\/\/qzxing\//)
		loadInstaller("full")
		const view = createView(viewProperties("landscape"))
		const installer = installerButton(view)
		verify(installer.visible)
		verify(installer.row === undefined)
		compare(rowNames(view)[0], "control")
		verify(installer.x < findButton(rowButtons(view), "control").x)
		compare(mockMainView.cardsLoader.showCount, 0)

		mouseClick(installer)
		compare(mockMainView.cardsLoader.showCount, 0)
		tryVerify(function() { return dialogLayer.currentDialog !== null }, 5000, "The dialog did not open")
		compare(dialogLayer.currentDialog.companyTitle, "Installer Co")
	}

	function test_installerIcon_data() {
		return [
			{ tag: "five inch wordmark", screen: Theme.FiveInch, directory: "full", wordmark: true },
			{ tag: "seven inch wordmark", screen: Theme.SevenInch, directory: "full", wordmark: true },
			{ tag: "portrait square", screen: Theme.Portrait, directory: "full", wordmark: false },
			{ tag: "five inch without wordmark", screen: Theme.FiveInch, directory: "minimal", wordmark: false },
		]
	}

	function test_installerIcon(data) {
		Theme.screenSize = data.screen
		loadInstaller(data.directory)
		const view = createView(viewProperties(data.screen === Theme.Portrait ? "portrait" : "landscape"))
		const installer = installerButton(view)
		const prefix = "qrc:/quickaccess-test/" + data.directory + "/"
		compare(String(installer.icon.source), prefix + (data.wordmark ? "wordmark.svg" : "square.svg"))
		compare(installer.color, Theme.color_font_primary)
		if (data.wordmark) {
			compare(installer.icon.width, 128)
			compare(installer.icon.height, 32)
			compare(installer.width, 128 + installer.leftInset + installer.rightInset)
		} else {
			compare(installer.icon.width, 0)
		}
	}

	// The Installer button stays in the row. Buttons that no longer fit move into More.
	function test_installerButtonIsNotInMore() {
		Theme.screenSize = Theme.FiveInch
		loadInstaller("full")
		const view = createView({
			width: 800,
			firstLeftInset: 0,
			lastRightInset: 0,
		})
		const installer = installerButton(view)
		verify(installer.visible)
		view.width = installer.width + root.buttonWidth
		waitForRowLayout(view)
		compare(rowButtons(view).filter(b => b.visible).length, 0)
		openPopup(view)
		verify(popupNames(view).length > 0)
		verify(popupButtons(view).indexOf(installer) === -1)
	}

	function test_installerDialogOmitsEmptyDetails() {
		loadInstaller("minimal")
		const dialog = createTemporaryObject(installerDialogComponent, root)
		verify(dialog !== null)
		dialog.open()
		compare(findNamed(dialog.contentItem, "companyTitle").text, "Minimal Co")
		verify(!findNamed(dialog.contentItem, "contactValue").visible)
		verify(!findNamed(dialog.contentItem, "phoneValue").visible)
		verify(!findNamed(dialog.contentItem, "emailValue").visible)
		verify(!findNamed(dialog.contentItem, "websiteValue").visible)
		verify(findNamed(dialog.contentItem, "websiteQr") === null)
		compare(dialog.websiteQrSource, "")
		compare(findNamed(dialog.contentItem, "installerLogo").color, Theme.color_font_primary)
	}

	function test_installerDialogQr_data() {
		return [
			{ tag: "landscape", screen: Theme.FiveInch, portrait: false },
			{ tag: "portrait", screen: Theme.Portrait, portrait: true },
		]
	}

	function test_installerDialogQr(data) {
		// Unit tests do not register the QZXing image provider. Qt lowercases the provider id in the warning.
		ignoreWarning(/Invalid image provider: image:\/\/qzxing\//)
		Theme.screenSize = data.screen
		loadInstaller("full")
		const dialog = createTemporaryObject(installerDialogComponent, root)
		dialog.open()
		let details = null
		let qr = null
		tryVerify(function() {
			details = findNamed(dialog.contentItem, "details")
			qr = findNamed(dialog.contentItem, "websiteQr")
			return details !== null && qr !== null && qr.visible
		}, 5000, "The QR code was not shown")
		compare(dialog.websiteQrSource, "image://QZXing/encode/https://example.com/path?q=1?correctionLevel=M&format=qrcode")
		const qrImage = findNamed(dialog.contentItem, "websiteQrImage")
		verify(qrImage.sourceSize.width > 0)
		verify(qrImage.sourceSize.height > 0)
		const detailsPos = details.mapToItem(dialog.contentItem, 0, 0)
		compare(detailsPos.x, Theme.geometry_modalDialog_content_horizontalMargin)
		const qrPos = qr.mapToItem(dialog.contentItem, 0, 0)
		if (data.portrait) {
			verify(qrPos.y >= detailsPos.y + details.height - 1)
		} else {
			verify(qrPos.x >= detailsPos.x + details.width - 1)
		}
	}

	function test_installerKeyNavigation_data() {
		return [
			{ tag: "landscape", layout: "landscape", screen: Theme.FiveInch },
			{ tag: "portrait", layout: "portrait", screen: Theme.Portrait },
		]
	}

	function test_installerKeyNavigation(data) {
		Theme.screenSize = data.screen
		Global.keyNavigationEnabled = true
		loadInstaller("minimal")
		const view = createView(viewProperties(data.layout))
		const installer = installerButton(view)
		compare(view.firstFocusableButton, installer)

		installer.forceActiveFocus()
		keyClick(Qt.Key_Right)
		const control = findButton(rowButtons(view), "control")
		tryVerify(function() { return control.activeFocus }, 5000, "Focus did not move to the Controls button")
		keyClick(Qt.Key_Left)
		tryVerify(function() { return installer.activeFocus }, 5000, "Focus did not move back to the Installer button")

		keyClick(Qt.Key_Space)
		tryVerify(function() { return dialogLayer.currentDialog !== null }, 5000, "The dialog did not open")
		const dialog = dialogLayer.currentDialog
		tryVerify(function() { return dialog.acceptButton.activeFocus }, 5000, "Close did not take focus")
		keyClick(Qt.Key_Space)
		tryVerify(function() { return !dialog.visible }, 5000, "Close did not dismiss the dialog")
	}
}
