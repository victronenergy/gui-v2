/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import Victron.UiTest

UiTestCase {
	id: root

	window: Global.main
	property string targetPageUrl: ""
	property string routeEntryLabel: ""
	property var routeSteps: []
	property int _settledPolls: 0
	property int _presentedAfterSettled: 0
	property bool _capturingLastPush: false

	// Count presented frames after the last stack slide settles so we do not
	// quit before that destination has actually been shown. One swap while
	// settled is enough: WaitUntil only polls with a timer and does not
	// request another render, and target-page runs disable UI animations, so
	// a static window is not guaranteed to swap a second frame.
	Connections {
		target: root.window
		enabled: root._capturingLastPush
		function onFrameSwapped() {
			if (!_expectsStackPage(root.targetPageUrl) || !_stackPushSettled(root.targetPageUrl)) {
				root._presentedAfterSettled = 0
				return
			}
			root._presentedAfterSettled += 1
		}
	}

	function _qmlTypeNameFromUrl(pageUrl) {
		const slash = pageUrl.lastIndexOf("/")
		const fileName = slash >= 0 ? pageUrl.slice(slash + 1) : pageUrl
		return fileName.endsWith(".qml") ? fileName.slice(0, -4) : fileName
	}

	function _hasValidStackPage(expectedPageUrl) {
		const pageStack = Global.pageManager.pageStack
		if (!pageStack) {
			return false
		}
		if ((pageStack.topPageUrl ?? "") !== expectedPageUrl) {
			return false
		}
		const page = pageStack.currentPage
		return !!page && page.__is_venus_gui_page__ === true
	}

	function _expectsStackPage(expectedPageUrl) {
		if (!expectedPageUrl || !routeSteps) {
			return false
		}
		for (let i = 0; i < routeSteps.length; ++i) {
			if (routeSteps[i].expectedPage === expectedPageUrl) {
				return routeSteps[i].verify !== "type"
			}
		}
		return false
	}

	// currentPage / topPageUrl are only set once the stack reports opened, which is the
	// ScriptAction at the end of the slide-in. Exiting on the tick opened becomes true
	// still tears the window down before the last frame of the slide is shown.
	function _stackPushIdle() {
		const pageStack = Global.pageManager.pageStack
		return !!pageStack
			&& !!Global.mainView
			&& !Global.mainView.animating
			&& !pageStack.animating
			&& pageStack.opened
			&& Math.abs(pageStack.x) < 1
	}

	function _stackPushSettled(expectedPageUrl) {
		if (!_stackPushIdle()) {
			return false
		}
		if (!expectedPageUrl) {
			return true
		}
		return _hasValidStackPage(expectedPageUrl)
	}

	function _settledAndPresented(expectedPageUrl) {
		if (!_stackPushSettled(expectedPageUrl)) {
			root._settledPolls = 0
			root._presentedAfterSettled = 0
			return false
		}
		if (root._capturingLastPush) {
			return root._presentedAfterSettled >= 1
		}
		root._settledPolls += 1
		return root._settledPolls >= 2
	}

	function _targetIsShown(expectedPageUrl) {
		if (!expectedPageUrl) {
			return false
		}
		const current = Global.mainView ? Global.mainView.currentPage : null
		if (current && current.url && current.url.toString().indexOf(expectedPageUrl) >= 0) {
			return true
		}
		if (_hasValidStackPage(expectedPageUrl)) {
			return true
		}
		const typeName = _qmlTypeNameFromUrl(expectedPageUrl)
		if (!typeName || !Global.mainView) {
			return false
		}
		const obj = findObject(Global.mainView, {}, typeName)
		if (!obj) {
			return false
		}
		return obj.visible !== false
	}

	function _overlaysIdle() {
		if (!Global.mainView || Global.mainView.animating) {
			return false
		}
		const loader = Global.mainView.cardsLoader
		return !loader || !loader.animationRunning
	}

	function _screenSizeName() {
		return Theme.screenSize === Theme.Portrait ? "Portrait"
			: Theme.screenSize === Theme.SevenInch ? "SevenInch"
			: "FiveInch"
	}

	function _skipRouteStep(index, reason) {
		const step = routeSteps[index]
		const candidates = (step.values && step.values.length > 0)
			? step.values.join(" | ")
			: "<none>"
		addStep(UiTestStep.Invoke, {
			callable: ()=> { return true },
			message: "Skip %1 click for %2 (%3, screenSize=%4)"
				.arg(step.type)
				.arg(step.expectedPage || candidates)
				.arg(reason)
				.arg(_screenSizeName()),
		})
		runSteps(_clickRouteStep, [index + 1])
	}

	// Convert QVariantList route steps into a plain JS array of { type, values, expectedPage, verify } objects.
	function _routeStepsAsArray(value) {
		if (!value || value.length === undefined) {
			return []
		}
		const normalized = []
		for (let i = 0; i < value.length; ++i) {
			const step = value[i]
			const values = []
			const rawValues = step.values
			if (Array.isArray(rawValues) || (rawValues && rawValues.length !== undefined)) {
				for (let j = 0; j < rawValues.length; ++j) {
					const candidate = (rawValues[j] ?? "").toString()
					if (candidate.length > 0 && values.indexOf(candidate) < 0) {
						values.push(candidate)
					}
				}
			}
			normalized.push({
				type: (step.type ?? "text").toString(),
				values: values,
				expectedPage: (step.expectedPage ?? "").toString(),
				verify: (step.verify ?? "stack").toString(),
			})
		}
		return normalized
	}

	function _findClickTargetByValue(parent, type, value) {
		let item = null
		if (type === "text") {
			item = findItem(parent, { text: value })
		} else if (type === "title") {
			item = findItem(parent, { title: value })
		} else if (type === "objectName") {
			item = findItem(parent, { objectName: value })
		} else if (type === "iconSource") {
			// icon.source is a grouped property; search children for matching icon source.
			item = _findItemByIconSource(parent, value)
		}
		// TabBar labels live on a child Label; ListNavigation text is often
		// on the clickable item itself. Prefer an ancestor Button/MouseArea.
		if (!item) {
			return null
		}
		return findClickableParent(item) || findClickableChild(item)
	}

	// Side-effect-free: do not scroll or forceLayout. Used from WaitUntil.
	function _findClickTarget(parent, step) {
		const candidates = (step.values && step.values.length > 0) ? step.values : []
		for (let i = 0; i < candidates.length; ++i) {
			const clickable = _findClickTargetByValue(parent, step.type, candidates[i])
			if (clickable) {
				return { clickable: clickable, matchedValue: candidates[i] }
			}
		}
		return null
	}

	function _currentPageListView() {
		const page = Global.mainView ? Global.mainView.currentPage : null
		return page ? findObject(page, {}, "BaseListView") : null
	}

	function _currentPageListViewHasDelegate() {
		const listView = _currentPageListView()
		return !!(listView && listView.count > 0 && listView.itemAtIndex(0))
	}

	// Off-screen ListItemComponentModel rows are not built until they have been in view.
	// Only the current page's BaseListView is scrolled, and only when clicking, not while waiting.
	// Search each instantiated row recursively: some delegates are a SettingsColumn (or
	// similar) whose clickable rows are descendants, not the top-level item.
	function _findClickTargetInCurrentPageListView(step) {
		const listView = _currentPageListView()
		if (!listView)
			return null
		for (let i = 0; i < listView.count; ++i) {
			let item = listView.itemAtIndex(i)
			if (!item) {
				listView.positionViewAtIndex(i, ListView.Contain)
				if (listView.forceLayout)
					listView.forceLayout()
				item = listView.itemAtIndex(i)
			}
			if (!item)
				continue
			const found = _findClickTarget(item, step)
			if (found)
				return found
		}
		return null
	}

	function _resolveClickTarget(step) {
		return _findClickTarget(Global.mainView.currentPage, step)
			|| _findClickTargetInCurrentPageListView(step)
			|| _findClickTarget(Global.mainView, step)
	}

	// Recursively find an item whose icon.source matches the given value.
	function _findItemByIconSource(parent, iconSource) {
		if (!parent) {
			return null
		}
		// Check if this item has an icon group with matching source
		if (parent.icon && parent.icon.source !== undefined) {
			if (parent.icon.source.toString().indexOf(iconSource) >= 0) {
				return parent
			}
		}
		for (let i = 0; i < parent.children.length; ++i) {
			const found = _findItemByIconSource(parent.children[i], iconSource)
			if (found) {
				return found
			}
		}
		return null
	}

	// Open the root main-page section (e.g. Settings) before walking the resolved click route.
	function _findClickableFromItemOrAncestors(item) {
		let current = item
		while (current) {
			const clickable = findClickableChild(current)
			if (clickable) {
				return clickable
			}
			current = current.parent
		}
		return null
	}

	function _findRootNavItemClickTarget() {
		const navBar = Global.mainView ? Global.mainView.navBar : null
		if (!navBar) {
			return null
		}

		const directNavItem = findItem(navBar, { text: routeEntryLabel })
		const directClickable = findClickableChild(directNavItem)
		if (directClickable) {
			return {
				clickable: directClickable,
				requiresMoreDialog: false,
			}
		}

		const moreButton = findItem(
			navBar,
			{ "icon.source": Qt.url("qrc:/images/icon_more_dots.svg") },
			"NavButton")
		const moreClickable = findClickableChild(moreButton)
		if (moreClickable) {
			return {
				clickable: moreClickable,
				requiresMoreDialog: true,
			}
		}
		return null
	}

	function _openEntryPage(callback) {
		if (routeEntryLabel.length === 0) {
			addStep(UiTestStep.Abort, {
				passed: false,
				message: "No route entry label configured for target page: %1".arg(targetPageUrl),
			})
			runSteps()
			return
		}

		const navTarget = _findRootNavItemClickTarget()
		if (!navTarget || !navTarget.clickable) {
			addStep(UiTestStep.Abort, {
				passed: false,
				message: "Unable to find root navigation item: %1".arg(routeEntryLabel),
			})
			runSteps()
			return
		}

		if (navTarget.requiresMoreDialog) {
			addStep(UiTestStep.Invoke, {
				callable: ()=> { return mouseClick(navTarget.clickable) },
				message: "Open More navigation dialog",
			})
			addStep(UiTestStep.WaitUntil, {
				callable: ()=> !!Global.dialogLayer.currentDialog,
				message: "Waiting for More dialog to open",
			})
			addStep(UiTestStep.Invoke, {
				callable: ()=> {
					const dialog = Global.dialogLayer.currentDialog
					const labelItem = findItem(dialog, { text: routeEntryLabel })
					const clickable = _findClickableFromItemOrAncestors(labelItem)
					if (!clickable) {
						throw new Error("Unable to find root navigation item in More dialog: %1".arg(routeEntryLabel))
					}
					return mouseClick(clickable)
				},
				message: "Open root page from More: %1".arg(routeEntryLabel),
			})
			addStep(UiTestStep.WaitUntil, {
				callable: ()=> !Global.mainView.animating && !Global.dialogLayer.currentDialog,
			})
			runSteps(callback)
			return
		}

		addStep(UiTestStep.Invoke, {
			callable: ()=> { return mouseClick(navTarget.clickable) },
			message: "Open root page: %1".arg(routeEntryLabel),
		})
		addStep(UiTestStep.WaitUntil, { callable: ()=> _overlaysIdle() })
		runSteps(callback)
	}

	// Confirm the target QML type was constructed and shown.
	// Stack destinations also wait until the slide is open at x=0 and, for the
	// last push, one settled frame has been presented.
	function _verifyTargetShown() {
		const stackTarget = _expectsStackPage(targetPageUrl)
		if (stackTarget) {
			root._settledPolls = 0
		}
		addStep(UiTestStep.WaitUntil, {
			callable: ()=> stackTarget
				? _settledAndPresented(targetPageUrl)
				: _overlaysIdle() && _targetIsShown(targetPageUrl),
			message: stackTarget
				? "Waiting for target page transition to finish: %1".arg(targetPageUrl)
				: "Waiting for target type to be shown: %1".arg(targetPageUrl),
		})
		addStep(UiTestStep.Invoke, {
			callable: ()=> {
				if (!_targetIsShown(targetPageUrl)) {
					throw new Error("Target type was not constructed/shown: %1".arg(targetPageUrl))
				}
				if (stackTarget && !_hasValidStackPage(targetPageUrl)) {
					throw new Error("Target page URL is set but no valid page object is on the stack: %1"
						.arg(targetPageUrl))
				}
				if (Global.mainView.animating || Global.pageManager.pageStack.animating) {
					throw new Error("Target page '%1' was reached before the page transition finished."
						.arg(targetPageUrl))
				}
				return true
			},
			message: "Target type verified: %1".arg(targetPageUrl),
		})
		if (UiTest.settingValue("CaptureImage", false)) {
			addStep(UiTestStep.CaptureAndCompare, { imageName: _qmlTypeNameFromUrl(targetPageUrl) })
		}
		runSteps()
	}

	// Click each pre-resolved step in order, then verify the target page.
	function _clickRouteStep(index) {
		if (index >= routeSteps.length) {
			_verifyTargetShown()
			return
		}

		const step = routeSteps[index]
		const candidates = (step.values && step.values.length > 0)
			? step.values.join(" | ")
			: "<none>"

		// ListItemComponent rows are created on ListView polish, after !animating. Do not scroll here:
		// WaitUntil polls every 16ms and must not mutate other pages' lists.
		// If the page does not have a list view, then we don't need to wait for it to settle.
		addStep(UiTestStep.WaitUntil, {
			callable: ()=> !!_findClickTarget(Global.mainView.currentPage, step)
				|| _currentPageListViewHasDelegate()
				|| !_currentPageListView(),
			message: "Waiting for route click target: %1 (type: %2)".arg(candidates).arg(step.type),
		})
		runSteps(_clickResolvedTarget, [index])
	}

	function _clickResolvedTarget(index) {
		const step = routeSteps[index]
		const candidates = (step.values && step.values.length > 0)
			? step.values.join(" | ")
			: "<none>"
		const isLastStep = index === routeSteps.length - 1
		const stackStep = step.verify !== "type"
			&& !!step.expectedPage
			&& step.expectedPage.length > 0
		if (stackStep) {
			root._settledPolls = 0
			root._presentedAfterSettled = 0
		}
		// Do not skip a ShownType click just because the type is already
		// visible. That passed a route whose activation control was dead.
		// Portrait BriefSidePanel has no click step. An already-selected
		// Levels tab still has a label, so the click runs.
		const target = _resolveClickTarget(step)
		if (!target) {
			if (step.verify === "type" && step.expectedPage && _targetIsShown(step.expectedPage)) {
				addStep(UiTestStep.Abort, {
					passed: false,
					message: "ShownType '%1' is already visible, but its click target is missing (%2, screenSize: %3)"
						.arg(step.expectedPage)
						.arg(candidates)
						.arg(_screenSizeName()),
				})
				runSteps()
				return
			}
			if (step.verify === "type") {
				_skipRouteStep(index, "action not available in this orientation")
				return
			}
			addStep(UiTestStep.Abort, {
				passed: false,
				message: "Unable to find route click target: %1 (type: %2, screenSize: %3)"
					.arg(candidates).arg(step.type).arg(_screenSizeName()),
			})
			runSteps()
			return
		}

		addStep(UiTestStep.Invoke, {
			callable: ()=> {
				if (isLastStep && stackStep) {
					root._capturingLastPush = true
				}
				return mouseClick(target.clickable)
			},
			message: "Click %1: %2".arg(step.type).arg(target.matchedValue),
		})
		addStep(UiTestStep.WaitUntil, {
			callable: ()=> stackStep
				? _settledAndPresented(step.expectedPage)
				: _overlaysIdle(),
			message: stackStep
				? "Waiting for page transition to finish: %1".arg(step.expectedPage)
				: "Waiting for overlays to settle",
		})

		// Verify we landed on the expected intermediate page or overlay type.
		if (step.expectedPage && step.expectedPage.length > 0) {
			const expectedPage = step.expectedPage
			const stepIndex = index + 1
			const verifyType = step.verify === "type"
			addStep(UiTestStep.WaitUntil, {
				callable: ()=> verifyType
					? _targetIsShown(expectedPage)
					: _hasValidStackPage(expectedPage),
				message: "Waiting for step %1 to show: %2".arg(stepIndex).arg(expectedPage),
			})
			addStep(UiTestStep.Invoke, {
				callable: ()=> {
					if (verifyType) {
						if (!_targetIsShown(expectedPage)) {
							throw new Error("Navigation step %1 did not construct/show '%2'."
								.arg(stepIndex).arg(expectedPage))
						}
						return true
					}
					const actualPage = Global.pageManager.pageStack.topPageUrl
					if (actualPage !== expectedPage) {
						throw new Error("Navigation step %1 opened '%2' instead of expected '%3'. The target page may not be reachable with the current mock configuration."
							.arg(stepIndex).arg(actualPage).arg(expectedPage))
					}
					if (!_hasValidStackPage(expectedPage)) {
						throw new Error("Navigation step %1 reached URL '%2' but no valid page object was pushed."
							.arg(stepIndex).arg(expectedPage))
					}
					if (Global.mainView.animating || Global.pageManager.pageStack.animating || !_stackPushIdle()) {
						throw new Error("Navigation step %1 reached '%2' before the page transition finished."
							.arg(stepIndex).arg(expectedPage))
					}
					return true
				},
				message: "Verify step %1 reached: %2".arg(stepIndex).arg(step.expectedPage),
			})
		}

		runSteps(_clickRouteStep, [index + 1])
	}

	// Entry test: read resolved route settings and execute deterministic navigation clicks.
	function test_target_page() {
		// Already normalized to "/pages/...qml" by UiTestUtils::normalizePageUrl() in C++.
		targetPageUrl = UiTest.settingValue("TargetPage", "").toString()
		routeEntryLabel = UiTest.settingValue("RouteEntryLabel", "").toString()
		routeSteps = _routeStepsAsArray(UiTest.settingValue("RouteSteps", []))
		if (targetPageUrl.length === 0) {
			addStep(UiTestStep.Abort, {
				passed: false,
				message: "No target page specified! Pass --ui-test with a valid page URL or path.",
			})
			runSteps()
			return
		}
		if (routeSteps.length === 0) {
			_openEntryPage(()=> _verifyTargetShown())
			return
		}
		_openEntryPage(()=> _clickRouteStep(0))
	}
}
