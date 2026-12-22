/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS
import Victron.UiTest

// Tests ExtensionManager: the values that it reads from venus-extension-manager, and the requests that it
// writes. Also tests when the review page lets the user confirm. The tests set the values on the
// mock backend, at the paths that venus-extension-manager publishes. ExtensionManagerImpl, the mock
// venus-extension-manager, replies to the requests.
TestCase {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("extensionmanager")
	property ExtensionManager extensionManager
	property var addedApps: []
	property var addedPartnerPacks: []
	// Only used to find objects by their QML id, so it needs no window.
	readonly property UiTestCase uiTestCase: UiTestCase { window: null }

	name: "ExtensionManagerTest"
	when: windowShown
	// TestCase is invisible, so a child cannot take active focus. The key navigation test needs that.
	visible: true

	function setExtensionManagerValue(path, value) {
		MockManager.setValue(serviceUid + path, value)
	}

	function extensionManagerValue(path) {
		return MockManager.value(serviceUid + path)
	}

	function toastTexts() {
		const texts = []
		for (let i = 0; i < ToastModel.rowCount(); ++i) {
			texts.push(ToastModel.data(ToastModel.index(i, 0), ToastModel.ToastRoles.Description))
		}
		return texts
	}

	// Publishes a session, as this GUI's own.
	function setOwnSession(sessionId, action, state) {
		extensionManager.ownSessionId = sessionId
		setExtensionManagerValue("/FileExchange/Session/Id", sessionId)
		setExtensionManagerValue("/FileExchange/Session/Action", action)
		setExtensionManagerValue("/FileExchange/Session/State", state)
	}

	// cleanup() removes the apps that this adds. A corrupt app has an empty AppName.
	function addApp(appId, appName) {
		setExtensionManagerValue("/GxApps/" + appId + "/AppName", appName ?? "")
		addedApps.push(appId)
	}

	// cleanup() removes the partner packs that this adds.
	function addPartnerPack(appId, appName) {
		setExtensionManagerValue("/GxPartnerPack/" + appId + "/AppName", appName)
		addedPartnerPacks.push(appId)
	}

	function appNames() {
		const names = []
		for (let i = 0; i < appsInstantiator.count; ++i) {
			names.push(appsInstantiator.objectAt(i)?.name)
		}
		return names
	}

	Component {
		id: extensionManagerComponent

		ExtensionManager {}
	}

	Component {
		id: pageComponent

		Item {}
	}

	Component {
		id: appsPageComponent

		PageSettingsApps {}
	}

	Component {
		id: reviewPageComponent

		PageSettingsAppReview {
			width: Theme.geometry_screen_width
			height: Theme.geometry_screen_height
		}
	}

	Component {
		id: appPageComponent

		PageSettingsApp {
			width: Theme.geometry_screen_width
			height: Theme.geometry_screen_height
		}
	}

	Component {
		id: uploadButtonComponent

		AppUploadButton {
			width: Theme.geometry_screen_width
			text: "Add app"
			secondaryText: "Add"
			available: true
		}
	}

	Component {
		id: removeDialogComponent

		// The test sets extensionManager when it creates the dialog, instead of binding it, so that the
		// dialog does not get null when cleanup() clears root.extensionManager before the dialog is
		// destroyed.
		AppRemoveDialog {
			appId: "RemoveApp"
			appTitle: "Remove App"
		}
	}

	// Stands in for MainView, with the properties that the pages use.
	Item {
		id: mockMainView

		property Item currentPage
		property bool animating
		property bool allowPageAnimations
	}

	// Stands in for PageManager. The pages that the Apps page pushes are kept above it, as on the
	// page stack.
	QtObject {
		id: mockPageManager

		property var pages: []

		function pushPage(url, properties) {
			const component = url === "/pages/settings/PageSettingsAppReview.qml" ? reviewPageComponent
					: url === "/pages/settings/PageSettingsApp.qml" ? appPageComponent
					: null
			const page = component.createObject(root, properties)
			pages = pages.concat([page])
			mockMainView.currentPage = page
			return page
		}

		// Pops the page, and the pages above it.
		function popToAbovePage(page) {
			const index = pages.indexOf(page)
			const popped = pages.slice(index).reverse()
			pages = pages.slice(0, index)
			mockMainView.currentPage = pages[pages.length - 1] ?? null
			for (const poppedPage of popped) {
				poppedPage.destroy()
			}
		}
	}

	Component {
		id: dialogLayerComponent

		DialogLayer {}
	}

	Instantiator {
		id: appsInstantiator

		model: root.extensionManager ? root.extensionManager.appsModel : null
		delegate: QtObject {
			required property VeQItem item
			readonly property string uid: item.itemParent().uid
			readonly property string name: uid.substring(uid.lastIndexOf("/") + 1)
		}
	}

	SignalSpy {
		id: refusedSpy

		target: root.extensionManager
		signalName: "requestRefused"
	}

	SignalSpy {
		id: appAddedSpy

		target: root.extensionManager
		signalName: "appAdded"
	}

	function initTestCase() {
		// Services.ready waits for the mock setup, which creates ExtensionManagerImpl.
		tryVerify(function() { return Services.ready && !!Services.platform && !!Services.settings }, 20000)
	}

	function init() {
		setExtensionManagerValue("/Mode", VenusOS.ExtensionManager_Mode_Normal)
		setExtensionManagerValue("/FileExchange/Session/Id", "")
		setExtensionManagerValue("/FileExchange/Session/Action", "")
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Idle)
		setExtensionManagerValue("/FileExchange/Session/Review", "")
		setExtensionManagerValue("/FileExchange/Session/ErrorCode", 0)
		setExtensionManagerValue("/FileExchange/Session/CanConfirm", 0)
		setExtensionManagerValue("/FileExchange/Session/CanCancel", 0)
		setExtensionManagerValue("/FileExchange/Session/Transfer/CapabilityRef", "")
		setExtensionManagerValue("/FileExchange/Session/Transfer/Filename", "")
		setExtensionManagerValue("/FileExchange/ControlRequest", "")
		setExtensionManagerValue("/FileExchange/KeepAlive", "")
		setExtensionManagerValue("/FileExchange/Actions/app_install/Available", 1)
		setExtensionManagerValue("/FileExchange/Actions/app_update/Available", 1)
		extensionManager = extensionManagerComponent.createObject(root)
		refusedSpy.clear()
		appAddedSpy.clear()
	}

	function cleanup() {
		for (const appId of addedApps) {
			MockManager.removeValue(serviceUid + "/GxApps/" + appId)
		}
		addedApps = []
		for (const appId of addedPartnerPacks) {
			MockManager.removeValue(serviceUid + "/GxPartnerPack/" + appId)
		}
		addedPartnerPacks = []
		extensionManager.destroy()
		extensionManager = null
		Global.allPagesLoaded = false
		while (ToastModel.count > 0) {
			ToastModel.removeFirst()
		}
	}

	function test_versionAtLeast_data() {
		return [
			{ tag: "same", version: "3.90", minimum: "3.90", expected: true },
			{ tag: "newer", version: "v3.90", minimum: "3.70", expected: true },
			{ tag: "older", version: "3.60", minimum: "v3.70", expected: false },
			{ tag: "numbers, not text", version: "3.100", minimum: "3.90", expected: true },
			{ tag: "beta counts as release", version: "v3.70~20", minimum: "3.70", expected: true },
			{ tag: "fewer numbers", version: "4", minimum: "3.90", expected: true },
			{ tag: "unreadable", version: "unknown", minimum: "3.90", expected: true },
		]
	}

	function test_versionAtLeast(data) {
		compare(extensionManager.versionAtLeast(data.version, data.minimum), data.expected)
	}

	function test_isCompatible() {
		MockManager.setValue(Services.platform.serviceUid + "/Firmware/Installed/Version", "v3.70~20")
		compare(extensionManager.firmwareVersion, "v3.70~20")
		compare(extensionManager.isCompatible("v3.60"), true)
		compare(extensionManager.isCompatible("v3.70"), true)
		compare(extensionManager.isCompatible("v3.80"), false)
		compare(extensionManager.isCompatible(""), true)
	}

	function test_formatSize_data() {
		return [
			{ tag: "bytes", bytes: 999, expected: "999 B" },
			{ tag: "one kilobyte", bytes: 1000, expected: "1.0 kB" },
			{ tag: "kilobytes", bytes: 1536, expected: "1.5 kB" },
			{ tag: "megabytes", bytes: 1258291, expected: "1.3 MB" },
			{ tag: "gigabytes", bytes: 2147483648, expected: "2.1 GB" },
			{ tag: "below 1000 kB when rounded", bytes: 999949, expected: "999.9 kB" },
			{ tag: "1000 kB when rounded", bytes: 999950, expected: "1.0 MB" },
			{ tag: "1000 MB when rounded", bytes: 999999950, expected: "1.0 GB" },
		]
	}

	function test_formatSize(data) {
		compare(extensionManager.formatSize(data.bytes), data.expected)
	}

	function test_isVictronCompany_data() {
		return [
			{ tag: "Victron Energy", company: "Victron Energy", expected: true },
			{ tag: "case and spaces", company: " victron ENERGY ", expected: true },
			{ tag: "other company", company: "Acme Marine Electronics", expected: false },
			{ tag: "no company", company: "", expected: false },
		]
	}

	function test_isVictronCompany(data) {
		compare(extensionManager.isVictronCompany(data.company), data.expected)
	}

	function test_parseReview() {
		verify(!extensionManager.parseReview("").valid)
		verify(!extensionManager.parseReview("null").valid)

		const review = extensionManager.parseReview(JSON.stringify({
			"AppName": "Acme Boats",
			"Version": "2.1.0",
			"appSize": "1258291",
			"Components": "3",
			"Company": 42
		}))
		verify(review.valid)
		compare(review.appName, "Acme Boats")
		compare(review.version, "2.1.0")
		compare(review.appSize, 1258291)
		compare(review.components, 3)
		// A value of the wrong type, or a missing value, is empty.
		compare(review.company, "")
		compare(review.installedVersion, "")

		// A Components number that does not fit in an int is 0.
		compare(extensionManager.parseReview(JSON.stringify({ "Components": 4294967297 })).components, 0)
	}

	function test_websiteUrl_data() {
		return [
			{ tag: "empty", website: "", expected: "" },
			{ tag: "host", website: "acme-marine.example", expected: "https://acme-marine.example" },
			{ tag: "http", website: "http://acme.example/help", expected: "http://acme.example/help" },
			{ tag: "host and port", website: "acme.example:8080/help", expected: "https://acme.example:8080/help" },
			{ tag: "email", website: "help@acme.example", expected: "" },
			{ tag: "other scheme", website: "javascript:alert(1)", expected: "" },
			{ tag: "quote", website: "https://acme.example/\"x", expected: "" },
			{ tag: "space", website: "https://acme.example/a b", expected: "" },
			{ tag: "entity", website: "https://acme.example/&#x202E;lmth.evil", expected: "" },
			{ tag: "right-to-left override", website: "https://acme.example/\u202Elmth.evil", expected: "" },
			{ tag: "zero width space", website: "https://acme.example/\u200Bhelp", expected: "" },
			{ tag: "byte order mark", website: "https://acme.example/\uFEFFhelp", expected: "" },
			{ tag: "control character", website: "https://acme.example/\u0007help", expected: "" },
		]
	}

	function test_websiteUrl(data) {
		compare(extensionManager.websiteUrl(data.website), data.expected)
	}

	function test_appsSortedByTitle() {
		addApp("zulu", "Alpha app")
		addApp("alpha", "Zulu app")
		// A corrupt app has an empty AppName, so it is sorted by its AppId.
		addApp("middle")
		tryCompare(appsInstantiator, "count", 3)
		tryVerify(function() { return JSON.stringify(appNames()) === JSON.stringify(["zulu", "middle", "alpha"]) },
				1000, "apps: " + JSON.stringify(appNames()))
	}

	function test_startInstall() {
		verify(extensionManager.canStartInstall)
		extensionManager.startInstall()
		const request = JSON.parse(extensionManagerValue("/FileExchange/Request"))
		compare(request.action, "app-install")
		compare(JSON.stringify(request.parameters), "{}")
		verify(request.requestId.length > 0)

		tryCompare(extensionManager, "requestPending", false)
		compare(refusedSpy.count, 0)
		verify(extensionManager.sessionId.length > 0)
		compare(extensionManager.ownSessionId, extensionManager.sessionId)
		compare(extensionManager.isOwnSession, true)
		compare(extensionManager.ownSessionStarting, false)
		compare(extensionManager.isAppSession, true)
		compare(extensionManager.isUpdate, false)
		compare(extensionManager.sessionActive, true)
		compare(extensionManager.canStartInstall, false)

		const sessionId = extensionManager.sessionId
		extensionManager.cancel()
		const control = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(control.sessionId, sessionId)
		compare(control.command, "cancel")
		compare(extensionManager.sessionState, VenusOS.FileExchange_State_Cancelled)
		compare(extensionManager.sessionEnded, true)

		// This GUI's own session is dismissed when it has ended.
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		const dismiss = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(dismiss.sessionId, sessionId)
		compare(dismiss.command, "dismiss")
		compare(extensionManager.sessionId, "")
		compare(refusedSpy.count, 0)
	}

	function test_startRefused() {
		setExtensionManagerValue("/Mode", VenusOS.ExtensionManager_Mode_SafeMode)
		compare(extensionManager.canStartUpdate, false)
		extensionManager.startUpdate("AcmeBoats")
		const request = JSON.parse(extensionManagerValue("/FileExchange/Request"))
		compare(request.action, "app-update")
		compare(request.parameters.name, "AcmeBoats")

		tryCompare(refusedSpy, "count", 1)
		compare(refusedSpy.signalArguments[0][0], VenusOS.ExtensionManager_Error_SafeMode)
		compare(extensionManager.requestPending, false)
		compare(extensionManager.ownSessionId, "")
		// The toast does not need the Apps page, as the reply may come after the page has closed.
		compare(toastTexts(), [extensionManager.errorText(VenusOS.ExtensionManager_Error_SafeMode)])
	}

	function test_otherSession() {
		const appsPage = appsPageComponent.createObject(root)
		try {
			// A session that another GUI started.
			setExtensionManagerValue("/FileExchange/Session/Id", "other-session")
			setExtensionManagerValue("/FileExchange/Session/Action", "app-update")
			setExtensionManagerValue("/FileExchange/Session/CanConfirm", 1)
			setExtensionManagerValue("/FileExchange/Session/CanCancel", 1)
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
			compare(extensionManager.isOwnSession, false)
			compare(extensionManager.isUpdate, true)
			compare(extensionManager.canStartInstall, false)
			compare(appsPage.sessionShown, false)
			compare(appsPage.unavailableText(false), qsTrId("pagesettingsapps_other_session"))

			// Only the GUI that started the session acts on it.
			extensionManager.confirm()
			extensionManager.cancel()
			compare(extensionManagerValue("/FileExchange/ControlRequest"), "")
			compare(extensionManager.isOwnSession, false)

			// Until the other GUI dismisses its ended session, a new one cannot be started.
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Cancelled)
			wait(50)
			compare(extensionManager.sessionState, VenusOS.FileExchange_State_Cancelled)
			compare(extensionManagerValue("/FileExchange/ControlRequest"), "")
			compare(appsPage.unavailableText(false), qsTrId("pagesettingsapps_busy"))
			compare(refusedSpy.count, 0)
		} finally {
			appsPage.destroy()
		}
	}

	function test_keepAlive() {
		// Another GUI's session is not kept alive by this GUI.
		setExtensionManagerValue("/FileExchange/Session/Id", "other-session")
		setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Waiting)
		compare(extensionManagerValue("/FileExchange/KeepAlive"), "")
		compare(ExtensionManagerTestHelper.keepAliveRunning(extensionManager), false)

		// This GUI's own session is kept alive at once, and then every second, while it waits for
		// the file.
		setOwnSession("own-session", "app-install", VenusOS.FileExchange_State_Waiting)
		const first = extensionManagerValue("/FileExchange/KeepAlive")
		compare(JSON.parse(first).sessionId, "own-session")
		tryVerify(function() { return root.extensionManagerValue("/FileExchange/KeepAlive") !== first }, 2000)
		compare(JSON.parse(extensionManagerValue("/FileExchange/KeepAlive")).sessionId, "own-session")

		// While the file is received, the file keeps the session alive.
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Receiving)
		compare(ExtensionManagerTestHelper.keepAliveRunning(extensionManager), false)
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
		compare(ExtensionManagerTestHelper.keepAliveRunning(extensionManager), true)
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Processing)
		compare(ExtensionManagerTestHelper.keepAliveRunning(extensionManager), false)
	}

	function test_replyTakenWhenSequenceChanges() {
		// The reply is published before the request is known, such as when the reply comes
		// before its sequence. It is taken when the sequence changes.
		setExtensionManagerValue("/FileExchange/RequestReply",
				JSON.stringify({ "requestId": "sequence-request", "result": 1, "sessionId": "sequence-session" }))
		compare(extensionManager.ownSessionId, "")
		ExtensionManagerTestHelper.setPendingRequests(extensionManager, ["sequence-request"])
		setExtensionManagerValue("/FileExchange/RequestSequence", (extensionManagerValue("/FileExchange/RequestSequence") ?? 0) + 1)
		compare(extensionManager.ownSessionId, "sequence-session")
		compare(extensionManager.requestPending, false)
	}

	function test_sessionReview() {
		setExtensionManagerValue("/FileExchange/Session/Id", "other-session")
		setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Acme Boats" }))
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
		compare(extensionManager.sessionReview.appName, "Acme Boats")

		// The review is kept while the session lasts, after venus-extension-manager clears it.
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Processing)
		setExtensionManagerValue("/FileExchange/Session/Review", "")
		verify(!extensionManager.review.valid)
		compare(extensionManager.sessionReview.appName, "Acme Boats")

		setExtensionManagerValue("/FileExchange/Session/Id", "next-session")
		verify(!extensionManager.sessionReview.valid)
	}

	function test_lateReply() {
		// The mock replies to a start request at once, so a request that it has not seen is made
		// to wait for its reply, and to time out.
		ExtensionManagerTestHelper.setPendingRequests(extensionManager, ["late-request"])
		ExtensionManagerTestHelper.restartRequestTimeout(extensionManager, 10)
		compare(extensionManager.requestPending, true)
		compare(extensionManager.canStartInstall, false)
		tryCompare(extensionManager, "requestPending", false)
		compare(extensionManager.canStartInstall, true)

		// The user tries again, and venus-extension-manager refuses the new request.
		setExtensionManagerValue("/Mode", VenusOS.ExtensionManager_Mode_SafeMode)
		extensionManager.startInstall()
		tryCompare(refusedSpy, "count", 1)
		compare(extensionManager.requestPending, false)

		// A reply to the first request that comes after the time-out, and after the new request,
		// is still handled.
		setExtensionManagerValue("/FileExchange/Session/Id", "late-session")
		setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Preparing)
		compare(extensionManager.isOwnSession, false)
		setExtensionManagerValue("/FileExchange/RequestReply",
				JSON.stringify({ "requestId": "late-request", "result": 1, "sessionId": "late-session" }))
		compare(extensionManager.ownSessionId, "late-session")
		compare(extensionManager.isOwnSession, true)
		compare(refusedSpy.count, 1)
	}

	function test_lateReplyWhileNewRequestPending() {
		ExtensionManagerTestHelper.setPendingRequests(extensionManager, ["older-request", "newer-request"])
		setExtensionManagerValue("/FileExchange/RequestReply",
				JSON.stringify({ "requestId": "older-request", "result": 1, "sessionId": "older-session" }))
		compare(extensionManager.ownSessionId, "older-session")
		compare(extensionManager.requestPending, true)
		compare(ExtensionManagerTestHelper.requestIds(extensionManager), ["newer-request"])
	}

	function test_lateReplyAfterNewerRequestSucceeded() {
		ExtensionManagerTestHelper.setPendingRequests(extensionManager, ["first-request", "second-request"])
		setExtensionManagerValue("/FileExchange/RequestReply",
				JSON.stringify({ "requestId": "second-request", "result": 1, "sessionId": "second-session" }))
		compare(extensionManager.ownSessionId, "second-session")
		compare(extensionManager.requestPending, false)
		compare(ExtensionManagerTestHelper.requestIds(extensionManager), [])

		// A reply to the older request that comes later does not replace the newer session.
		setExtensionManagerValue("/FileExchange/RequestReply",
				JSON.stringify({ "requestId": "first-request", "result": 1, "sessionId": "first-session" }))
		compare(extensionManager.ownSessionId, "second-session")
	}

	function test_lateRefusal() {
		function refuse(requestId) {
			root.setExtensionManagerValue("/FileExchange/RequestReply",
					JSON.stringify({ "requestId": requestId, "result": 0, "errorCode": VenusOS.ExtensionManager_Error_Busy }))
		}
		ExtensionManagerTestHelper.setPendingRequests(extensionManager,
				["first-request", "second-request", "third-request"], "third-request")

		// The refusal of an older request, while the newest request waits for its reply, is only
		// logged.
		refuse("first-request")
		compare(refusedSpy.count, 0)
		compare(extensionManager.requestPending, true)
		compare(ExtensionManagerTestHelper.requestIds(extensionManager), ["second-request", "third-request"])

		// The refusal of the newest request is handled. The refusal of an older request that
		// comes after it is only logged.
		refuse("third-request")
		compare(refusedSpy.count, 1)
		compare(extensionManager.requestPending, false)
		refuse("second-request")
		compare(refusedSpy.count, 1)
		compare(ExtensionManagerTestHelper.requestIds(extensionManager), [])
	}

	function test_unusedSessionDismissed_data() {
		return [
			{ tag: "active", state: VenusOS.FileExchange_State_Waiting, canCancel: 1 },
			{ tag: "ended", state: VenusOS.FileExchange_State_Cancelled, canCancel: 0 },
		]
	}

	// In a browser, a session whose file is no longer chosen is not this GUI's own, but this GUI
	// still dismisses it, so that another session can be started.
	function test_unusedSessionDismissed(data) {
		setExtensionManagerValue("/FileExchange/Session/Id", "unused-session")
		setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
		setExtensionManagerValue("/FileExchange/Session/CanCancel", data.canCancel)
		setExtensionManagerValue("/FileExchange/Session/State", data.state)
		ExtensionManagerTestHelper.cancelUnusedSession(extensionManager, "unused-session")
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		const dismiss = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(dismiss.sessionId, "unused-session")
		compare(dismiss.command, "dismiss")
		compare(extensionManager.isOwnSession, false)
		compare(refusedSpy.count, 0)
	}

	// The unused session is still there after the dismiss, as if venus-extension-manager had refused it, or
	// the request had been lost.
	function test_unusedSessionDismissRetried() {
		function publishEndedSession(sessionId) {
			root.setExtensionManagerValue("/FileExchange/Session/Id", sessionId)
			root.setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
			root.setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Cancelled)
		}

		ExtensionManagerTestHelper.setDismissRetryInterval(extensionManager, 10)
		publishEndedSession("unused-session")
		ExtensionManagerTestHelper.cancelUnusedSession(extensionManager, "unused-session")
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		const dismiss = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(dismiss.command, "dismiss")

		publishEndedSession("unused-session")
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		const retry = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(retry.sessionId, "unused-session")
		compare(retry.command, "dismiss")
		verify(retry.requestId !== dismiss.requestId)
		compare(refusedSpy.count, 0)

		// Another GUI's session is not dismissed, now or later.
		publishEndedSession("other-session")
		extensionManager.dismiss()
		compare(ExtensionManagerTestHelper.dismissRetryRunning(extensionManager), false)
		wait(50)
		compare(extensionManager.sessionId, "other-session")
		compare(JSON.parse(extensionManagerValue("/FileExchange/ControlRequest")).requestId, retry.requestId)
	}

	function test_startWaitsForOwnSession() {
		function succeed(requestId, sessionId) {
			ExtensionManagerTestHelper.setPendingRequests(extensionManager, [requestId], requestId)
			root.setExtensionManagerValue("/FileExchange/RequestReply",
					JSON.stringify({ "requestId": requestId, "result": 1, "sessionId": sessionId }))
			compare(extensionManager.requestPending, false)
		}

		// After a successful reply, another session cannot be started until the reply's session has
		// been published.
		succeed("own-request", "own-session")
		compare(extensionManager.ownSessionStarting, true)
		compare(extensionManager.canStartInstall, false)
		compare(extensionManager.canStartUpdate, false)
		setOwnSession("own-session", "app-install", VenusOS.FileExchange_State_Waiting)
		compare(extensionManager.ownSessionStarting, false)

		// Another GUI's session does not count as this GUI's session starting, so a session can be
		// started once it has ended.
		setExtensionManagerValue("/FileExchange/Session/Id", "other-session")
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Waiting)
		compare(extensionManager.ownSessionStarting, false)
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Idle)
		compare(extensionManager.canStartInstall, true)

		// A session that is not published is no longer waited for after the time-out.
		ExtensionManagerTestHelper.setOwnSessionTimeout(extensionManager, 10)
		succeed("lost-request", "lost-session")
		compare(extensionManager.canStartInstall, false)
		tryCompare(extensionManager, "ownSessionStarting", false)
		compare(extensionManager.canStartInstall, true)
	}

	function test_confirmWaitsForReview() {
		setExtensionManagerValue("/FileExchange/Session/CanConfirm", 1)
		setExtensionManagerValue("/FileExchange/Session/Id", "confirm-session")
		setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
		const appsPage = appsPageComponent.createObject(root)
		const reviewPage = reviewPageComponent.createObject(root, { "appsPage": appsPage })
		try {
			const confirmButton = uiTestCase.objectForName(reviewPage, "confirmButton")
			verify(confirmButton)
			compare(confirmButton.interactive, false)

			setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Confirm App" }))
			compare(confirmButton.interactive, true)
		} finally {
			// The review page goes first, as it uses the Apps page.
			reviewPage.destroy()
			appsPage.destroy()
		}
	}

	// The file is not trusted yet, so its website is shown as text, even when it could be opened.
	function test_reviewShowsWebsite() {
		setExtensionManagerValue("/FileExchange/Session/Id", "website-session")
		setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
		setExtensionManagerValue("/FileExchange/Session/Review",
				JSON.stringify({ "AppName": "Website App", "Website": "https://acme.example/help" }))
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
		const appsPage = appsPageComponent.createObject(root)
		const reviewPage = reviewPageComponent.createObject(root, { "appsPage": appsPage })
		try {
			let website = null
			tryVerify(function() {
				website = findItem(reviewPage, item => item.text === CommonWords.website)
				return website !== null
			})
			compare(website.secondaryText, "https://acme.example/help")
		} finally {
			// The review page goes first, as it uses the Apps page.
			reviewPage.destroy()
			appsPage.destroy()
		}
	}

	function test_incompatibleAppCanBeUpdated() {
		const firmwareVersionUid = Services.platform.serviceUid + "/Firmware/Installed/Version"
		const firmwareVersion = MockManager.value(firmwareVersionUid)
		MockManager.setValue(firmwareVersionUid, "v3.70")
		addApp("NewerApp", "Newer App")
		setExtensionManagerValue("/GxApps/NewerApp/MinVenusOs", "v9.00")
		const appsPage = appsPageComponent.createObject(root)
		const appPage = appPageComponent.createObject(root, { "appsPage": appsPage, "appId": "NewerApp" })
		try {
			compare(appPage.compatible, false)
			tryVerify(function() { return !!uiTestCase.objectForName(appPage, "updateButton") })
		} finally {
			// The app page goes first, as it uses the Apps page. Both are destroyed before
			// cleanup() removes the app, as the app page uses the app's values.
			appPage.destroy()
			appsPage.destroy()
			wait(0)
			MockManager.setValue(firmwareVersionUid, firmwareVersion)
		}
	}

	// A corrupt app can only be removed, and the Remove button's caption says why.
	function test_corruptAppCanOnlyBeRemoved() {
		function enabledSwitch(page) {
			return root.findItem(page, function(item) { return item.text === CommonWords.enabled })
		}

		addApp("CorruptApp")
		setExtensionManagerValue("/GxApps/CorruptApp/Corrupt", 1)
		const appsPage = appsPageComponent.createObject(root)
		const appPage = appPageComponent.createObject(root, { "appsPage": appsPage, "appId": "CorruptApp" })
		try {
			tryVerify(function() { return !!uiTestCase.objectForName(appPage, "removeButton") })
			const removeButton = uiTestCase.objectForName(appPage, "removeButton")
			compare(removeButton.interactive, true)
			compare(removeButton.contentItem.caption, qsTrId("pagesettingsapp_corrupt"))
			compare(enabledSwitch(appPage), null)

			setExtensionManagerValue("/GxApps/CorruptApp/Corrupt", 0)
			tryVerify(function() { return !!enabledSwitch(appPage) })
			compare(removeButton.contentItem.caption, "")
		} finally {
			// The app page goes first, as it uses the Apps page. Both are destroyed before
			// cleanup() removes the app, as the app page uses the app's values.
			appPage.destroy()
			appsPage.destroy()
			wait(0)
		}
	}

	function test_removeNeedsInstallerAccess() {
		addApp("RemoveApp", "Remove App")
		setExtensionManagerValue("/GxApps/RemoveApp/Remove", 0)
		const accessLevelUid = Services.settings.accessLevel.uid
		const accessLevel = MockManager.value(accessLevelUid)
		const dialog = removeDialogComponent.createObject(root, { "extensionManager": extensionManager })
		try {
			MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_Installer)
			tryCompare(dialog, "canAccept", true)

			// The access level is lowered, such as on another display, while the dialog is open.
			MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_User)
			tryCompare(dialog, "canAccept", false)
			dialog.handleAccept()
			compare(extensionManagerValue("/GxApps/RemoveApp/Remove"), 0)
		} finally {
			dialog.destroy()
			MockManager.setValue(accessLevelUid, accessLevel)
		}
	}

	// venus-extension-manager refuses to remove an app while a session is active.
	function test_removeDuringSession() {
		addApp("RemoveApp", "Remove App")
		setExtensionManagerValue("/GxApps/RemoveApp/Remove", 0)
		const accessLevelUid = Services.settings.accessLevel.uid
		const accessLevel = MockManager.value(accessLevelUid)
		MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_Installer)
		const appsPage = appsPageComponent.createObject(root)
		const appPage = appPageComponent.createObject(root, { "appsPage": appsPage, "appId": "RemoveApp" })
		const dialog = removeDialogComponent.createObject(root, { "extensionManager": extensionManager })
		try {
			tryVerify(function() { return !!uiTestCase.objectForName(appPage, "removeButton") })
			const removeButton = uiTestCase.objectForName(appPage, "removeButton")
			compare(removeButton.interactive, true)
			tryCompare(dialog, "canAccept", true)

			// A session that another GUI started.
			setExtensionManagerValue("/FileExchange/Session/Id", "other-session")
			setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
			compare(removeButton.interactive, false)
			compare(removeButton.contentItem.caption, qsTrId("pagesettingsapps_other_session"))
			compare(dialog.canAccept, false)
			dialog.handleAccept()
			compare(extensionManagerValue("/GxApps/RemoveApp/Remove"), 0)

			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Cancelled)
			compare(removeButton.contentItem.caption, qsTrId("pagesettingsapps_busy"))

			// This GUI's own session. The pages use Services.extensionManager.
			Services.extensionManager.ownSessionId = "own-session"
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Processing)
			setExtensionManagerValue("/FileExchange/Session/Id", "own-session")
			compare(removeButton.interactive, false)
			compare(removeButton.contentItem.caption, qsTrId("pagesettingsapp_session_active"))

			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Idle)
			compare(removeButton.interactive, true)
			compare(removeButton.contentItem.caption, "")
			compare(dialog.canAccept, true)
		} finally {
			dialog.destroy()
			// The app page goes first, as it uses the Apps page.
			appPage.destroy()
			appsPage.destroy()
			wait(0)
			Services.extensionManager.ownSessionId = ""
			MockManager.setValue(accessLevelUid, accessLevel)
		}
	}

	// Apps can be removed in safe mode, but not while venus-extension-manager is locked or not running.
	function test_removeNeedsExtensionManager() {
		addApp("RemoveApp", "Remove App")
		setExtensionManagerValue("/GxApps/RemoveApp/Remove", 0)
		const accessLevelUid = Services.settings.accessLevel.uid
		const accessLevel = MockManager.value(accessLevelUid)
		MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_Installer)
		const appsPage = appsPageComponent.createObject(root)
		const appPage = appPageComponent.createObject(root, { "appsPage": appsPage, "appId": "RemoveApp" })
		const dialog = removeDialogComponent.createObject(root, { "extensionManager": extensionManager })
		try {
			tryVerify(function() { return !!uiTestCase.objectForName(appPage, "removeButton") })
			const removeButton = uiTestCase.objectForName(appPage, "removeButton")
			tryCompare(dialog, "canAccept", true)

			setExtensionManagerValue("/Mode", VenusOS.ExtensionManager_Mode_SafeMode)
			compare(removeButton.interactive, true)
			compare(dialog.canAccept, true)

			// venus-extension-manager is locked, or stops, while the dialog is open.
			const modes = [
				{ "mode": VenusOS.ExtensionManager_Mode_Locked, "caption": qsTrId("pagesettingsapps_locked") },
				{ "mode": undefined, "caption": qsTrId("pagesettingsapps_not_running") }
			]
			for (const mode of modes) {
				setExtensionManagerValue("/Mode", mode.mode)
				compare(removeButton.interactive, false)
				compare(removeButton.contentItem.caption, mode.caption)
				compare(dialog.canAccept, false)
				dialog.handleAccept()
				compare(extensionManagerValue("/GxApps/RemoveApp/Remove"), 0)
			}

			setExtensionManagerValue("/Mode", VenusOS.ExtensionManager_Mode_Normal)
			compare(removeButton.interactive, true)
			compare(dialog.canAccept, true)
		} finally {
			dialog.destroy()
			// The app page goes first, as it uses the Apps page.
			appPage.destroy()
			appsPage.destroy()
			wait(0)
			MockManager.setValue(accessLevelUid, accessLevel)
		}
	}

	function test_resultShownWhenUiShown() {
		const text = qsTrId("extensionmanager_added").arg("Acme Boats")
		compare(Global.allPagesLoaded, false)
		verify(Global.startupPhase !== VenusOS.Startup_Phase_Running)

		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Acme Boats" }))
		setOwnSession("added-session", "app-install", VenusOS.FileExchange_State_Review)
		setExtensionManagerValue("/FileExchange/Session/Review", "")
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Complete)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		compare(JSON.parse(extensionManagerValue("/FileExchange/ControlRequest")).command, "dismiss")

		// The app is found by its AppName once it is listed.
		compare(appAddedSpy.count, 0)
		addApp("AcmeBoats", "Acme Boats")
		tryCompare(appAddedSpy, "count", 1)
		compare(appAddedSpy.signalArguments[0][0], "AcmeBoats")

		// The toast waits until the UI is shown, such as after the UI was reloaded.
		verify(toastTexts().indexOf(text) < 0)
		Global.allPagesLoaded = true
		compare(Global.startupPhase, VenusOS.Startup_Phase_Running)
		verify(toastTexts().indexOf(text) >= 0, "toasts: " + JSON.stringify(toastTexts()))
	}

	function test_partnerPackAdded() {
		Global.allPagesLoaded = true
		const text = qsTrId("extensionmanager_partner_pack_added").arg("Acme Look")
		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Acme Look" }))
		setExtensionManagerValue("/FileExchange/Session/Transfer/Filename", "acme-look-1.0.0.gx-partner-pack")
		setOwnSession("partner-pack-session", "app-install", VenusOS.FileExchange_State_Review)
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Complete)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		verify(toastTexts().indexOf(text) >= 0, "toasts: " + JSON.stringify(toastTexts()))
		compare(appAddedSpy.count, 0)
	}

	function test_partnerPack() {
		compare(extensionManager.partnerPackInstalled, false)
		compare(extensionManager.fileTypes(false), ".gx-app,.gx-partner-pack")
		compare(extensionManager.fileTypes(true), ".gx-app")

		// Only one partner pack can be installed, and it is not listed with the apps.
		addPartnerPack("AcmeLook", "Acme Look")
		tryCompare(extensionManager, "partnerPackInstalled", true)
		compare(extensionManager.fileTypes(false), ".gx-app")
		compare(appsInstantiator.count, 0)
	}

	function test_failureText() {
		const code = VenusOS.ExtensionManager_Error_AlreadyInstalled
		compare(extensionManager.failureText(code, "acme-look-1.0.0.gx-partner-pack"),
				qsTrId("extensionmanager_error_partner_pack_installed"))
		compare(extensionManager.failureText(code, "acme-boats-1.0.0.gx-app"), extensionManager.errorText(code))
		compare(extensionManager.failureText(VenusOS.ExtensionManager_Error_ChecksumMismatch, "acme-look-1.0.0.gx-partner-pack"),
				extensionManager.errorText(VenusOS.ExtensionManager_Error_ChecksumMismatch))
	}

	function test_enabledAppCount() {
		addApp("first", "First")
		addApp("second", "Second")
		setExtensionManagerValue("/GxApps/first/Enable", 1)
		setExtensionManagerValue("/GxApps/second/Enable", 0)
		tryCompare(extensionManager, "enabledAppCount", 1)
		setExtensionManagerValue("/GxApps/second/Enable", 1)
		tryCompare(extensionManager, "enabledAppCount", 2)

		// A partner pack is not counted.
		addPartnerPack("AcmeLook", "Acme Look")
		setExtensionManagerValue("/GxPartnerPack/AcmeLook/Enable", 1)
		wait(50)
		compare(extensionManager.enabledAppCount, 2)

		MockManager.removeValue(serviceUid + "/GxApps/first")
		addedApps = addedApps.filter(appId => appId !== "first")
		tryCompare(extensionManager, "enabledAppCount", 1)
	}

	function test_failedSession() {
		Global.allPagesLoaded = true
		const page = pageComponent.createObject(root)
		extensionManager.appsPage = page
		setExtensionManagerValue("/FileExchange/Session/ErrorCode", VenusOS.ExtensionManager_Error_AlreadyInstalled)
		setOwnSession("failed-session", "app-install", VenusOS.FileExchange_State_Failed)
		const text = qsTrId("extensionmanager_add_failed").arg(extensionManager.errorText(VenusOS.ExtensionManager_Error_AlreadyInstalled))

		// While the Apps page exists, the page shows why the session failed.
		wait(50)
		compare(extensionManager.sessionState, VenusOS.FileExchange_State_Failed)
		verify(toastTexts().indexOf(text) < 0)

		// When the page has gone, the session is dismissed, and a toast says why it failed.
		page.destroy()
		tryCompare(extensionManager, "appsPage", null)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		compare(JSON.parse(extensionManagerValue("/FileExchange/ControlRequest")).command, "dismiss")
		verify(toastTexts().indexOf(text) >= 0, "toasts: " + JSON.stringify(toastTexts()))
	}

	// The session is still there after the dismiss, as if venus-extension-manager had refused it, or the
	// request had been lost.
	function test_dismissRetried() {
		Global.allPagesLoaded = true
		ExtensionManagerTestHelper.setDismissRetryInterval(extensionManager, 10)
		const text = qsTrId("extensionmanager_updated").arg("Acme Boats")
		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Acme Boats" }))
		setOwnSession("stuck-session", "app-update", VenusOS.FileExchange_State_Review)
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Complete)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		const dismiss = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(dismiss.command, "dismiss")

		setOwnSession("stuck-session", "app-update", VenusOS.FileExchange_State_Complete)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		const retry = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
		compare(retry.sessionId, "stuck-session")
		compare(retry.command, "dismiss")
		verify(retry.requestId !== dismiss.requestId)
		// The result is shown only once.
		compare(toastTexts().filter(toast => toast === text).length, 1)
		compare(refusedSpy.count, 0)
	}

	// The session is still there after every dismiss, as if venus-extension-manager always refused it.
	function test_dismissRetriesLimited() {
		ExtensionManagerTestHelper.setDismissRetryInterval(extensionManager, 10)
		setOwnSession("stuck-session", "app-install", VenusOS.FileExchange_State_Cancelled)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		let requestId = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest")).requestId

		for (let i = 0; i < 6; ++i) {
			setOwnSession("stuck-session", "app-install", VenusOS.FileExchange_State_Cancelled)
			tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
			const retry = JSON.parse(extensionManagerValue("/FileExchange/ControlRequest"))
			compare(retry.command, "dismiss")
			verify(retry.requestId !== requestId)
			requestId = retry.requestId
		}

		setOwnSession("stuck-session", "app-install", VenusOS.FileExchange_State_Cancelled)
		compare(ExtensionManagerTestHelper.dismissRetryRunning(extensionManager), false)
		wait(50)
		compare(extensionManager.sessionState, VenusOS.FileExchange_State_Cancelled)
		compare(JSON.parse(extensionManagerValue("/FileExchange/ControlRequest")).requestId, requestId)
	}

	function test_uploadUrl() {
		const networkUid = Services.platform.serviceUid + "/Network/Services"
		const securityUid = Services.settings.serviceUid + "/Settings/System/SecurityProfile"
		MockManager.setValue(networkUid, JSON.stringify({
			"ethernet": { "eth0": { "Address": "192.168.1.5", "State": "ready" } },
			"wifi": {}
		}))
		MockManager.setValue(securityUid, VenusOS.Security_Profile_Weak)
		compare(extensionManager.uploadUrl, "")
		setExtensionManagerValue("/FileExchange/Session/Transfer/CapabilityRef", "abc/def")
		compare(extensionManager.gxAddress, "192.168.1.5")
		compare(extensionManager.uploadUrl, "http://192.168.1.5/exchange/abc%2Fdef")

		MockManager.setValue(securityUid, VenusOS.Security_Profile_Secured)
		compare(extensionManager.uploadUrl, "https://192.168.1.5/exchange/abc%2Fdef")

		// There is no address when the GX device is not connected to a network.
		MockManager.setValue(networkUid, JSON.stringify({
			"ethernet": { "eth0": { "Address": "192.168.1.5", "State": "idle" } }
		}))
		compare(extensionManager.gxAddress, "")
		compare(extensionManager.uploadUrl, "")
	}

	function test_addedAppIsNewlyListed() {
		// An app with the same name as the app that is added is listed already.
		addApp("OldBoats", "Acme Boats")
		tryCompare(appsInstantiator, "count", 1)
		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Acme Boats" }))
		setOwnSession("added-session", "app-install", VenusOS.FileExchange_State_Review)
		// CanConfirm is 0, so ExtensionManagerImpl refuses the confirm, and the test publishes the
		// result itself.
		extensionManager.confirm()
		setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Complete)
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		wait(50)
		compare(appAddedSpy.count, 0)

		addApp("NewBoats", "Acme Boats")
		tryCompare(appAddedSpy, "count", 1)
		compare(appAddedSpy.signalArguments[0][0], "NewBoats")
	}

	function test_notEnoughStorage() {
		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Large App" }))
		setOwnSession("storage-session", "app-install", VenusOS.FileExchange_State_Review)
		const appsPage = appsPageComponent.createObject(root)
		const reviewPage = reviewPageComponent.createObject(root, { "appsPage": appsPage })
		try {
			const confirmButton = uiTestCase.objectForName(reviewPage, "confirmButton")
			verify(confirmButton)
			compare(confirmButton.interactive, false)
			compare(confirmButton.contentItem.caption, extensionManager.errorText(VenusOS.ExtensionManager_Error_NoSpace))

			setExtensionManagerValue("/FileExchange/Session/CanConfirm", 1)
			compare(confirmButton.interactive, true)
			compare(confirmButton.contentItem.caption, "")
		} finally {
			// The review page goes first, as it uses the Apps page.
			reviewPage.destroy()
			appsPage.destroy()
		}
	}

	function test_notEnoughStorageAfterConfirm() {
		setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Large App" }))
		setOwnSession("storage-session", "app-install", VenusOS.FileExchange_State_Review)
		compare(extensionManager.notEnoughStorage, true)

		// Once the session is confirmed, a CanConfirm of 0 does not mean that there is not enough
		// storage.
		extensionManager.confirm()
		compare(extensionManager.notEnoughStorage, false)
	}

	function test_removedToast() {
		const text = qsTrId("extensionmanager_removed").arg("Acme Boats")
		addApp("AcmeBoats", "Acme Boats")
		tryCompare(appsInstantiator, "count", 1)
		extensionManager.watchRemoval("AcmeBoats", "Acme Boats")
		wait(50)
		verify(toastTexts().indexOf(text) < 0)

		// The toast waits until the app is no longer listed, and the UI is shown.
		setExtensionManagerValue("/GxApps/AcmeBoats/Remove", 1)
		tryCompare(appsInstantiator, "count", 0)
		addedApps = addedApps.filter(appId => appId !== "AcmeBoats")
		wait(50)
		verify(toastTexts().indexOf(text) < 0)
		Global.allPagesLoaded = true
		compare(Global.startupPhase, VenusOS.Startup_Phase_Running)
		verify(toastTexts().indexOf(text) >= 0, "toasts: " + JSON.stringify(toastTexts()))
	}

	function test_uploadRefused_data() {
		return [
			{ tag: "too large", status: 413 },
			{ tag: "not enough storage", status: 507 },
			{ tag: "other", status: 500 },
		]
	}

	function test_uploadRefused(data) {
		const maxSizePath = "/FileExchange/Actions/app_install/MaxTransferSize"
		const maxSize = extensionManagerValue(maxSizePath)
		setExtensionManagerValue(maxSizePath, 8000000)
		try {
			const text = data.status === 413 ? qsTrId("extensionmanager_file_too_large").arg("8.0 MB")
					: data.status === 507 ? extensionManager.errorText(VenusOS.ExtensionManager_Error_NoSpace)
					: qsTrId("extensionmanager_upload_failed")
			setOwnSession("upload-session", "app-install", VenusOS.FileExchange_State_Waiting)
			extensionManager.uploader.uploadFailed(data.status, "")
			verify(toastTexts().indexOf(text) >= 0, "toasts: " + JSON.stringify(toastTexts()))
			compare(JSON.parse(extensionManagerValue("/FileExchange/ControlRequest")).command, "cancel")
		} finally {
			setExtensionManagerValue(maxSizePath, maxSize)
		}
	}

	function test_browserFileSize_data() {
		return [
			{ tag: "add, too large", updateAppId: "", size: 8000001,
				text: qsTrId("extensionmanager_file_too_large").arg("8.0 MB") },
			{ tag: "add, largest", updateAppId: "", size: 8000000, action: "app-install" },
			{ tag: "update, too large", updateAppId: "UpdateApp", size: 6000001,
				text: qsTrId("extensionmanager_update_file_too_large").arg("6.0 MB") },
			{ tag: "update, largest", updateAppId: "UpdateApp", size: 6000000, action: "app-update" },
		]
	}

	// In a browser, a file that is too large is dropped, and no session is started for it.
	function test_browserFileSize(data) {
		const installMaxSizePath = "/FileExchange/Actions/app_install/MaxTransferSize"
		const updateMaxSizePath = "/FileExchange/Actions/app_update/MaxTransferSize"
		const installMaxSize = extensionManagerValue(installMaxSizePath)
		const updateMaxSize = extensionManagerValue(updateMaxSizePath)
		setExtensionManagerValue(installMaxSizePath, 8000000)
		setExtensionManagerValue(updateMaxSizePath, 6000000)
		try {
			if (data.updateAppId) {
				addApp(data.updateAppId, "Update App")
			}
			const uploader = ExtensionManagerTestHelper.useFakeUploader(extensionManager)
			const request = extensionManagerValue("/FileExchange/Request")
			extensionManager.startSession(data.updateAppId)
			uploader.chooseTestFile("acme.gx-app", data.size)
			if (data.text) {
				verify(toastTexts().indexOf(data.text) >= 0, "toasts: " + JSON.stringify(toastTexts()))
				compare(uploader.fileName, "")
				compare(extensionManagerValue("/FileExchange/Request"), request)
				return
			}
			const written = JSON.parse(extensionManagerValue("/FileExchange/Request"))
			compare(written.action, data.action)
			compare(written.parameters.name ?? "", data.updateAppId)
			compare(uploader.fileName, "acme.gx-app")

			// The session that the mock starts is cancelled, so that it does not affect other tests.
			tryCompare(extensionManager, "isOwnSession", true)
			extensionManager.cancel()
			tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		} finally {
			setExtensionManagerValue(installMaxSizePath, installMaxSize)
			setExtensionManagerValue(updateMaxSizePath, updateMaxSize)
		}
	}

	// In a browser, the chosen file is sent once this GUI's own session waits for it.
	function test_browserUpload() {
		const uploader = ExtensionManagerTestHelper.useFakeUploader(extensionManager)
		extensionManager.startSession("")
		uploader.chooseTestFile("acme.gx-app", 1000)
		tryCompare(extensionManager, "isOwnSession", true)
		compare(extensionManager.sessionState, VenusOS.FileExchange_State_Preparing)
		compare(uploader.uploads, [])

		tryVerify(function() { return uploader.uploads.length === 1 })
		compare(extensionManager.sessionState, VenusOS.FileExchange_State_Waiting)
		compare(uploader.uploads, [extensionManager.capabilityRef])
		compare(uploader.uploading, true)

		uploader.finishUpload()
		compare(uploader.uploading, false)
		compare(uploader.fileName, "")

		extensionManager.cancel()
		tryCompare(extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
		compare(uploader.uploads.length, 1)
		compare(refusedSpy.count, 0)
	}

	// In a browser, a session that a start request started is cancelled when nothing would be sent
	// to it.
	function test_browserUnusedSessionCancelled() {
		function succeed(requestId, sessionId) {
			root.setExtensionManagerValue("/FileExchange/RequestReply",
					JSON.stringify({ "requestId": requestId, "result": 1, "sessionId": sessionId }))
		}
		function control() {
			return JSON.parse(root.extensionManagerValue("/FileExchange/ControlRequest"))
		}

		const uploader = ExtensionManagerTestHelper.useFakeUploader(extensionManager)

		// No file is chosen.
		ExtensionManagerTestHelper.setPendingRequests(extensionManager, ["late-request"], "late-request")
		succeed("late-request", "late-session")
		compare(control().sessionId, "late-session")
		compare(control().command, "cancel")
		compare(extensionManager.ownSessionId, "")
		compare(extensionManager.requestPending, false)

		// The file is chosen for a newer request.
		uploader.setTestFile("acme.gx-app", 1000)
		ExtensionManagerTestHelper.setPendingRequests(extensionManager, ["older-request", "newer-request"],
				"newer-request")
		succeed("older-request", "older-session")
		compare(control().sessionId, "older-session")
		compare(control().command, "cancel")
		compare(extensionManager.ownSessionId, "")
		compare(ExtensionManagerTestHelper.requestIds(extensionManager), ["newer-request"])
		compare(uploader.fileName, "acme.gx-app")

		// The session is not published before the time-out, so the file is dropped.
		ExtensionManagerTestHelper.setOwnSessionTimeout(extensionManager, 10)
		succeed("newer-request", "lost-session")
		compare(extensionManager.ownSessionId, "lost-session")
		compare(extensionManager.ownSessionStarting, true)
		tryCompare(extensionManager, "ownSessionStarting", false)
		compare(control().sessionId, "lost-session")
		compare(control().command, "cancel")
		compare(extensionManager.ownSessionId, "")
		tryCompare(uploader, "fileName", "")
		compare(refusedSpy.count, 0)
	}

	function findItem(item, predicate) {
		if (!item) {
			return null
		}
		if (predicate(item)) {
			return item
		}
		for (let i = 0; i < item.children.length; ++i) {
			const found = findItem(item.children[i], predicate)
			if (found) {
				return found
			}
		}
		return null
	}

	// The apps are in one row of the Apps page's list, which can be taller than the list.
	function test_appsPageShowsFocusedApp() {
		const accessLevelUid = Services.settings.accessLevel.uid
		const accessLevel = MockManager.value(accessLevelUid)
		MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_User)
		for (let i = 10; i < 30; ++i) {
			addApp("app" + i, "App " + i)
		}
		tryCompare(appsInstantiator, "count", 20)
		Global.keyNavigationEnabled = true
		const page = appsPageComponent.createObject(root, {
			"width": Theme.geometry_screen_width,
			"height": Theme.geometry_screen_height
		})
		try {
			const view = findItem(page, item => item.scrollToFocusedItem !== undefined)
			view.forceActiveFocus()
			for (let i = 0; i < 30 && page.Window.activeFocusItem?.text !== "App 29"; ++i) {
				keyClick(Qt.Key_Down)
			}
			const app = page.Window.activeFocusItem
			compare(app.text, "App 29")
			tryVerify(function() {
				const y = app.mapToItem(view, 0, 0).y
				return y >= 0 && y + app.height <= view.height
			}, 3000, "app at " + app.mapToItem(view, 0, 0).y + ", list height " + view.height)
		} finally {
			page.destroy()
			Global.keyNavigationEnabled = false
			MockManager.setValue(accessLevelUid, accessLevel)
		}
	}

	// Via VRM, the button is turned off, but key navigation still highlights it, and Space says why
	// it is off, as a press does.
	function test_uploadButtonViaVrm() {
		const accessLevelUid = Services.settings.accessLevel.uid
		const accessLevel = MockManager.value(accessLevelUid)
		MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_Installer)
		BackendConnection.vrm = true
		Global.keyNavigationEnabled = true
		const button = uploadButtonComponent.createObject(root)
		try {
			tryCompare(button, "userHasWriteAccess", true)
			button.forceActiveFocus()
			compare(button.Window.activeFocusItem, button)
			compare(button.KeyNavigationHighlight.active, true)
			keyClick(Qt.Key_Space)
			compare(toastTexts(), [qsTrId("appuploadbutton_not_via_vrm")])

			// A user without write access is told only that, as by any other button.
			ToastModel.removeFirst()
			MockManager.setValue(accessLevelUid, VenusOS.User_AccessType_User)
			tryCompare(button, "userHasWriteAccess", false)
			keyClick(Qt.Key_Space)
			compare(toastTexts(), [qsTrId("listItem_no_access")])
		} finally {
			button.destroy()
			BackendConnection.vrm = false
			Global.keyNavigationEnabled = false
			MockManager.setValue(accessLevelUid, accessLevel)
		}
	}

	// While the Apps page or one of its pages is the current page, it shows this GUI's own session:
	// the review on its own page, and the other steps in a dialog.
	function test_appsPageFollowsSession() {
		const mainView = Global.mainView
		const pageManager = Global.pageManager
		const dialogLayer = Global.dialogLayer
		Global.allPagesLoaded = true
		Global.mainView = mockMainView
		Global.pageManager = mockPageManager
		Global.dialogLayer = dialogLayerComponent.createObject(root)
		const appsPage = appsPageComponent.createObject(root)
		// Such as the settings page of an app's plugin.
		const otherPage = pageComponent.createObject(root)
		mockPageManager.pages = [appsPage]
		mockMainView.currentPage = appsPage

		// The dialog that the Apps page opened, if it is open.
		function sessionDialog() {
			const dialog = Global.dialogLayer.currentDialog
			return !!dialog && dialog === appsPage._sessionDialog ? dialog : null
		}

		try {
			Services.extensionManager.ownSessionId = "follow-session"
			setExtensionManagerValue("/FileExchange/Session/Action", "app-install")
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Waiting)
			setExtensionManagerValue("/FileExchange/Session/Id", "follow-session")
			tryVerify(function() { return !!sessionDialog() })

			// A dialog that the user closed stays closed until the state changes, even after the
			// user leaves the page and comes back.
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Receiving)
			sessionDialog().handleAccept()
			tryCompare(Global.dialogLayer, "currentDialog", null)
			mockMainView.currentPage = otherPage
			wait(50)
			mockMainView.currentPage = appsPage
			wait(50)
			compare(Global.dialogLayer.currentDialog, null)
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Validating)
			tryVerify(function() { return !!sessionDialog() })

			// The review page replaces the dialog.
			setExtensionManagerValue("/FileExchange/Session/Review", JSON.stringify({ "AppName": "Acme Boats" }))
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
			tryVerify(function() { return !!mockMainView.currentPage?.isAppReviewPage })
			const reviewPage = mockMainView.currentPage
			tryCompare(Global.dialogLayer, "currentDialog", null)

			// The dialog covers the review page while the app is added.
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Processing)
			tryVerify(function() { return !!sessionDialog() })
			compare(mockMainView.currentPage, reviewPage)

			// The dialog is closed while another page is shown, and opened again once the review
			// page has moved back in.
			mockMainView.currentPage = otherPage
			tryCompare(Global.dialogLayer, "currentDialog", null)
			mockMainView.animating = true
			mockMainView.currentPage = reviewPage
			wait(50)
			compare(Global.dialogLayer.currentDialog, null)
			mockMainView.animating = false
			tryVerify(function() { return !!sessionDialog() })

			// When the session is complete, the dialog is closed and the review page is popped.
			// Once the added app is listed, its page is opened.
			setExtensionManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Complete)
			tryCompare(mockMainView, "currentPage", appsPage)
			tryCompare(Global.dialogLayer, "currentDialog", null)
			tryCompare(Services.extensionManager, "sessionState", VenusOS.FileExchange_State_Idle)
			addApp("AcmeBoats", "Acme Boats")
			tryVerify(function() { return mockMainView.currentPage?.appId === "AcmeBoats" })
			compare(mockPageManager.pages.length, 2)
		} finally {
			// The pages above the Apps page go first, as they use it.
			for (const page of mockPageManager.pages.slice().reverse()) {
				page.destroy()
			}
			mockPageManager.pages = []
			mockMainView.currentPage = null
			mockMainView.animating = false
			otherPage.destroy()
			Global.dialogLayer.destroy()
			wait(0)
			Global.mainView = mainView
			Global.pageManager = pageManager
			Global.dialogLayer = dialogLayer
			Services.extensionManager.ownSessionId = ""
		}
	}
}
