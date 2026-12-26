/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

TestCase {
	id: root

	property var initialMainView
	property var initialPageManager
	property bool initialAllPagesLoaded
	property string initialPluginsJson

	readonly property real buttonWidth: Theme.geometry_statusBar_button_height
	readonly property string pluginName: "guiv2tests.TestQuickAccess"
	readonly property string moreIcon: "qrc:/images/icon_more_dots.svg"

	name: "QuickAccessPaneTest"
	when: windowShown
	// TestCase is invisible, so a child cannot take active focus. The key tests need that.
	visible: true
	width: 1100
	height: 900

	QtObject {
		id: mockMainView

		property bool cardsActive

		readonly property QtObject cardsLoader: QtObject {
			property string source
			property string pluginUrl
			property var shownName
			property int showCount

			// The same model as MainView.cardsLoader.quickAccessModel.
			readonly property CombinedListModel quickAccessModel: CombinedListModel {
				firstModel: ListModel {
					ListElement { buttonId: "control"; url: "ControlCardsPage.qml"; icon: "qrc:/images/icon_controls_off_32.svg"; iconActive: "qrc:/images/icon_controls_on_32.svg" }
					ListElement { buttonId: "aux"; url: "AuxCardsPage.qml"; icon: "qrc:/images/icon_smartswitch_off_32.svg"; iconActive: "qrc:/images/icon_smartswitch_on_32.svg" }
				}
				secondModel: GuiPluginIntegrationModel {
					type: GuiPluginLoader.QuickAccessPane
				}
			}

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

	// Stands in for the item that the status bar puts to the right of the view.
	Item {
		id: rightTarget

		y: root.height - height
		width: 10
		height: 10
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
			model: mockMainView.cardsLoader.quickAccessModel
		}
	}

	// The status bar has its own page stack, which is destroyed with it.
	Component {
		id: portraitStatusBarComponent

		Item {
			readonly property alias statusBar: statusBar

			StatusBar_Portrait {
				id: statusBar

				pageStack: pageStack
			}

			PageStack {
				id: pageStack
			}
		}
	}

	function initTestCase() {
		root.initialMainView = Global.mainView
		root.initialPageManager = Global.pageManager
		root.initialAllPagesLoaded = Global.allPagesLoaded
		Global.mainView = mockMainView
		Global.pageManager = mockPageManager
		// The Controls and plugin buttons are only shown once the pages are loaded.
		Global.allPagesLoaded = true

		tryVerify(function() { return Services.ready }, 20000)

		root.initialPluginsJson = GuiPluginLoader.pluginsJson
		compare(paneIntegrations.count, 3, "The guiv2tests.TestQuickAccess plugin, which tests/plugins compiles, was not loaded")
		verify(switchCards.count > 0, "The guiv2tests.TestCards plugin, which tests/plugins compiles, was not loaded")
		// Without the TestCards plugin, the Switches button must have nothing to open.
		compare(Services.ioChannels.groups.count, 0)
	}

	function cleanupTestCase() {
		Global.mainView = root.initialMainView
		Global.pageManager = root.initialPageManager
		Global.allPagesLoaded = root.initialAllPagesLoaded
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
		if (GuiPluginLoader.pluginsJson !== root.initialPluginsJson) {
			GuiPluginLoader.pluginsJson = root.initialPluginsJson
		}
		tryCompare(paneIntegrations, "count", 3)
	}

	// Loads the plugins with only the given panes ("PaneA", "PaneB", "PaneC") of the
	// guiv2tests.TestQuickAccess plugin, and the guiv2tests.TestCards plugin only if
	// withSwitchCards is true.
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
			plugins = plugins.filter(p => p.name !== "guiv2tests.TestCards")
		}
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
		tryCompare(paneIntegrations, "count", paneNames.length)
		tryCompare(switchCards, "count", withSwitchCards ? 2 : 0)
	}

	// The properties that StatusBar_Landscape and StatusBar_Portrait give the view. The landscape
	// width fits more buttons than the tests have. Portrait shows three buttons when they fit.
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
			visibleButtonCount: 3,
			collapseHiddenButtons: true,
			popupLayoutDirection: Qt.RightToLeft,
			firstLeftInset: Theme.geometry_statusBar_spacing / 2,
			lastRightInset: Theme.geometry_statusBar_horizontalMargin,
			buttonInset: Theme.geometry_statusBar_spacing / 2,
		}
	}

	function createView(properties) {
		const view = createTemporaryObject(viewComponent, root, properties)
		verify(view !== null)
		waitForRowLayout(view)
		return view
	}

	// A Row places its children on its next polish, and a click on a button that is not yet in
	// place would go to another button.
	function waitForRowLayout(view) {
		tryVerify(function() {
			const buttons = rowButtons(view).filter(b => b.visible)
			if (overflowLoader(view).visible) {
				buttons.push(overflowLoader(view))
			}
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

	function buttonRow(view) {
		return view.children.find(child => child instanceof Row)
	}

	// Not including the overflow button.
	function rowButtons(view) {
		const row = buttonRow(view)
		const buttons = []
		for (let i = 0; i < row.children.length; ++i) {
			const child = row.children[i]
			if (child instanceof StatusBarButton && child.pane !== undefined) {
				buttons.push(child)
			}
		}
		return buttons.sort((a, b) => a.index - b.index)
	}

	function overflowLoader(view) {
		return buttonRow(view).children.find(child => child instanceof Loader)
	}

	function overflowButton(view) {
		return overflowLoader(view).item
	}

	function popup(view) {
		const loader = view.children.find(child => child instanceof Loader)
		return loader.item
	}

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

	function comparePopupNames(view, names) {
		if (names.length === 0) {
			verify(!overflowButton(view).visible, "The overflow button is shown, but all buttons fit")
			return
		}
		verify(overflowButton(view).visible, "The overflow button is not shown")
		openPopup(view)
		compare(popupNames(view), names)
		for (const button of popupButtons(view)) {
			const name = buttonName(button)
			compare(String(button.icon.source), expectedIcons(name)[0], "Icon of the %1 button".arg(name))
		}
		closePopup(view)
	}

	// "control", "aux", or the name of the plugin pane, e.g. "PaneA".
	function buttonName(button) {
		return button.pane.buttonId ?? String(button.pane.url).replace(/^.*_(\w+)\.qml$/, "$1")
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

	// The button's icons while its pane is closed and while it is open.
	function expectedIcons(name) {
		if (name === "control") {
			return [ "qrc:/images/icon_controls_off_32.svg", "qrc:/images/icon_controls_on_32.svg" ]
		} else if (name === "aux") {
			return [ "qrc:/images/icon_smartswitch_off_32.svg", "qrc:/images/icon_smartswitch_on_32.svg" ]
		}
		const plugin = JSON.parse(root.initialPluginsJson).find(p => p.name === root.pluginName)
		const integration = plugin.integrations.find(i => i.url.endsWith("_" + name + ".qml"))
		return [ integration.icon, integration.iconActive ?? integration.icon ]
	}

	function test_buttons_data() {
		return [
			{ tag: "landscape, three panes", layout: "landscape", switches: true, panes: [ "PaneA", "PaneB", "PaneC" ],
				row: [ "control", "aux", "PaneA", "PaneB", "PaneC" ], popup: [] },
			{ tag: "landscape, no panes", layout: "landscape", switches: true, panes: [],
				row: [ "control", "aux" ], popup: [] },
			{ tag: "portrait, one pane", layout: "portrait", switches: true, panes: [ "PaneA" ],
				row: [ "control", "aux", "PaneA" ], popup: [] },
			// Portrait shows three buttons. With more, the third and later are in the popup.
			{ tag: "portrait, two panes", layout: "portrait", switches: true, panes: [ "PaneA", "PaneB" ],
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB" ] },
			{ tag: "portrait, three panes", layout: "portrait", switches: true, panes: [ "PaneA", "PaneB", "PaneC" ],
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB", "PaneC" ] },
			{ tag: "portrait, no panes", layout: "portrait", switches: true, panes: [],
				row: [ "control", "aux" ], popup: [] },
			{ tag: "portrait, two panes, no switches", layout: "portrait", switches: false, panes: [ "PaneA", "PaneB" ],
				row: [ "control", "PaneA", "PaneB" ], popup: [] },
			{ tag: "portrait, three panes, no switches", layout: "portrait", switches: false, panes: [ "PaneA", "PaneB", "PaneC" ],
				row: [ "control", "PaneA" ], popup: [ "PaneB", "PaneC" ] },
		]
	}

	function test_buttons(data) {
		usePlugins(data.panes, data.switches)
		const view = createView(viewProperties(data.layout))

		compare(rowNames(view), data.row)
		compare(shownRowNames(view), data.row)
		verify(!popupOpened(view))
		for (const button of rowButtons(view)) {
			const name = buttonName(button)
			compare(String(button.icon.source), expectedIcons(name)[0], "Icon of the %1 button".arg(name))
		}

		comparePopupNames(view, data.popup)
	}

	function test_openAndClosePane_data() {
		const rows = []
		for (const layout of [ "landscape", "portrait" ]) {
			// Pane A has an active icon, and pane C does not.
			for (const name of [ "control", "aux", "PaneA", "PaneC" ]) {
				rows.push({ tag: "%1, %2".arg(layout).arg(name), layout: layout, name: name })
			}
		}
		return rows
	}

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
		compare(isPlugin ? loader.pluginUrl : loader.source, String(button.pane.url))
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

	function test_noSwitches(data) {
		usePlugins([ "PaneA" ], false)
		const view = createView(viewProperties(data.layout))

		// When the model changes, the row may create its buttons again, so find them again then.
		let control = findButton(rowButtons(view), "control")
		const pane = findButton(rowButtons(view), "PaneA")
		compare(rowNames(view), [ "control", "PaneA" ])
		compare(pane.x, control.x + control.width)

		usePlugins([ "PaneA" ], true)
		let aux = null
		tryVerify(function() {
			aux = rowButtons(view).find(b => buttonName(b) === "aux")
			return aux?.shown && aux?.visible
		})
		compare(shownRowNames(view), [ "control", "aux", "PaneA" ])
		waitForRowLayout(view)
		control = findButton(rowButtons(view), "control")
		compare(aux.x, control.x + control.width)

		// The Switches button stays while its pane is open, even without switches, so that the
		// pane can be closed.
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
		tryVerify(function() { return !rowNames(view).includes("aux") }, 5000, "The Switches button was not removed")
		compare(rowNames(view), [ "control", "PaneA" ])
	}

	function test_width_data() {
		// buttons is the view's width, in buttons. The insets are 0, so each button is buttonWidth
		// wide.
		return [
			{ tag: "all fit", buttons: 5,
				row: [ "control", "aux", "PaneA", "PaneB", "PaneC" ], popup: [] },
			{ tag: "two move", buttons: 4.5,
				row: [ "control", "aux", "PaneA" ], popup: [ "PaneB", "PaneC" ] },
			{ tag: "all plugin buttons move", buttons: 3.5,
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB", "PaneC" ] },
			{ tag: "no room for one button", buttons: 0.5,
				row: [], popup: [ "control", "aux", "PaneA", "PaneB", "PaneC" ] },
		]
	}

	function test_width(data) {
		failOnWarning(/^Model size of -\d+ is less than 0$/)
		usePlugins([ "PaneA", "PaneB", "PaneC" ], true)
		const view = createView({ width: 8 * root.buttonWidth })
		const all = [ "control", "aux", "PaneA", "PaneB", "PaneC" ]
		compare(rowNames(view), all)

		view.width = data.buttons * root.buttonWidth
		compare(rowNames(view), data.row)
		comparePopupNames(view, data.popup)

		view.width = 8 * root.buttonWidth
		compare(rowNames(view), all)
	}

	function test_portraitStatusBar_data() {
		// buttons is the number of buttons that fit in the status bar's width.
		return [
			{ tag: "one fits", buttons: 1,
				row: [], popup: [ "control", "aux", "PaneA", "PaneB", "PaneC" ] },
			{ tag: "two fit", buttons: 2,
				row: [ "control" ], popup: [ "aux", "PaneA", "PaneB", "PaneC" ] },
			{ tag: "more than three fit", buttons: 6,
				row: [ "control", "aux" ], popup: [ "PaneA", "PaneB", "PaneC" ] },
		]
	}

	// The portrait status bar shows as many buttons as fit in its width, up to three. Here the bar
	// shows only the buttons and the empty page title, which shrinks: the page stack is empty, and
	// there is no current page, weather or notification.
	function test_portraitStatusBar(data) {
		usePlugins([ "PaneA", "PaneB", "PaneC" ], true)
		const holder = createTemporaryObject(portraitStatusBarComponent, root)
		verify(holder !== null)
		const bar = holder.statusBar
		const view = bar.children[0].children.find(child => child instanceof QuickAccessView)
		// The width of the buttons that fit, and half of the next button.
		bar.width = view.firstLeftInset + view.lastRightInset + (data.buttons + 0.5) * root.buttonWidth
				+ (2 * data.buttons - 1) * view.buttonInset
		waitForRowLayout(view)
		compare(rowNames(view), data.row)

		verify(waitForPolish(view.parent))
		fuzzyCompare(view.mapToItem(bar, view.width, 0).x, bar.width, 0.5)
		comparePopupNames(view, data.popup)
	}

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
		compare(loader.pluginUrl, String(paneB.pane.url))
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

	function test_overflowPopupClosesWhenPaneOpens() {
		usePlugins([ "PaneA", "PaneB" ], true)
		const view = createView(viewProperties("portrait"))

		openPopup(view)
		mockMainView.cardsLoader.show("control", "ControlCardsPage.qml")
		tryVerify(function() { return !popupOpened(view) })

		mockMainView.cardsLoader.hide()
		wait(100)
		verify(!popupOpened(view))
		openPopup(view)
	}

	function test_overflowPopupClosesWhenIdle() {
		usePlugins([ "PaneA", "PaneB" ], true)
		const view = createView({ width: 3.5 * root.buttonWidth })

		openPopup(view)
		mockPageManager.interactivity = VenusOS.PageManager_InteractionMode_EnterIdleMode
		tryVerify(function() { return !popupOpened(view) })

		mockPageManager.interactivity = VenusOS.PageManager_InteractionMode_Interactive
		wait(100)
		verify(!popupOpened(view))
		openPopup(view)
	}

	// The overflow button can close a pane whose button moved into the popup before the popup was
	// ever opened.
	function test_paneButtonMovesToPopup() {
		usePlugins([ "PaneA", "PaneB", "PaneC" ], true)
		const view = createView({ width: 8 * root.buttonWidth })
		const paneA = findButton(rowButtons(view), "PaneA")
		mouseClick(paneA)
		verify(paneA.paneOpened)

		view.width = 3.5 * root.buttonWidth
		compare(rowNames(view), [ "control", "aux" ])
		compare(popup(view), null)
		waitForRowLayout(view)
		const overflow = overflowButton(view)
		verify(overflow.shown)
		verify(overflow.enabled)
		compare(String(overflow.icon.source), expectedIcons("PaneA")[1])

		mouseClick(overflow)
		verify(!mockMainView.cardsActive)
		verify(!popupOpened(view))
		compare(String(overflow.icon.source), root.moreIcon)
	}

	function test_insets_data() {
		return [
			{ tag: "landscape", layout: "landscape", panes: [ "PaneA" ], switches: true, overflow: false },
			{ tag: "landscape, no switches", layout: "landscape", panes: [ "PaneA" ], switches: false, overflow: false },
			{ tag: "portrait", layout: "portrait", panes: [ "PaneA" ], switches: true, overflow: false },
			{ tag: "portrait, overflow", layout: "portrait", panes: [ "PaneA", "PaneB" ], switches: true, overflow: true },
			{ tag: "portrait, no switches", layout: "portrait", panes: [ "PaneA" ], switches: false, overflow: false },
		]
	}

	function test_insets(data) {
		usePlugins(data.panes, data.switches)
		const properties = viewProperties(data.layout)
		const view = createView(properties)
		const buttonInset = properties.buttonInset ?? 0

		const buttons = rowButtons(view).filter(b => b.visible)
		compare(overflowLoader(view).visible, data.overflow)
		if (data.overflow) {
			buttons.push(overflowButton(view))
		}
		for (let i = 0; i < buttons.length; ++i) {
			compare(buttons[i].leftInset, i === 0 ? properties.firstLeftInset : buttonInset, "Left inset of button %1".arg(i))
			compare(buttons[i].rightInset, i === buttons.length - 1 ? properties.lastRightInset : buttonInset, "Right inset of button %1".arg(i))
		}
		verify(view.lastFocusableButton === buttons[buttons.length - 1])
		fuzzyCompare(buttonRow(view).implicitWidth, buttons.reduce((width, b) => width + b.width, 0), 0.5)
	}

	function test_overflowKeyNavigation() {
		usePlugins([ "PaneA", "PaneB" ], true)
		Global.keyNavigationEnabled = true
		const view = createView(viewProperties("portrait"))
		view.KeyNavigation.right = rightTarget
		const overflow = overflowButton(view)
		const aux = findButton(rowButtons(view), "aux")

		aux.forceActiveFocus()
		keyClick(Qt.Key_Right)
		tryVerify(function() { return overflow.activeFocus }, 5000, "Focus did not move to the overflow button")
		keyClick(Qt.Key_Right)
		tryVerify(function() { return rightTarget.activeFocus }, 5000, "Focus did not leave the view")

		overflow.forceActiveFocus()
		keyClick(Qt.Key_Space)
		tryVerify(function() { return popupOpened(view) }, 5000, "The popup did not open")
		const buttons = popupButtons(view)
		compare(buttons.map(buttonName), [ "PaneA", "PaneB" ])
		tryVerify(function() { return buttons[0].activeFocus }, 5000, "Focus did not move to the popup")

		keyClick(Qt.Key_Down)
		tryVerify(function() { return buttons[1].activeFocus }, 5000, "Down did not move the focus")
		keyClick(Qt.Key_Up)
		tryVerify(function() { return buttons[0].activeFocus }, 5000, "Up did not move the focus")

		keyClick(Qt.Key_Up)
		tryVerify(function() { return !popupOpened(view) }, 5000, "Up did not close the popup")
		tryVerify(function() { return overflow.activeFocus }, 5000, "Focus did not return to the overflow button")

		keyClick(Qt.Key_Space)
		tryVerify(function() { return popupOpened(view) }, 5000, "The popup did not open again")
		keyClick(Qt.Key_Escape)
		tryVerify(function() { return !popupOpened(view) }, 5000, "Escape did not close the popup")
		tryVerify(function() { return overflow.activeFocus }, 5000, "Focus did not return to the overflow button")
	}

	function test_overflowPopupColumns_data() {
		return [
			{ tag: "left to right", properties: { width: 3.5 * root.buttonWidth }, rightToLeft: false },
			{ tag: "right to left", properties: viewProperties("portrait"), rightToLeft: true },
		]
	}

	function test_overflowPopupColumns(data) {
		usePlugins([ "PaneA", "PaneB", "PaneC" ], true)
		Global.keyNavigationEnabled = true
		const view = createView(data.properties)
		const overflow = overflowButton(view)
		overflow.forceActiveFocus()
		keyClick(Qt.Key_Space)
		tryVerify(function() { return popupOpened(view) }, 5000, "The popup did not open")

		// Leave room for two buttons in each column.
		const popupItem = popup(view)
		popupItem._windowBottom = popupItem.y + Theme.geometry_comboBox_verticalPadding
				+ popupItem.topPadding + popupItem.bottomPadding + 2.5 * root.buttonWidth
		const buttons = popupButtons(view)
		compare(buttons.map(buttonName), [ "PaneA", "PaneB", "PaneC" ])
		const [ paneA, paneB, paneC ] = buttons
		const columnStep = data.rightToLeft ? -root.buttonWidth : root.buttonWidth
		tryVerify(function() { return Math.abs(paneC.x - paneA.x - columnStep) < 0.5 }, 5000, "PaneC is not in the next column")
		fuzzyCompare(paneC.y, paneA.y, 0.5)
		fuzzyCompare(paneB.x, paneA.x, 0.5)
		fuzzyCompare(paneB.y, paneA.y + root.buttonWidth, 0.5)
		fuzzyCompare(popupItem.height, popupItem.topPadding + popupItem.bottomPadding + 2 * root.buttonWidth, 0.5)
		if (data.rightToLeft) {
			fuzzyCompare(popupItem.x + popupItem.width, overflow.width - overflow.rightInset, 0.5)
		} else {
			fuzzyCompare(popupItem.x, overflow.leftInset, 0.5)
		}

		const nextColumnKey = data.rightToLeft ? Qt.Key_Left : Qt.Key_Right
		const previousColumnKey = data.rightToLeft ? Qt.Key_Right : Qt.Key_Left
		tryVerify(function() { return paneA.activeFocus }, 5000, "Focus did not move to the popup")
		keyClick(Qt.Key_Down)
		tryVerify(function() { return paneB.activeFocus }, 5000, "Down did not move the focus")
		keyClick(Qt.Key_Down)
		verify(paneB.activeFocus, "Down moved the focus from the bottom of the column")
		keyClick(nextColumnKey)
		verify(paneB.activeFocus, "The focus moved to the next column, which has no button beside PaneB")
		keyClick(Qt.Key_Up)
		tryVerify(function() { return paneA.activeFocus }, 5000, "Up did not move the focus")
		keyClick(nextColumnKey)
		tryVerify(function() { return paneC.activeFocus }, 5000, "The focus did not move to the next column")
		keyClick(Qt.Key_Down)
		verify(paneC.activeFocus, "Down moved the focus from the last button")
		keyClick(previousColumnKey)
		tryVerify(function() { return paneA.activeFocus }, 5000, "The focus did not move to the previous column")
		keyClick(nextColumnKey)
		tryVerify(function() { return paneC.activeFocus }, 5000, "The focus did not move to the next column")
		verify(popupOpened(view))

		keyClick(Qt.Key_Up)
		tryVerify(function() { return !popupOpened(view) }, 5000, "Up at the top of a column did not close the popup")
		tryVerify(function() { return overflow.activeFocus }, 5000, "Focus did not return to the overflow button")
	}

	function test_rowKeyNavigation_data() {
		return [
			{ tag: "with switches", switches: true, names: [ "control", "aux", "PaneA", "PaneB", "PaneC" ] },
			{ tag: "no switches", switches: false, names: [ "control", "PaneA", "PaneB", "PaneC" ] },
		]
	}

	function test_rowKeyNavigation(data) {
		usePlugins([ "PaneA", "PaneB", "PaneC" ], data.switches)
		Global.keyNavigationEnabled = true
		const view = createView(viewProperties("landscape"))
		view.KeyNavigation.right = rightTarget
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

		buttons[buttons.length - 1].forceActiveFocus()
		keyClick(Qt.Key_Right)
		tryVerify(function() { return rightTarget.activeFocus }, 5000, "Focus did not leave the view")
	}

	function test_integrationWithoutIcon() {
		const plugins = JSON.parse(root.initialPluginsJson)
		plugins.find(p => p.name === root.pluginName).integrations.push({
			type: GuiPluginLoader.QuickAccessPane,
			url: "qrc:/guiv2tests.TestQuickAccess/TestQuickAccess_PaneA.qml",
		})
		ignoreWarning(/^Ignoring invalid integration at index 3 in plugin guiv2tests\.TestQuickAccess .*- missing icon$/)
		GuiPluginLoader.pluginsJson = JSON.stringify(plugins)
		compare(paneIntegrations.count, 3)
	}
}
