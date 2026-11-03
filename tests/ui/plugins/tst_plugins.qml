/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import Victron.UiTest

// Loads probe pages as navigation pages, through GuiPluginLoader.pluginsJson, and as quick
// access panes. The page URLs are in this module, and the resource is a dummy rcc, so the
// test writes nothing.
UiTestCase {
	id: root

	window: Global.main

	readonly property string dummyResource: "cXJlcwAAAAMAAABfAAAAGAAAAC8AAAAAAAAAE3N0YXJ0LXBhZ2UgVUkgdGVzdAoADA0ot6YAUwB0AGEAcgB0AFAAYQBnAGUATgBhAHYABgVpWRUAUgBFAEEARABNAEUAAAAAAAIAAAABAAAAAQAAAAAAAAAAAAAAAAACAAAAAQAAAAIAAAAAAAAAAAAAAB4AAAAAAAEAAAAAAAABoRUTDYM="

	function ready() {
		return Global.allPagesLoaded && !UiConfig.splashScreenVisible
	}

	function probeUrl(fileName) {
		return "qrc:/qt/qml/Victron/UiTest/tests/ui/plugins/" + fileName
	}

	// A navigation plugin named "guiv2tests.<name>". Without a title, its bar title defaults to <name>.
	function probePlugin(name, fileName, title) {
		const integration = {
			type: GuiPluginLoader.NavigationPage,
			url: root.probeUrl(fileName),
			icon: "qrc:/images/levels.svg"
		}
		if (title !== undefined) {
			integration.title = title
		}
		return {
			name: "guiv2tests." + name,
			plugintitle: name,
			version: "1.0",
			resource: root.dummyResource,
			integrations: [ integration ]
		}
	}

	function reloadProbes(probeNavTitle) {
		const desired = JSON.stringify([
			root.probePlugin("ProbeNav", "ProbeNav_Page.qml", probeNavTitle),
			root.probePlugin("ProbeBroken", "ProbeBroken_Page.qml")
		])
		if (GuiPluginLoader.pluginsJson === desired) {
			GuiPluginLoader.pluginsJson = " "
		}
		GuiPluginLoader.pluginsJson = desired
	}

	function navHas(pageName) {
		return root.navPage(pageName) !== null
	}

	function navPage(pageName) {
		const pages = Global.mainView.navBar.pages
		for (let i = 0; i < pages.length; ++i) {
			if (pages[i].url.indexOf(pageName) >= 0) {
				return pages[i]
			}
		}
		return null
	}

	function probeNavPage() {
		return root.navPage("ProbeNav_Page.qml")
	}

	function readTicks(item) {
		if (!item) {
			return 0
		}
		if (item.ticks !== undefined) {
			return Number(item.ticks)
		}
		const children = item.children
		if (!children) {
			return 0
		}
		for (let i = 0; i < children.length; ++i) {
			if (children[i] && children[i].ticks !== undefined) {
				return Number(children[i].ticks)
			}
			const nested = root.readTicks(children[i])
			if (nested > 0) {
				return nested
			}
		}
		return 0
	}

	function probeNavTicks() {
		return root.readTicks(root.probeNavPage())
	}

	function test_nav_plugin_idle_until_shown() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => {
			root.reloadProbes()
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => root.ready() && root.navHas("ProbeNav_Page.qml"),
			timeout: 90000
		})
		addStep(UiTestStep.Wait, { timeout: 700 })
		addStep(UiTestStep.Invoke, { callable: () => {
			const ticks = root.probeNavTicks()
			console.warn("PROBE ticks before visit", ticks)
			return ticks === 0
		}})
		runSteps()
	}

	function test_nav_plugin_ticks_while_shown() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => {
			root.reloadProbes()
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => root.ready() && root.navHas("ProbeNav_Page.qml"),
			timeout: 90000
		})
		addStep(UiTestStep.Invoke, { callable: () => Global.mainView.navBar.setCurrentPage("ProbeNav_Page.qml") })
		addStep(UiTestStep.Wait, { timeout: 500 })
		addStep(UiTestStep.Invoke, { callable: () => {
			root._ticksAtOpen = root.probeNavTicks()
			return true
		}})
		addStep(UiTestStep.Wait, { timeout: 500 })
		addStep(UiTestStep.Invoke, { callable: () => {
			const now = root.probeNavTicks()
			console.warn("PROBE ticks while open", root._ticksAtOpen, "->", now)
			return now > root._ticksAtOpen
		}})
		runSteps()
	}

	function test_failed_nav_page_returns_to_previous() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => {
			root.reloadProbes()
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => root.ready() && root.navHas("ProbeBroken_Page.qml"),
			timeout: 90000
		})
		addStep(UiTestStep.Invoke, { callable: () => Global.mainView.navBar.setCurrentPage("OverviewPage.qml") })
		addStep(UiTestStep.WaitUntil, {
			callable: () => Global.mainView.swipeView.currentItem.url.endsWith("OverviewPage.qml"),
			timeout: 5000
		})
		addStep(UiTestStep.Invoke, { callable: () => Global.mainView.navBar.setCurrentPage("ProbeBroken_Page.qml") })
		addStep(UiTestStep.WaitUntil, {
			callable: () => Global.mainView.swipeView.currentItem.url.endsWith("OverviewPage.qml")
					&& !root.navHas("ProbeBroken_Page.qml"),
			timeout: 5000
		})
		runSteps()
	}

	function test_nav_plugin_title_is_translated() {
		// The probes have no translations of their own, so this uses an id from gui-v2's.
		const titleId = "settings_integrations"
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => {
			root.reloadProbes(titleId)
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => root.ready() && root.probeNavPage()?.title === qsTrId(titleId),
			timeout: 90000
		})
		addStep(UiTestStep.Invoke, { callable: () => {
			// qsTrId() returns the id when it finds no translation. Text that is not an id is
			// shown as written.
			const brokenTitle = root.navPage("ProbeBroken_Page.qml")?.title
			console.warn("PROBE titles", root.probeNavPage().title, brokenTitle)
			return qsTrId(titleId) !== titleId && brokenTitle === "ProbeBroken"
		}})
		runSteps()
	}

	function showPane(fileName, pluginName) {
		Global.mainView.cardsLoader.show(pluginName ?? "guiv2tests.ProbeQuick", root.probeUrl(fileName))
		return true
	}

	function hidePane() {
		Global.mainView.cardsLoader.hide()
		return true
	}

	function paneShowsFailure() {
		return root.hasVisibleText(Global.mainView.cardsLoader.item, qsTrId("quick_access_pane_failed"))
	}

	function hasVisibleText(item, text) {
		if (!item || !item.visible) {
			return false
		}
		if (item.text === text) {
			return true
		}
		const children = item.children ?? []
		for (let i = 0; i < children.length; ++i) {
			if (root.hasVisibleText(children[i], text)) {
				return true
			}
		}
		return false
	}

	function test_broken_quick_access_pane_shows_failure() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => root.showPane("ProbeBroken_Page.qml") })
		addStep(UiTestStep.WaitUntil, { callable: root.paneShowsFailure, timeout: 5000 })
		addStep(UiTestStep.Invoke, { callable: root.hidePane })
		runSteps()
	}

	function test_quick_access_pane_must_be_plugin_page() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => root.showPane("ProbeNotPluginPage_Pane.qml") })
		addStep(UiTestStep.WaitUntil, { callable: root.paneShowsFailure, timeout: 5000 })
		addStep(UiTestStep.Invoke, { callable: root.hidePane })
		runSteps()
	}

	function test_quick_access_pane_title() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => {
			root.reloadProbes()
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => root.ready() && root.navHas("ProbeNav_Page.qml"),
			timeout: 90000
		})
		addStep(UiTestStep.Invoke, { callable: () => root.showPane("ProbeNav_Page.qml", "guiv2tests.ProbeNav") })
		// ProbeNav_Page.qml has no title, so the pane shows the plugin title.
		addStep(UiTestStep.WaitUntil, {
			callable: () => Global.mainView.cardsActive && root.readTicks(Global.mainView.cardsLoader.item) > 0
					&& Global.mainView.cardsLoader.item.title === "ProbeNav",
			timeout: 5000
		})
		addStep(UiTestStep.Invoke, { callable: () => {
			root.findObject(Global.mainView.cardsLoader.item, { __is_plugin_page__: true }).title = "Probe pane"
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => Global.mainView.cardsLoader.item.title === "Probe pane",
			timeout: 5000
		})
		addStep(UiTestStep.Invoke, { callable: root.hidePane })
		runSteps()
	}

	function test_page_opened_from_quick_access_pane_closes_it() {
		addStep(UiTestStep.WaitUntil, { callable: root.ready, timeout: 90000 })
		addStep(UiTestStep.Invoke, { callable: () => root.showPane("ProbeNav_Page.qml") })
		addStep(UiTestStep.WaitUntil, {
			callable: () => Global.mainView.cardsActive && root.readTicks(Global.mainView.cardsLoader.item) > 0,
			timeout: 5000
		})
		addStep(UiTestStep.Invoke, { callable: () => !root.paneShowsFailure() })
		addStep(UiTestStep.Invoke, { callable: () => {
			Global.pageManager.pushPluginPage(root.probeUrl("ProbeNav_Page.qml"), {}, "ProbeNav")
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => !Global.mainView.cardsActive && Global.mainView._pageStack.depth === 1,
			timeout: 5000
		})
		// Back returns to the main page, not to the pane.
		addStep(UiTestStep.Invoke, { callable: () => {
			Global.pageManager.popAllPages()
			return true
		}})
		addStep(UiTestStep.WaitUntil, {
			callable: () => Global.mainView._pageStack.depth === 0 && !Global.mainView.cardsActive,
			timeout: 5000
		})
		runSteps()
	}

	property int _ticksAtOpen: -1
}
