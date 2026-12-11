/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Acts as venus-app-manager: answers the file exchange requests that add or update an app, and
	removes, turns on and turns off the installed apps.

	A session waits a few seconds, as if for a file from a phone, then receives one of the apps in
	newApps, in turn: an app with gui-v2 pages, an app with custom branding, and an app that needs
	a newer Venus OS. When they have all been added, adding one again fails, as it is installed.
*/
Item {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("appmanager")

	readonly property var newApps: [
		{
			"name": "marinedashboard",
			"title": "Marine Dashboard",
			"version": "v1.0.0",
			"description": "Dashboard pages for marine systems.",
			"organization": "Northwind Labs",
			"support": "https://northwind.example/marine",
			"minVenusOs": "v3.60",
			"appSize": 1887437,
			"components": VenusOS.AppManager_Component_GuiV2
		},
		{
			"name": "solarbrand",
			"title": "Solar Brand",
			"version": "v1.2.0",
			"description": "A custom look for solar installers.",
			"organization": "Example Solar Ltd",
			"support": "support@example.com",
			"minVenusOs": "v3.60",
			"appSize": 524288,
			"components": VenusOS.AppManager_Component_CustomBranding
		},
		{
			"name": "futureapp",
			"title": "Future App",
			"version": "v1.0.0",
			"description": "An app for a later Venus OS.",
			"organization": "Northwind Labs",
			"support": "",
			"minVenusOs": "v9.0",
			"appSize": 1048576,
			"components": VenusOS.AppManager_Component_GuiV2
		}
	]

	property int _sessionNumber
	property int _newAppIndex
	// The app that the session adds, or the new version of the app that it updates.
	property var _app: null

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
	}

	function _appValue(name, path) {
		return value("/GxApps/" + name + path)
	}

	function _isInstalled(name) {
		return _appValue(name, "/Name") !== undefined
	}

	function _nextVersion(version) {
		const parts = String(version || "v1.0.0").replace(/^v/i, "").split(".").map(Number)
		parts[parts.length - 1] += 1
		return "v" + parts.join(".")
	}

	function _reply(path, request, errorCode, error) {
		setValue(path, JSON.stringify({
			"requestId": request.requestId,
			"result": errorCode === 0 ? 1 : 0,
			"errorCode": errorCode,
			"error": error,
			"sessionId": _sessionValue("/Id") ?? ""
		}))
	}

	function _start(request) {
		const reply = (code, error) => _reply("/FileExchange/RequestReply", request, code, error)
		const action = request.action
		const updateName = request.parameters?.name ?? ""
		if (value("/Mode") === VenusOS.AppManager_Mode_SafeMode) {
			reply(VenusOS.AppManager_Error_SafeMode, "Safe mode")
			return
		} else if (_sessionValue("/State") !== VenusOS.FileExchange_State_Idle) {
			reply(VenusOS.AppManager_Error_Busy, "Busy")
			return
		} else if (action !== "app-install" && action !== "app-update") {
			reply(VenusOS.AppManager_Error_UnknownAction, "Unknown action")
			return
		} else if (action === "app-update" && !_isInstalled(updateName)) {
			reply(VenusOS.AppManager_Error_NotFound, "App not found")
			return
		} else if (action === "app-update" && _appValue(updateName, "/Corrupt") === 1) {
			reply(VenusOS.AppManager_Error_Corrupt, "App is corrupt")
			return
		}

		if (action === "app-update") {
			const installedVersion = _appValue(updateName, "/Version")
			_app = {
				"name": updateName,
				"title": _appValue(updateName, "/Title"),
				"version": _nextVersion(installedVersion),
				"installedVersion": installedVersion,
				"description": _appValue(updateName, "/Description"),
				"organization": _appValue(updateName, "/Organization"),
				"support": _appValue(updateName, "/Support"),
				"minVenusOs": "v3.60",
				"appSize": 1258291,
				"components": _appValue(updateName, "/Components")
			}
		} else {
			_app = newApps[_newAppIndex % newApps.length]
			_newAppIndex++
		}

		_sessionNumber++
		_setSessionValue("/Id", "mock-session-" + _sessionNumber)
		_setSessionValue("/Action", action)
		_setSessionValue("/Review", "")
		_setSessionValue("/ErrorCode", 0)
		_setSessionValue("/Error", "")
		_setSessionValue("/CanConfirm", 0)
		_setSessionValue("/CanCancel", 1)
		_setSessionValue("/Transfer/Ready", 0)
		_setSessionValue("/Transfer/CapabilityRef", "")
		_setSessionValue("/Transfer/Filename", "")
		_setSessionValue("/Transfer/BytesTransferred", 0)
		if (_sessionValue("/Transfer/FileSize") !== undefined) {
			MockManager.removeValue(serviceUid + "/FileExchange/Session/Transfer/FileSize")
		}
		_setState(VenusOS.FileExchange_State_Preparing)
		reply(0, "")
		sessionTimer.interval = 500
		sessionTimer.restart()
	}

	function _control(request) {
		const reply = (code, error) => _reply("/FileExchange/ControlReply", request, code, error)
		const state = _sessionValue("/State")
		if (request.sessionId !== _sessionValue("/Id")) {
			reply(VenusOS.AppManager_Error_SessionMismatch, "Session mismatch")
		} else if (request.command === "confirm") {
			if (state !== VenusOS.FileExchange_State_Review || _sessionValue("/CanConfirm") !== 1) {
				reply(VenusOS.AppManager_Error_InvalidState, "Cannot confirm now")
				return
			}
			_setSessionValue("/CanConfirm", 0)
			_setSessionValue("/CanCancel", 0)
			if (_isInstalled(_app.name)) {
				// The app is out of use while it is updated.
				setValue("/GxApps/" + _app.name + "/Enable", 0)
			}
			_setState(VenusOS.FileExchange_State_Processing)
			reply(0, "")
			sessionTimer.interval = 1500
			sessionTimer.restart()
		} else if (request.command === "cancel") {
			if (_sessionValue("/CanCancel") !== 1) {
				reply(VenusOS.AppManager_Error_InvalidState, "Cannot cancel now")
				return
			}
			sessionTimer.stop()
			_setSessionValue("/CanConfirm", 0)
			_setSessionValue("/CanCancel", 0)
			_setSessionValue("/Transfer/Ready", 0)
			_setState(VenusOS.FileExchange_State_Cancelled)
			reply(0, "")
		} else if (request.command === "dismiss") {
			if (state !== VenusOS.FileExchange_State_Complete
					&& state !== VenusOS.FileExchange_State_Failed
					&& state !== VenusOS.FileExchange_State_Cancelled) {
				reply(VenusOS.AppManager_Error_InvalidState, "Cannot dismiss now")
				return
			}
			_setSessionValue("/Id", "")
			_setSessionValue("/Action", "")
			_setSessionValue("/Review", "")
			_setSessionValue("/ErrorCode", 0)
			_setSessionValue("/Error", "")
			_setSessionValue("/Transfer/CapabilityRef", "")
			_setSessionValue("/Transfer/Filename", "")
			_setSessionValue("/Transfer/BytesTransferred", 0)
			_setState(VenusOS.FileExchange_State_Idle)
			reply(0, "")
		} else {
			reply(VenusOS.AppManager_Error_UnsupportedCommand, "Unsupported command")
		}
	}

	// Moves the session to its next step.
	function _step() {
		if (!_app) {
			return
		}
		const fileSize = _app.appSize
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
			_setSessionValue("/Transfer/Filename", _app.name + ".gxa")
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
			if (_sessionValue("/Action") === "app-install" && _isInstalled(_app.name)) {
				_setSessionValue("/ErrorCode", VenusOS.AppManager_Error_AlreadyInstalled)
				_setSessionValue("/Error", "App is already installed")
				_setState(VenusOS.FileExchange_State_Failed)
				break
			}
			_setSessionValue("/Review", JSON.stringify(_app))
			_setSessionValue("/CanConfirm", 1)
			_setSessionValue("/CanCancel", 1)
			_setState(VenusOS.FileExchange_State_Review)
			break
		case VenusOS.FileExchange_State_Processing:
			_install(_app)
			_setState(VenusOS.FileExchange_State_Complete)
			break
		}
	}

	function _install(app) {
		const path = "/GxApps/" + app.name
		const update = _isInstalled(app.name)
		setValue(path + "/Name", app.name)
		setValue(path + "/Title", app.title)
		setValue(path + "/Version", app.version)
		setValue(path + "/Description", app.description)
		setValue(path + "/Organization", app.organization)
		setValue(path + "/Support", app.support)
		setValue(path + "/Components", app.components)
		setValue(path + "/Corrupt", 0)
		setValue(path + "/Remove", 0)
		if (update) {
			setValue(path + "/Enable", value(path + "/StartEnable"))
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

	// gui-v2 loads a plugin only while its app is in use, apart from the plugins of the example and
	// test apps. So that a plugin in the plugins directory of a desktop build, or one that a test
	// sets, is loaded, the app of each plugin is listed as installed and turned on, if it is not
	// listed already. Its settings page then opens from its app's page.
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
			const path = "/GxApps/" + appId
			setValue(path + "/Name", appId)
			setValue(path + "/Title", appId)
			setValue(path + "/Version", plugin.version || "v1.0.0")
			setValue(path + "/Components", VenusOS.AppManager_Component_GuiV2)
			setValue(path + "/Corrupt", 0)
			setValue(path + "/Remove", 0)
			setValue(path + "/StartEnable", 1)
			setValue(path + "/Enable", 1)
		}
	}

	Connections {
		target: GuiPluginLoader
		function onPluginsJsonChanged() { root._listPluginApps() }
	}

	Component.onCompleted: {
		// Only the maximal mock configuration sets /Mode, by including apps.json. Without /Mode,
		// venus-app-manager counts as not running, and the Apps page is hidden.
		if (value("/Mode") === undefined) {
			setValue("/Mode", VenusOS.AppManager_Mode_Normal)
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
				console.warn("AppManagerImpl: invalid request:", e)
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
				console.warn("AppManagerImpl: invalid control request:", e)
			}
		}
	}

	// Removes, turns on and turns off the installed apps.
	Instantiator {
		model: VeQItemTableModel {
			uids: [ root.serviceUid + "/GxApps" ]
			flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
		}
		delegate: QtObject {
			id: app

			required property string uid
			readonly property string name: uid.substring(uid.lastIndexOf("/") + 1)

			readonly property VeQuickItem startEnable: VeQuickItem {
				uid: app.uid + "/StartEnable"
				onValueChanged: {
					if (value === undefined) {
						return
					}
					// The app's custom branding must be replaced before the app is turned off.
					if (value === 0 && root.value("/CustomBranding") === app.name) {
						setValue(1)
						return
					}
					if (root.value("/Mode") !== VenusOS.AppManager_Mode_SafeMode
							&& root._sessionValue("/State") !== VenusOS.FileExchange_State_Processing) {
						root.setValue("/GxApps/" + app.name + "/Enable", value)
					}
				}
			}

			readonly property VeQuickItem remove: VeQuickItem {
				uid: app.uid + "/Remove"
				onValueChanged: {
					if (value === 1) {
						if (root.value("/CustomBranding") === app.name) {
							root.setValue("/CustomBranding", "")
						}
						// Remove the app after this change has been handled.
						const appUid = app.uid
						Qt.callLater(() => MockManager.removeValue(appUid))
					}
				}
			}
		}
	}
}
