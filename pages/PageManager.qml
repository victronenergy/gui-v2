/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQml
import Victron.VenusOS

/*
	Handles the main page operations for the application.

	When key navigation is used, a special Escape + Return combination is supported:

	- The Escape key jumps to the application "Start Page". If the Start Page is already shown, the
	  Escape key cycles through the main application pages (Brief, Overview, etc).
	- If the page stack was visible when Escape was pressed, then pressing the Return key returns
	  the app to the page stack, in the same state as before. (If the stack state changes, e.g. if
	  the user navigates to a new page on the stack, that cancels the behaviour and Return will have
	  no effect.)
*/
QtObject {
	id: root

	required property Page currentMainPage
	required property PageStack pageStack
	required property NavBar navBar

	property int interactivity: VenusOS.PageManager_InteractionMode_Interactive

	// True when the UI layout on a page should be resizing before/after idle/interactive mode changes.
	readonly property bool animatingIdleResize: root.interactivity === VenusOS.PageManager_InteractionMode_BeginFullScreen
			|| root.interactivity === VenusOS.PageManager_InteractionMode_EndFullScreen

	readonly property bool expandLayout: root.interactivity === VenusOS.PageManager_InteractionMode_BeginFullScreen
			|| root.interactivity === VenusOS.PageManager_InteractionMode_Idle

	property Timer idleModeTimer: Timer {
		running: !UiConfig.splashScreenVisible
			&& (currentMainPage?.fullScreenWhenIdle || Global.keyNavigationEnabled)
			&& root.interactivity === VenusOS.PageManager_InteractionMode_Interactive
			&& UiConfig.applicationVisible
			&& !Global.mainView?.swipeView?.moving // don't enter idle mode while user is swiping between pages
		interval: Theme.animation_page_idleResize_timeout
		onTriggered: {
			Global.main.keyNavigationTimeout()
			if (currentMainPage?.fullScreenWhenIdle
					&& Theme.screenSize !== Theme.Portrait) { // Portrait mode does not have idle states
				root.interactivity = VenusOS.PageManager_InteractionMode_EnterIdleMode
			}
		}
	}

	// Revert to the start page when the application has been inactive for the period of time
	// specified by the startPageTimeout. Note that the timer should be running even if
	// !Global.timersEnabled as the screen blank duration might be very short.
	readonly property Timer _startPageTimer: Timer {
		readonly property bool timeoutEnabled: Services.settings.startPageConfiguration.hasStartPage
				&& Services.settings.startPageConfiguration.startPageTimeout > 0
		running: timeoutEnabled
		interval: Services.settings.startPageConfiguration.startPageTimeout * 1000
		onTriggered: {
			Global.mainView.cardsLoader.hide()
			root.goToStartPage()
		}
	}

	// Full URL of the main page that was under the page stack.
	property string _hiddenStackMainPage

	function pushPage(obj, properties, operation = PageStack.PushTransition) {
		return pageStack.pushPage(obj, properties, operation)
	}

	// Pushes a page from a GUI plugin. See PageStack.pushPluginPage().
	function pushPluginPage(url, properties, defaultTitle = undefined, operation = PageStack.PushTransition) {
		return pageStack.pushPluginPage(url, properties, defaultTitle, operation)
	}

	function popPage(toPage, operation = PageStack.PopTransition) {
		pageStack.popPage(toPage, operation)
	}

	function popToAbovePage(page, operation = PageStack.PopTransition) {
		if (page) {
			const stackView = page.StackView.view
			for (let i = stackView.depth - 1; i >= 0; --i) {
				if (stackView.get(i, StackView.DontLoad) === page) {
					const targetPage = i === 0 ? null : stackView.get(i - 1, StackView.DontLoad)
					if (targetPage) {
						root.popPage(targetPage)
						return
					}
				}
			}
		}
		popAllPages(operation)
	}

	function popAllPages(operation = PageStack.PopTransition) {
		pageStack.popAllPages(operation)
	}

	function ensureInteractive() {
		if (idleModeTimer.running) {
			idleModeTimer.restart()
		}
		if (_startPageTimer.timeoutEnabled) {
			_startPageTimer.restart()
		}
		if (interactivity === VenusOS.PageManager_InteractionMode_Idle) {
			interactivity = VenusOS.PageManager_InteractionMode_EndFullScreen
			return true
		}
		return false
	}

	function goToStartPage() {
		const config = Services.settings.startPageConfiguration.startPageInfo
		const prevMainPageUrl = navBar.getCurrentPageUrl()

		// Load the main page and its properties. The RV page takes the Boat page's place when it
		// is selected, so a Boat start page opens it.
		const mainPageName = config?.main?.page === "BoatPage.qml" && !navBar.hasPage("BoatPage.qml")
				&& navBar.hasPage("CamperPage.qml") ? "CamperPage.qml" : config?.main?.page
		if (!Global.mainView || !config?.main || !navBar.setCurrentPage(mainPageName)) {
			return
		}
		const mainPage = Global.mainView.swipeView.getCurrentPage()
		for (const propertyName in config.main.properties) {
			if (mainPage.hasOwnProperty(propertyName)) {
				mainPage[propertyName] = config.main.properties[propertyName]
			}
		}

		// Reset the NavBar modified state to indicate that the UI is on the initial page.
		navBar.modified = false

		// If the stack is already showing the correct page, there's nothing more to do.
		const configStackPages = config.stack || []
		if (configStackPages.length > 0
				&& configStackPages[configStackPages.length - 1].page === pageStack.topPageUrl) {
			return
		}

		if (configStackPages.length > 0) {
			// The config contains a stack page (i.e. a drilldown or settings sub-page like the
			// Battery List page.
			if (pageStack.depth > 0) {
				// We are currently on a stack page, and need to show the configured stack page.
				// Pop all current stack pages before pushing the configured pages onto the stack.
				popAllPages(StackView.Immediate)
			}
			for (let i = 0; i < configStackPages.length; ++i) {
				if (configStackPages[i].page) {
					pushPage(configStackPages[i].page, configStackPages[i].properties || {})
				}
			}
		} else if (pageStack.depth > 0) {
			// There are no config stack pages, but we are currently on a stack page. Hide the stack
			// instead of popping all of its pages, so that we can return instantly to this stack
			// page later.
			_hiddenStackMainPage = prevMainPageUrl
			pageStack.hide()
		}
	}

	function goToStartPageOrNextMainPage() {
		if (pageStack.opened) {
			// If a stack page is currently shown:
			// - if there is no Start Page, or this is already the Start Page, then hide the stack
			//   to reveal the main page below.
			// - otherwise, go to the start page.
			const config = Services.settings.startPageConfiguration.startPageInfo
			if (!config || config.stack[config.stack.length - 1]?.page === pageStack.topPageUrl) {
				_hiddenStackMainPage = navBar.getCurrentPageUrl()
				pageStack.hide()
			} else {
				goToStartPage()
			}
		} else {
			// If a main page is currently shown, then cycle through the main pages in the nav bar.
			navBar.setCurrentIndex(Utils.modulo(navBar.currentIndex + 1, navBar.pages.length))
		}
	}

	function returnToLastStackPage() {
		if (pageStack.show()) {
			// When the pageStack "opened" animation finishes, change the underlying main page to
			// be the one that was beneath the requested stack page. E.g. if it was an Overview
			// drilldown page, then show the Overview below the stack, and not the Settings page.
			_stackConn.target = root.pageStack
		}
	}

	readonly property Connections _stackConn: Connections {
		target: null
		function onAnimatingChanged() {
			if (!root.pageStack.animating) {
				target = null
				navBar.setCurrentPage(root._hiddenStackMainPage)
			}
		}
	}

	Component.onCompleted: Global.pageManager = root
}
