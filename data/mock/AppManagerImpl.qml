/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// Answers com.victronenergy.appmanager's writes as venus-app-manager does: enabling and removing
// apps, and its file exchange. Nothing is uploaded: on the GX display the file arrives a few
// seconds after the QR code is shown, as if from a phone, and in a browser once it is chosen.
// Each add receives the next of: Anchor Alarm 1.0.0, Marine Dashboard 1.0.0, which needs a newer
// Venus OS, and a damaged file. An update receives the app's version with its last number raised.
Item {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("appmanager")
	readonly property string fileExchangeUid: serviceUid + "/FileExchange"

	// What the file that arrives holds.
	property var _received: null
	// Which of the files an add receives next.
	property int _nextInstall: 0

	function appValue(name, path) {
		return MockManager.value("%1/GxApps/%2/%3".arg(serviceUid).arg(name).arg(path))
	}

	function setAppValue(name, path, value) {
		MockManager.setValue("%1/GxApps/%2/%3".arg(serviceUid).arg(name).arg(path), value)
	}

	function install(app) {
		const fresh = !appValue(app.AppId, "SchemaVersion")
		for (const key of ["AppName", "Version", "MinVenusOs", "Description", "Company", "Contact", "Email",
				"Website", "Phone"]) {
			setAppValue(app.AppId, key, app[key] || "")
		}
		setAppValue(app.AppId, "SchemaVersion", "1.0")
		setAppValue(app.AppId, "Corrupt", 0)
		if (fresh) {
			setAppValue(app.AppId, "Components", parseInt(app.Components))
			setAppValue(app.AppId, "GuiV2Plugins", [app.AppId + ".Main"])
			setAppValue(app.AppId, "Remove", 0)
			// An app is added disabled.
			setAppValue(app.AppId, "StartEnable", 0)
			setAppValue(app.AppId, "Enable", 0)
		}
	}

	// Sets /Enable to /StartEnable, but refuses to disable branding, and removes an app whose
	// /Remove is written 1, enabled or not.
	Instantiator {
		model: VeQItemTableModel {
			uids: [ root.serviceUid + "/GxApps" ]
			flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
		}
		delegate: QtObject {
			id: app

			required property string uid
			readonly property string name: uid.substring(uid.lastIndexOf("/") + 1)
			readonly property VeQuickItem enableItem: VeQuickItem { uid: app.uid + "/Enable" }
			readonly property VeQuickItem startEnableItem: VeQuickItem {
				uid: app.uid + "/StartEnable"
				onValueChanged: {
					if (value === undefined) {
						return
					}
					if (value === 0 && (MockManager.value(app.uid + "/Components") & VenusOS.GxApp_Component_Branding)) {
						Qt.callLater(MockManager.setValue, app.uid + "/StartEnable", 1)
					} else if (app.enableItem.value !== value) {
						Qt.callLater(MockManager.setValue, app.uid + "/Enable", value)
					}
				}
			}
			readonly property VeQuickItem removeItem: VeQuickItem {
				uid: app.uid + "/Remove"
				onValueChanged: {
					if (value === 1) {
						// Later, so this item isn't deleted while it is still signalling.
						Qt.callLater(MockManager.setValue, app.uid + "/Remove", 0)
						Qt.callLater(MockManager.removeValue, app.uid)
					}
				}
			}
		}
	}

	function value(path) {
		return MockManager.value(fileExchangeUid + path)
	}

	function setValue(path, value) {
		MockManager.setValue(fileExchangeUid + path, value)
	}

	// The sequence changes before the reply, as they can arrive over MQTT.
	function reply(trigger, requestId, errorCode, error, sessionId) {
		setValue(trigger + "Sequence", (value(trigger + "Sequence") + 1) % 4294967296)
		const text = JSON.stringify({ requestId: requestId, result: errorCode === 0 ? 1 : 0,
				errorCode: errorCode, error: error, sessionId: sessionId })
		Qt.callLater(() => setValue(trigger + "Reply", text))
	}

	function nowSeconds() {
		return Math.floor(Date.now() / 1000)
	}

	function randomText(length, characters) {
		let text = ""
		for (let i = 0; i < length; ++i) {
			text += characters.charAt(Math.floor(Math.random() * characters.length))
		}
		return text
	}

	function sessionRetained() {
		return value("/Session/State") !== VenusOS.FileExchange_State_Idle
	}

	function nextVersion(version) {
		let parts = String(version || "1.0.0").split(".")
		parts[parts.length - 1] = String((parseInt(parts[parts.length - 1]) || 0) + 1)
		return parts.join(".")
	}

	// What an add or update receives, as the review gives it, with the file's name and AppId.
	function received(request) {
		const license = "MIT License\n\nCopyright (c) 2026 Acme Marine Electronics"
		if (request.action === "app-install") {
			const which = _nextInstall
			_nextInstall = (_nextInstall + 1) % 3
			if (which === 0) {
				return { filename: "anchor-alarm-1.0.0.gxa", app: { AppId: "AnchorAlarm", AppName: "Anchor Alarm",
						Version: "1.0.0", MinVenusOs: "3.90", Description: "Anchor watch with a settings page and a Controls card",
						Company: "Acme Marine Electronics", Website: "acme-marine.example", license: license,
						installedVersion: "", appSize: "1240000", Components: "1" } }
			} else if (which === 1) {
				return { filename: "marine-dashboard-1.0.0.gxa", app: { AppId: "MarineDashboard", AppName: "Marine Dashboard",
						Version: "1.0.0", MinVenusOs: "9.00", Description: "Dashboard pages for marine systems",
						Company: "Northwind Labs", license: "", installedVersion: "", appSize: "860000", Components: "1" } }
			}
			return { filename: "marine-dashboard-1.0.0.gxa", damaged: true }
		} else if (request.action === "app-update") {
			const name = request.parameters.name
			return { filename: "%1-%2.gxa".arg(name.toLowerCase()).arg(nextVersion(appValue(name, "Version"))),
				app: { AppId: name, AppName: appValue(name, "AppName"), Version: nextVersion(appValue(name, "Version")),
					MinVenusOs: appValue(name, "MinVenusOs"), Description: appValue(name, "Description"),
					Company: appValue(name, "Company"), Website: appValue(name, "Website"), license: "",
					installedVersion: appValue(name, "Version"), appSize: "1310000",
					Components: String(appValue(name, "Components")) } }
		}
		return null
	}

	function start(raw) {
		setValue("/Request", "")
		const request = JSON.parse(raw)
		const key = request.action.replace(/-/g, "_")
		if (value("/Actions/%1/Id".arg(key)) !== request.action) {
			reply("/Request", request.requestId, 108, "Unknown action", "")
			return
		}
		if (sessionRetained()) {
			reply("/Request", request.requestId, 100, "Another file exchange is in progress", "")
			return
		}
		if (request.action === "app-update" && !appValue(request.parameters.name, "SchemaVersion")) {
			reply("/Request", request.requestId, 306, "%1 is not installed".arg(request.parameters.name), "")
			return
		}
		_received = received(request)

		const sessionId = randomText(32, "0123456789abcdef")
		setValue("/Session/Id", sessionId)
		setValue("/Session/Action", request.action)
		setValue("/Session/Component", request.parameters.component || "")
		setValue("/Session/Review", "")
		setValue("/Session/ErrorCode", 0)
		setValue("/Session/Error", "")
		setValue("/Session/CanConfirm", 0)
		setValue("/Session/CanCancel", 1)
		setValue("/Session/Transfer/Filename", "")
		setValue("/Session/Transfer/FileSize", -1)
		setValue("/Session/Transfer/BytesTransferred", 0)
		setValue("/Session/Transfer/Expires", nowSeconds() + 600)
		setValue("/Session/Transfer/CapabilityRef", randomText(32,
				"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"))
		setValue("/Session/Transfer/Ready", 1)
		setValue("/Session/State", VenusOS.FileExchange_State_Waiting)
		reply("/Request", request.requestId, 0, "", sessionId)
		if (Qt.platform.os !== "wasm") {
			phoneTimer.restart()
		}
	}

	function receive() {
		if (value("/Session/State") !== VenusOS.FileExchange_State_Waiting) {
			return
		}
		setValue("/Session/Transfer/Ready", 0)
		setValue("/Session/Transfer/Filename", _received.filename)
		setValue("/Session/Transfer/FileSize", 245760)
		setValue("/Session/Transfer/Expires", nowSeconds() + 14400)
		setValue("/Session/State", VenusOS.FileExchange_State_Receiving)
		receiveTimer.restart()
	}

	// As venus-app-manager does once the file has been checked.
	function review() {
		if (_received.damaged) {
			fail(315, "LICENSE does not match its SHA-256 in SHA256SUMS")
			return
		}
		if (value("/Session/Action") === "app-install" && appValue(_received.app.AppId, "SchemaVersion")) {
			fail(330, "%1 is already installed".arg(_received.app.AppId))
			return
		}
		// The review has no AppId: the GUI only shows it.
		let review = Object.assign({}, _received.app)
		delete review.AppId
		setValue("/Session/Review", JSON.stringify(review))
		setValue("/Session/Transfer/Expires", nowSeconds() + 600)
		setValue("/Session/CanConfirm", 1)
		setValue("/Session/State", VenusOS.FileExchange_State_Review)
	}

	function fail(errorCode, error) {
		phoneTimer.stop()
		receiveTimer.stop()
		validateTimer.stop()
		setValue("/Session/CanConfirm", 0)
		setValue("/Session/CanCancel", 0)
		setValue("/Session/Transfer/Ready", 0)
		setValue("/Session/Transfer/Expires", 0)
		setValue("/Session/ErrorCode", errorCode)
		setValue("/Session/Error", error)
		setValue("/Session/State", VenusOS.FileExchange_State_Failed)
	}

	function clear() {
		setValue("/Session/Id", "")
		setValue("/Session/Action", "")
		setValue("/Session/Component", "")
		setValue("/Session/Review", "")
		setValue("/Session/ErrorCode", 0)
		setValue("/Session/Error", "")
		setValue("/Session/Transfer/CapabilityRef", "")
		setValue("/Session/Transfer/FileSize", -1)
		setValue("/Session/Transfer/BytesTransferred", 0)
		setValue("/Session/State", VenusOS.FileExchange_State_Idle)
	}

	function control(raw) {
		setValue("/ControlRequest", "")
		const request = JSON.parse(raw)
		const state = value("/Session/State")
		if (request.sessionId !== value("/Session/Id")) {
			reply("/Control", request.requestId, 106, "Not the current session", "")
		} else if (request.command === "confirm") {
			if (state !== VenusOS.FileExchange_State_Review || value("/Session/CanConfirm") !== 1) {
				reply("/Control", request.requestId, 101, "Cannot confirm now", request.sessionId)
				return
			}
			setValue("/Session/CanConfirm", 0)
			setValue("/Session/CanCancel", 0)
			setValue("/Session/Transfer/Expires", 0)
			setValue("/Session/State", VenusOS.FileExchange_State_Processing)
			processTimer.requestId = request.requestId
			processTimer.restart()
		} else if (request.command === "cancel") {
			if (value("/Session/CanCancel") !== 1) {
				reply("/Control", request.requestId, 101, "Cannot cancel now", request.sessionId)
				return
			}
			phoneTimer.stop()
			receiveTimer.stop()
			validateTimer.stop()
			setValue("/Session/CanConfirm", 0)
			setValue("/Session/CanCancel", 0)
			setValue("/Session/Transfer/Ready", 0)
			setValue("/Session/Transfer/Expires", 0)
			setValue("/Session/State", VenusOS.FileExchange_State_Cancelled)
			reply("/Control", request.requestId, 0, "", request.sessionId)
		} else if (request.command === "dismiss") {
			if (state !== VenusOS.FileExchange_State_Complete && state !== VenusOS.FileExchange_State_Failed
					&& state !== VenusOS.FileExchange_State_Cancelled) {
				reply("/Control", request.requestId, 101, "The session has not ended", request.sessionId)
				return
			}
			clear()
			reply("/Control", request.requestId, 0, "", request.sessionId)
		} else {
			reply("/Control", request.requestId, 107, "Unsupported command", request.sessionId)
		}
	}

	function process() {
		install(_received.app)
		setValue("/Session/State", VenusOS.FileExchange_State_Complete)
	}

	Timer {
		id: phoneTimer
		interval: 4000
		onTriggered: root.receive()
	}

	Timer {
		id: receiveTimer
		interval: 250
		repeat: true
		onTriggered: {
			const size = root.value("/Session/Transfer/FileSize")
			const received = Math.min(size, root.value("/Session/Transfer/BytesTransferred") + size / 8)
			root.setValue("/Session/Transfer/BytesTransferred", received)
			if (received >= size) {
				stop()
				root.setValue("/Session/State", VenusOS.FileExchange_State_Validating)
				validateTimer.restart()
			}
		}
	}

	Timer {
		id: validateTimer
		interval: 1800
		onTriggered: root.review()
	}

	Timer {
		id: processTimer
		property string requestId
		interval: 1500
		onTriggered: {
			root.process()
			root.reply("/Control", requestId, 0, "", root.value("/Session/Id"))
		}
	}

	Connections {
		target: BackendConnection
		function onFileExchangeUploadStatusChanged() {
			if (BackendConnection.fileExchangeUploadStatus === BackendConnection.FileExchangeUploadSending) {
				root.receive()
			}
		}
	}

	// Answered later, as by the real service, not inside the write.
	VeQuickItem {
		uid: root.fileExchangeUid + "/Request"
		onValueChanged: if (value) Qt.callLater(root.start, value)
	}

	VeQuickItem {
		uid: root.fileExchangeUid + "/ControlRequest"
		onValueChanged: if (value) Qt.callLater(root.control, value)
	}
}
