/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Acts as venus-extension-manager: answers the file exchange requests that add an app or a partner
	pack, or update an app, and removes, turns on and turns off the installed apps and partner pack.

	A session waits a few seconds, as if for a file from a phone, then receives the next file in
	newFiles. Once the app or partner pack in a file has been added, adding it again fails, as it
	is installed.
*/
Item {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("extensionmanager")

	readonly property var newFiles: [
		{
			"filename": "marine-dashboard-1.0.0.gx-app",
			"AppId": "MarineDashboard",
			"AppName": "Marine Dashboard",
			"Version": "1.0.0",
			"MinVenusOs": "3.60",
			"Description": "Dashboard pages for marine systems.",
			"Company": "Northwind Labs",
			"Contact": "",
			"Email": "help@northwind.example",
			"Website": "https://northwind.example/marine",
			"Phone": "",
			"license": "MIT License\n\nCopyright (c) 2026 Northwind Labs",
			"appSize": 1887437,
			"Components": VenusOS.ExtensionManager_Component_GuiV2
		},
		{
			"filename": "acme-look-1.0.0.gx-partner-pack",
			"partnerPack": true,
			"AppId": "AcmeLook",
			"AppName": "Acme Look",
			"Version": "1.0.0",
			"MinVenusOs": "3.60",
			"Description": "Acme colors and installer details.",
			"Company": "Acme Marine Electronics",
			"Contact": "Jane Smith",
			"Email": "support@acme-marine.example",
			"Website": "acme-marine.example",
			"Phone": "+31 20 123 4567",
			"license": "",
			"appSize": 524288,
			"Components": VenusOS.ExtensionManager_Component_Branding | VenusOS.ExtensionManager_Component_Logo
		},
		{
			"filename": "future-app-1.0.0.gx-app",
			"AppId": "FutureApp",
			"AppName": "Future App",
			"Version": "1.0.0",
			"MinVenusOs": "9.00",
			"Description": "An app for a later Venus OS.",
			"Company": "Northwind Labs",
			"Contact": "",
			"Email": "",
			"Website": "",
			"Phone": "",
			"license": "",
			"appSize": 1048576,
			"Components": VenusOS.ExtensionManager_Component_GuiV2
		},
		{
			"filename": "damaged-1.0.0.gx-app",
			"damaged": true,
			"appSize": 245760
		}
	]

	// The file exchange values while no session is active, as apps.json sets them.
	readonly property var _fileExchangeDefaults: ({
		"/FileExchange/Request": "",
		"/FileExchange/RequestReply": "",
		"/FileExchange/RequestSequence": 0,
		"/FileExchange/ControlRequest": "",
		"/FileExchange/ControlReply": "",
		"/FileExchange/ControlSequence": 0,
		"/FileExchange/KeepAlive": "",
		"/FileExchange/Session/Id": "",
		"/FileExchange/Session/Action": "",
		"/FileExchange/Session/Component": "",
		"/FileExchange/Session/State": VenusOS.FileExchange_State_Idle,
		"/FileExchange/Session/Review": "",
		"/FileExchange/Session/ErrorCode": 0,
		"/FileExchange/Session/Error": "",
		"/FileExchange/Session/CanConfirm": 0,
		"/FileExchange/Session/CanCancel": 0,
		"/FileExchange/Session/Transfer/Ready": 0,
		"/FileExchange/Session/Transfer/CapabilityRef": "",
		"/FileExchange/Session/Transfer/Filename": "",
		"/FileExchange/Session/Transfer/BytesTransferred": 0,
		"/FileExchange/Actions/app_install/Id": "app-install",
		"/FileExchange/Actions/app_install/Available": 1,
		"/FileExchange/Actions/app_install/UnavailableReason": VenusOS.FileExchange_UnavailableReason_None,
		"/FileExchange/Actions/app_install/MaxTransferSize": 8388608,
		"/FileExchange/Actions/app_update/Id": "app-update",
		"/FileExchange/Actions/app_update/Available": 1,
		"/FileExchange/Actions/app_update/UnavailableReason": VenusOS.FileExchange_UnavailableReason_None,
		"/FileExchange/Actions/app_update/MaxTransferSize": 8388608
	})

	property int _sessionNumber
	property int _newFileIndex
	// The file that the session receives.
	property var _file: null

	function setValue(path, value) {
		MockManager.setValue(serviceUid + path, value)
	}

	function value(path) {
		return MockManager.value(serviceUid + path)
	}

	function _sessionValue(path) {
		return value("/FileExchange/Session" + path)
	}

	function _setSessionValue(path, value) {
		setValue("/FileExchange/Session" + path, value)
	}

	function _setState(state) {
		_setSessionValue("/State", state)
		// The session must be kept alive while it waits for its file, and while the file is checked
		// or reviewed.
		if (state === VenusOS.FileExchange_State_Waiting
				|| state === VenusOS.FileExchange_State_Validating
				|| state === VenusOS.FileExchange_State_Review) {
			keepAliveTimer.restart()
		} else {
			keepAliveTimer.stop()
		}
	}

	function _appValue(appId, path) {
		return value("/GxApps/" + appId + path)
	}

	function _isInstalled(appId) {
		return _appValue(appId, "/AppName") !== undefined
				|| value("/GxPartnerPack/" + appId + "/AppName") !== undefined
	}

	function _nextVersion(version) {
		const text = String(version || "1.0.0")
		const prefix = /^v/i.test(text) ? text.charAt(0) : ""
		const parts = text.substring(prefix.length).split(".").map(Number)
		parts[parts.length - 1] += 1
		return prefix + parts.join(".")
	}

	function _reply(path, request, errorCode, error) {
		setValue(path + "Sequence", ((value(path + "Sequence") ?? 0) + 1) % 4294967296)
		setValue(path + "Reply", JSON.stringify({
			"requestId": request.requestId,
			"result": errorCode === 0 ? 1 : 0,
			"errorCode": errorCode,
			"error": error,
			"sessionId": _sessionValue("/Id") ?? ""
		}))
	}

	function _start(request) {
		const reply = (code, error) => _reply("/FileExchange/Request", request, code, error)
		const action = request.action
		const updateAppId = request.parameters?.name ?? ""
		if (value("/Mode") === VenusOS.ExtensionManager_Mode_SafeMode) {
			reply(VenusOS.ExtensionManager_Error_SafeMode, "Safe mode")
			return
		} else if (_sessionValue("/State") !== VenusOS.FileExchange_State_Idle) {
			reply(VenusOS.ExtensionManager_Error_Busy, "Busy")
			return
		} else if (action !== "app-install" && action !== "app-update") {
			reply(VenusOS.ExtensionManager_Error_UnknownAction, "Unknown action")
			return
		} else if (action === "app-update" && _appValue(updateAppId, "/AppName") === undefined) {
			reply(VenusOS.ExtensionManager_Error_NotFound, "App not found")
			return
		} else if (action === "app-update" && _appValue(updateAppId, "/Corrupt") === 1) {
			reply(VenusOS.ExtensionManager_Error_Corrupt, "App is corrupt")
			return
		}

		if (action === "app-update") {
			const installedVersion = _appValue(updateAppId, "/Version")
			const version = _nextVersion(installedVersion)
			_file = {
				"filename": "%1-%2.gx-app".arg(updateAppId.toLowerCase()).arg(version),
				"AppId": updateAppId,
				"AppName": _appValue(updateAppId, "/AppName"),
				"Version": version,
				"installedVersion": installedVersion,
				"MinVenusOs": _appValue(updateAppId, "/MinVenusOs"),
				"Description": _appValue(updateAppId, "/Description"),
				"Company": _appValue(updateAppId, "/Company"),
				"Contact": _appValue(updateAppId, "/Contact"),
				"Email": _appValue(updateAppId, "/Email"),
				"Website": _appValue(updateAppId, "/Website"),
				"Phone": _appValue(updateAppId, "/Phone"),
				"license": "",
				"appSize": 1258291,
				"Components": _appValue(updateAppId, "/Components")
			}
		} else {
			_file = newFiles[_newFileIndex % newFiles.length]
			_newFileIndex++
		}

		_sessionNumber++
		_setSessionValue("/Id", "mock-session-" + _sessionNumber)
		_setSessionValue("/Action", action)
		_setSessionValue("/Component", "")
		_setSessionValue("/Review", "")
		_setSessionValue("/ErrorCode", 0)
		_setSessionValue("/Error", "")
		_setSessionValue("/CanConfirm", 0)
		_setSessionValue("/CanCancel", 1)
		_setSessionValue("/Transfer/Ready", 0)
		_setSessionValue("/Transfer/CapabilityRef", "")
		_setSessionValue("/Transfer/Filename", "")
		_setSessionValue("/Transfer/BytesTransferred", 0)
		_setSessionValue("/Transfer/FileSize", undefined)
		_setState(VenusOS.FileExchange_State_Preparing)
		reply(0, "")
		sessionTimer.interval = 500
		sessionTimer.restart()
	}

	function _fail(errorCode, error) {
		sessionTimer.stop()
		_setSessionValue("/CanConfirm", 0)
		_setSessionValue("/CanCancel", 0)
		_setSessionValue("/Transfer/Ready", 0)
		_setSessionValue("/ErrorCode", errorCode)
		_setSessionValue("/Error", error)
		_setState(VenusOS.FileExchange_State_Failed)
	}

	function _cancel() {
		sessionTimer.stop()
		_setSessionValue("/CanConfirm", 0)
		_setSessionValue("/CanCancel", 0)
		_setSessionValue("/Transfer/Ready", 0)
		_setState(VenusOS.FileExchange_State_Cancelled)
	}

	function _control(request) {
		const reply = (code, error) => _reply("/FileExchange/Control", request, code, error)
		const state = _sessionValue("/State")
		if (request.sessionId !== _sessionValue("/Id")) {
			reply(VenusOS.ExtensionManager_Error_SessionMismatch, "Session mismatch")
		} else if (request.command === "confirm") {
			if (state !== VenusOS.FileExchange_State_Review || _sessionValue("/CanConfirm") !== 1) {
				reply(VenusOS.ExtensionManager_Error_InvalidState, "Cannot confirm now")
				return
			}
			_setSessionValue("/CanConfirm", 0)
			_setSessionValue("/CanCancel", 0)
			if (_appValue(_file.AppId, "/AppName") !== undefined) {
				// The app is out of use while it is updated.
				setValue("/GxApps/" + _file.AppId + "/Enable", 0)
			}
			_setState(VenusOS.FileExchange_State_Processing)
			reply(0, "")
			sessionTimer.interval = 1500
			sessionTimer.restart()
		} else if (request.command === "cancel") {
			if (_sessionValue("/CanCancel") !== 1) {
				reply(VenusOS.ExtensionManager_Error_InvalidState, "Cannot cancel now")
				return
			}
			_cancel()
			reply(0, "")
		} else if (request.command === "dismiss") {
			if (state !== VenusOS.FileExchange_State_Complete
					&& state !== VenusOS.FileExchange_State_Failed
					&& state !== VenusOS.FileExchange_State_Cancelled) {
				reply(VenusOS.ExtensionManager_Error_InvalidState, "Cannot dismiss now")
				return
			}
			_setSessionValue("/Id", "")
			_setSessionValue("/Action", "")
			_setSessionValue("/Component", "")
			_setSessionValue("/Review", "")
			_setSessionValue("/ErrorCode", 0)
			_setSessionValue("/Error", "")
			_setSessionValue("/Transfer/CapabilityRef", "")
			_setSessionValue("/Transfer/Filename", "")
			_setSessionValue("/Transfer/BytesTransferred", 0)
			_setState(VenusOS.FileExchange_State_Idle)
			reply(0, "")
		} else {
			reply(VenusOS.ExtensionManager_Error_UnsupportedCommand, "Unsupported command")
		}
	}

	function _step() {
		if (!_file) {
			return
		}
		const fileSize = _file.appSize
		switch (_sessionValue("/State")) {
		case VenusOS.FileExchange_State_Preparing:
			_setSessionValue("/Transfer/CapabilityRef", "mock-capability-" + _sessionNumber)
			_setSessionValue("/Transfer/Ready", 1)
			_setState(VenusOS.FileExchange_State_Waiting)
			// Wait as if for the user to send the file from a phone.
			sessionTimer.interval = 4000
			sessionTimer.restart()
			break
		case VenusOS.FileExchange_State_Waiting:
			_setSessionValue("/Transfer/Filename", _file.filename)
			_setSessionValue("/Transfer/FileSize", fileSize)
			_setSessionValue("/Transfer/BytesTransferred", 0)
			_setState(VenusOS.FileExchange_State_Receiving)
			sessionTimer.interval = 400
			sessionTimer.restart()
			break
		case VenusOS.FileExchange_State_Receiving:
		{
			const received = Math.min(fileSize, _sessionValue("/Transfer/BytesTransferred") + fileSize / 5)
			_setSessionValue("/Transfer/BytesTransferred", received)
			if (received >= fileSize) {
				_setSessionValue("/Transfer/Ready", 0)
				_setSessionValue("/CanCancel", 0)
				_setState(VenusOS.FileExchange_State_Validating)
				sessionTimer.interval = 1000
			}
			sessionTimer.restart()
			break
		}
		case VenusOS.FileExchange_State_Validating:
			if (_file.damaged) {
				_fail(VenusOS.ExtensionManager_Error_ChecksumMismatch, "A file does not match its checksum")
				break
			}
			if (_sessionValue("/Action") === "app-install"
					&& (_isInstalled(_file.AppId) || (_file.partnerPack && partnerPacks.count > 0))) {
				_fail(VenusOS.ExtensionManager_Error_AlreadyInstalled, "Already installed")
				break
			}
			// The review has no AppId.
			_setSessionValue("/Review", JSON.stringify({
				"AppName": _file.AppName,
				"Version": _file.Version,
				"MinVenusOs": _file.MinVenusOs,
				"Description": _file.Description,
				"Company": _file.Company,
				"Website": _file.Website,
				"license": _file.license,
				"installedVersion": _file.installedVersion ?? "",
				"appSize": String(_file.appSize),
				"Components": String(_file.Components)
			}))
			_setSessionValue("/CanConfirm", 1)
			_setSessionValue("/CanCancel", 1)
			_setState(VenusOS.FileExchange_State_Review)
			break
		case VenusOS.FileExchange_State_Processing:
			_install(_file)
			_setState(VenusOS.FileExchange_State_Complete)
			break
		}
	}

	function _install(file) {
		const path = (file.partnerPack ? "/GxPartnerPack/" : "/GxApps/") + file.AppId
		const update = value(path + "/AppName") !== undefined
		for (const key of ["AppName", "Version", "MinVenusOs", "Description", "Company", "Contact",
				"Email", "Website", "Phone"]) {
			setValue(path + "/" + key, file[key] ?? "")
		}
		setValue(path + "/SchemaVersion", "1.0")
		setValue(path + "/Components", file.Components)
		setValue(path + "/Corrupt", 0)
		setValue(path + "/Remove", 0)
		if (update) {
			setValue(path + "/Enable", value(path + "/StartEnable"))
		} else if (file.partnerPack) {
			// A partner pack cannot be turned on in the Apps page, so the mock puts it in use once
			// it is added.
			setValue(path + "/StartEnable", 1)
			setValue(path + "/Enable", 1)
		} else {
			// An app is turned off when it is added.
			setValue(path + "/StartEnable", 0)
			setValue(path + "/Enable", 0)
		}
	}

	Timer {
		id: sessionTimer
		onTriggered: root._step()
	}

	// Cancels the session if the GUI that started it has not kept it alive.
	Timer {
		id: keepAliveTimer
		interval: 3000
		onTriggered: {
			console.warn("ExtensionManagerImpl: the session was not kept alive, so it is cancelled")
			root._cancel()
		}
	}

	// On a GX device, a plugin's app is installed. So that the settings page of a plugin in the
	// plugins directory of a desktop build, or of one that a test sets, opens from its app's page,
	// as on a GX device, its app is listed as installed and turned on, if it is not installed
	// already.
	function _listPluginApps() {
		let plugins = []
		try {
			plugins = JSON.parse(GuiPluginLoader.pluginsJson)
		} catch (e) {
			return
		}
		if (!Array.isArray(plugins)) {
			return
		}
		for (const plugin of plugins) {
			const name = String(plugin?.name ?? "")
			const appId = name.substring(0, name.indexOf("."))
			if (appId.length === 0 || _isInstalled(appId)) {
				continue
			}
			_install({
				"AppId": appId,
				"AppName": appId,
				"Version": plugin.version || "1.0.0",
				"Components": VenusOS.ExtensionManager_Component_GuiV2
			})
			setValue("/GxApps/" + appId + "/StartEnable", 1)
			setValue("/GxApps/" + appId + "/Enable", 1)
		}
	}

	Connections {
		target: GuiPluginLoader
		function onPluginsJsonChanged() { root._listPluginApps() }
	}

	Component.onCompleted: {
		// Only the maximal configuration includes apps.json, which sets these values. Without /Mode,
		// the Apps page is hidden, and without the file exchange values, apps cannot be added or
		// updated.
		if (value("/Mode") === undefined) {
			setValue("/Mode", VenusOS.ExtensionManager_Mode_Normal)
		}
		for (const path of Object.keys(_fileExchangeDefaults)) {
			if (value(path) === undefined) {
				setValue(path, _fileExchangeDefaults[path])
			}
		}
		_listPluginApps()
	}

	VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Request"
		onValueChanged: {
			if (!value) {
				return
			}
			try {
				root._start(JSON.parse(value))
			} catch (e) {
				console.warn("ExtensionManagerImpl: invalid request:", e)
			}
		}
	}

	VeQuickItem {
		uid: root.serviceUid + "/FileExchange/ControlRequest"
		onValueChanged: {
			if (!value) {
				return
			}
			try {
				root._control(JSON.parse(value))
			} catch (e) {
				console.warn("ExtensionManagerImpl: invalid control request:", e)
			}
		}
	}

	VeQuickItem {
		uid: root.serviceUid + "/FileExchange/KeepAlive"
		onValueChanged: {
			if (!value || !keepAliveTimer.running) {
				return
			}
			try {
				if (JSON.parse(value).sessionId === root._sessionValue("/Id")) {
					keepAliveTimer.restart()
				}
			} catch (e) {
				console.warn("ExtensionManagerImpl: invalid keep-alive:", e)
			}
		}
	}

	Instantiator {
		id: partnerPacks

		model: VeQItemTableModel {
			uids: [ root.serviceUid + "/GxPartnerPack" ]
			flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
		}
		delegate: QtObject {}
	}

	// Removes, turns on and turns off the installed apps and partner pack.
	Instantiator {
		model: VeQItemTableModel {
			uids: [ root.serviceUid + "/GxApps", root.serviceUid + "/GxPartnerPack" ]
			flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
		}
		delegate: QtObject {
			id: app

			required property string uid

			readonly property VeQuickItem startEnable: VeQuickItem {
				uid: app.uid + "/StartEnable"
				onValueChanged: {
					if (value === undefined) {
						return
					}
					if (root.value("/Mode") !== VenusOS.ExtensionManager_Mode_SafeMode
							&& root._sessionValue("/State") !== VenusOS.FileExchange_State_Processing) {
						MockManager.setValue(app.uid + "/Enable", value)
					}
				}
			}

			readonly property VeQuickItem remove: VeQuickItem {
				uid: app.uid + "/Remove"
				onValueChanged: {
					if (value === 1) {
						// Remove the app after this change has been handled.
						const appUid = app.uid
						Qt.callLater(() => root._remove(appUid))
					}
				}
			}
		}
	}

	// Over MQTT, the values of a removed app become invalid, but MockManager.removeValue() does not
	// make them invalid, so they are cleared first.
	function _remove(appUid) {
		for (const key of ["AppName", "Version", "MinVenusOs", "Description", "Company", "Contact",
				"Email", "Website", "Phone", "SchemaVersion", "Components", "Corrupt", "Remove",
				"StartEnable", "Enable"]) {
			MockManager.setValue(appUid + "/" + key, undefined)
		}
		MockManager.removeValue(appUid)
	}
}
