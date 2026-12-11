/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtTest
import Victron.VenusOS

// Tests AppManager: the values that it reads from venus-app-manager, and the requests that it
// writes. The tests set the values on the mock backend, at the paths that venus-app-manager
// publishes. The mock app manager replies to the requests.
TestCase {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("appmanager")
	property AppManager appManager
	property var addedApps: []

	name: "AppManagerTest"

	function setAppManagerValue(path, value) {
		MockManager.setValue(serviceUid + path, value)
	}

	function appManagerValue(path) {
		return MockManager.value(serviceUid + path)
	}

	// cleanup() removes the apps that this adds.
	function addApp(name, title) {
		setAppManagerValue("/GxApps/" + name + "/Name", name)
		if (title) {
			setAppManagerValue("/GxApps/" + name + "/Title", title)
		}
		addedApps.push(name)
	}

	function appNames() {
		const names = []
		for (let i = 0; i < appsInstantiator.count; ++i) {
			names.push(appsInstantiator.objectAt(i)?.name)
		}
		return names
	}

	Component {
		id: appManagerComponent

		AppManager {}
	}

	Instantiator {
		id: appsInstantiator

		model: root.appManager ? root.appManager.appsModel : null
		delegate: QtObject {
			required property VeQItem item
			readonly property string uid: item.itemParent().uid
			readonly property string name: uid.substring(uid.lastIndexOf("/") + 1)
		}
	}

	SignalSpy {
		id: refusedSpy

		target: root.appManager
		signalName: "requestRefused"
	}

	function initTestCase() {
		// Services.ready waits for the mock setup, which has the mock app manager.
		tryVerify(function() { return Services.ready && !!Services.platform && !!Services.settings }, 20000)
	}

	function init() {
		setAppManagerValue("/Mode", VenusOS.AppManager_Mode_Normal)
		setAppManagerValue("/FileExchange/Session/Id", "")
		setAppManagerValue("/FileExchange/Session/Action", "")
		setAppManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Idle)
		setAppManagerValue("/FileExchange/Session/CanConfirm", 0)
		setAppManagerValue("/FileExchange/Session/CanCancel", 0)
		setAppManagerValue("/FileExchange/Session/Transfer/CapabilityRef", "")
		setAppManagerValue("/FileExchange/Actions/app_install/Available", 1)
		setAppManagerValue("/FileExchange/Actions/app_update/Available", 1)
		appManager = appManagerComponent.createObject(root)
		refusedSpy.clear()
	}

	function cleanup() {
		for (const name of addedApps) {
			MockManager.removeValue(serviceUid + "/GxApps/" + name)
		}
		addedApps = []
		appManager.destroy()
		appManager = null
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
		compare(appManager.versionAtLeast(data.version, data.minimum), data.expected)
	}

	function test_isCompatible() {
		MockManager.setValue(Services.platform.serviceUid + "/Firmware/Installed/Version", "v3.70~20")
		compare(appManager.firmwareVersion, "v3.70~20")
		compare(appManager.isCompatible("v3.60"), true)
		compare(appManager.isCompatible("v3.70"), true)
		compare(appManager.isCompatible("v3.80"), false)
		compare(appManager.isCompatible(""), true)
	}

	function test_formatSize_data() {
		return [
			{ tag: "bytes", bytes: 999, expected: "999 B" },
			{ tag: "one kilobyte", bytes: 1000, expected: "1.0 kB" },
			{ tag: "kilobytes", bytes: 1536, expected: "1.5 kB" },
			{ tag: "megabytes", bytes: 1258291, expected: "1.3 MB" },
			{ tag: "gigabytes", bytes: 2147483648, expected: "2.1 GB" },
		]
	}

	function test_formatSize(data) {
		compare(appManager.formatSize(data.bytes), data.expected)
	}

	function test_parseReview() {
		compare(appManager.parseReview(""), null)
		compare(appManager.parseReview("null"), null)

		const review = appManager.parseReview(JSON.stringify({
			"name": "acmeboats",
			"title": "Acme Boats",
			"version": "v2.1.0",
			"appSize": "1258291",
			"components": 3,
			"organization": 42
		}))
		compare(review.name, "acmeboats")
		compare(review.title, "Acme Boats")
		compare(review.version, "v2.1.0")
		compare(review.appSize, 1258291)
		compare(review.components, 3)
		// A value of the wrong type, or a missing value, is empty.
		compare(review.organization, "")
		compare(review.installedVersion, "")
	}

	function test_websiteUrl_data() {
		return [
			{ tag: "empty", support: "", expected: "" },
			{ tag: "host", support: "acme-marine.example", expected: "https://acme-marine.example" },
			{ tag: "http", support: "http://acme.example/help", expected: "http://acme.example/help" },
			{ tag: "host and port", support: "acme.example:8080/help", expected: "https://acme.example:8080/help" },
			{ tag: "email", support: "help@acme.example", expected: "" },
			{ tag: "other scheme", support: "javascript:alert(1)", expected: "" },
			{ tag: "quote", support: "https://acme.example/\"x", expected: "" },
			{ tag: "space", support: "https://acme.example/a b", expected: "" },
		]
	}

	function test_websiteUrl(data) {
		compare(appManager.websiteUrl(data.support), data.expected)
	}

	function test_appsSortedByTitle() {
		addApp("zulu", "Alpha app")
		addApp("alpha", "Zulu app")
		// A corrupt app has only its Name, so it is sorted by that.
		addApp("middle")
		tryCompare(appsInstantiator, "count", 3)
		tryVerify(function() { return JSON.stringify(appNames()) === JSON.stringify(["zulu", "middle", "alpha"]) },
				1000, "apps: " + JSON.stringify(appNames()))
	}

	function test_startInstall() {
		verify(appManager.canStartInstall)
		appManager.startInstall()
		const request = JSON.parse(appManagerValue("/FileExchange/Request"))
		compare(request.action, "app-install")
		compare(JSON.stringify(request.parameters), "{}")
		verify(request.requestId.length > 0)

		tryCompare(appManager, "requestPending", false)
		compare(refusedSpy.count, 0)
		verify(appManager.sessionId.length > 0)
		compare(appManager.ownSessionId, appManager.sessionId)
		compare(appManager.isOwnSession, true)
		compare(appManager.isAppSession, true)
		compare(appManager.isUpdate, false)
		compare(appManager.sessionActive, true)
		compare(appManager.canStartInstall, false)

		appManager.cancel()
		const control = JSON.parse(appManagerValue("/FileExchange/ControlRequest"))
		compare(control.sessionId, appManager.sessionId)
		compare(control.command, "cancel")
		tryCompare(appManager, "sessionState", VenusOS.FileExchange_State_Cancelled)
		compare(appManager.sessionEnded, true)

		appManager.dismiss()
		tryCompare(appManager, "sessionState", VenusOS.FileExchange_State_Idle)
		compare(appManager.sessionId, "")
		compare(refusedSpy.count, 0)
	}

	function test_startRefused() {
		setAppManagerValue("/Mode", VenusOS.AppManager_Mode_SafeMode)
		compare(appManager.canStartUpdate, false)
		appManager.startUpdate("acmeboats")
		const request = JSON.parse(appManagerValue("/FileExchange/Request"))
		compare(request.action, "app-update")
		compare(request.parameters.name, "acmeboats")

		tryCompare(refusedSpy, "count", 1)
		compare(refusedSpy.signalArguments[0][0], VenusOS.AppManager_Error_SafeMode)
		compare(appManager.requestPending, false)
		compare(appManager.ownSessionId, "")
	}

	function test_otherSession() {
		// A session that another GUI started.
		setAppManagerValue("/FileExchange/Session/Id", "other-session")
		setAppManagerValue("/FileExchange/Session/Action", "app-update")
		setAppManagerValue("/FileExchange/Session/CanCancel", 1)
		setAppManagerValue("/FileExchange/Session/State", VenusOS.FileExchange_State_Review)
		compare(appManager.isOwnSession, false)
		compare(appManager.isUpdate, true)
		compare(appManager.canStartInstall, false)

		// Acting on the session makes it this GUI's own, so that this GUI shows the result.
		appManager.cancel()
		const control = JSON.parse(appManagerValue("/FileExchange/ControlRequest"))
		compare(control.sessionId, "other-session")
		compare(control.command, "cancel")
		compare(appManager.isOwnSession, true)
		tryCompare(appManager, "sessionState", VenusOS.FileExchange_State_Cancelled)

		// The mock refuses to confirm a session that has ended.
		appManager.confirm()
		compare(JSON.parse(appManagerValue("/FileExchange/ControlRequest")).command, "confirm")
		tryCompare(refusedSpy, "count", 1)
		compare(refusedSpy.signalArguments[0][0], VenusOS.AppManager_Error_InvalidState)

		appManager.dismiss()
		tryCompare(appManager, "sessionState", VenusOS.FileExchange_State_Idle)
		compare(refusedSpy.count, 1)
	}

	function test_uploadUrl() {
		const networkUid = Services.platform.serviceUid + "/Network/Services"
		const securityUid = Services.settings.serviceUid + "/Settings/System/SecurityProfile"
		MockManager.setValue(networkUid, JSON.stringify({
			"ethernet": { "eth0": { "Address": "192.168.1.5", "State": "ready" } },
			"wifi": {}
		}))
		MockManager.setValue(securityUid, VenusOS.Security_Profile_Weak)
		compare(appManager.uploadUrl, "")
		setAppManagerValue("/FileExchange/Session/Transfer/CapabilityRef", "abc/def")
		compare(appManager.gxAddress, "192.168.1.5")
		compare(appManager.uploadUrl, "http://192.168.1.5/exchange/abc%2Fdef")

		MockManager.setValue(securityUid, VenusOS.Security_Profile_Secured)
		compare(appManager.uploadUrl, "https://192.168.1.5/exchange/abc%2Fdef")

		// There is no address when the GX device is not connected to a network.
		MockManager.setValue(networkUid, JSON.stringify({
			"ethernet": { "eth0": { "Address": "192.168.1.5", "State": "idle" } }
		}))
		compare(appManager.gxAddress, "")
		compare(appManager.uploadUrl, "")
	}
}
