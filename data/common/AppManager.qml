/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The apps that venus-app-manager has installed, and its file exchange session, which adds an
	app or updates one. The Apps settings page creates one, and passes it to its subpages.

	There is at most one file exchange session, and every GUI (the GX display, and each remote
	console) sees the same one. So the pages show the session's published state, whichever GUI
	started it.
*/
QtObject {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("appmanager")

	// One of VenusOS.AppManager_Mode_*, or 0 when venus-app-manager is not running.
	readonly property int mode: _mode.valid ? _mode.value : 0
	readonly property bool running: mode !== 0

	// The name of the app whose custom branding is selected, or "" for the standard look.
	readonly property string customBranding: _customBranding.value ?? ""

	// The installed apps. Each row's item is an app's Name. The app's uid is
	// item.itemParent().uid, which has the app's other values, such as /Title and /StartEnable.
	readonly property VeQItemSortTableModel appsModel: VeQItemSortTableModel {
		sortColumn: _appsChildModel.sortValueColumn
		dynamicSortFilter: true
		filterFlags: VeQItemSortTableModel.FilterInvalid
		model: VeQItemChildModel {
			id: _appsChildModel

			model: VeQItemTableModel {
				uids: [ root.serviceUid + "/GxApps" ]
				flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
			}
			// A corrupt app has only its Name, so the apps are found by their Name, and sorted by
			// their Title, if they have one.
			childId: "Name"
			sortDelegate: VeQItemSortDelegate {
				VeQuickItem {
					id: _sortTitle
					uid: buddy.uid + "/Title"
				}
				VeQuickItem {
					id: _sortName
					uid: buddy.uid + "/Name"
				}
				sortValue: String(_sortTitle.value || _sortName.value || "").toLowerCase()
			}
		}
	}

	// The installed Venus OS version, such as "v3.70~20", or "" if it is not known.
	readonly property string firmwareVersion: _firmwareVersion.value ?? ""

	// The file exchange session.
	readonly property string sessionId: _sessionId.value ?? ""
	// "app-install", "app-update" or "component-install", or "" when there is no session.
	readonly property string action: _action.value ?? ""
	readonly property bool isAppSession: action === "app-install" || action === "app-update"
	readonly property bool isUpdate: action === "app-update"
	// One of VenusOS.FileExchange_State_*.
	readonly property int sessionState: _state.value ?? VenusOS.FileExchange_State_Idle
	readonly property bool sessionActive: sessionState !== VenusOS.FileExchange_State_Idle
	readonly property bool sessionEnded: sessionState === VenusOS.FileExchange_State_Complete
			|| sessionState === VenusOS.FileExchange_State_Failed
			|| sessionState === VenusOS.FileExchange_State_Cancelled
	// The file's details, in Review. See parseReview().
	readonly property var review: parseReview(_review.value ?? "")
	readonly property int errorCode: _errorCode.value ?? 0
	readonly property string error: _error.value ?? ""
	readonly property bool canConfirm: _canConfirm.value === 1
	readonly property bool canCancel: _canCancel.value === 1
	readonly property bool transferReady: _transferReady.value === 1
	readonly property string capabilityRef: _capabilityRef.value ?? ""
	readonly property string filename: _filename.value ?? ""
	// The file's size in bytes, or -1 if it is not known.
	readonly property real fileSize: _fileSize.valid ? _fileSize.value : -1
	readonly property real bytesTransferred: _bytesTransferred.value ?? 0

	readonly property bool installAvailable: _installAvailable.value === 1
	readonly property int installUnavailableReason: _installUnavailableReason.value ?? 0
	readonly property real maxTransferSize: _installMaxTransferSize.value ?? 0
	readonly property bool updateAvailable: _updateAvailable.value === 1
	readonly property int updateUnavailableReason: _updateUnavailableReason.value ?? 0

	// True while waiting for the reply to a start request that this GUI wrote.
	readonly property bool requestPending: _pendingRequestId.length > 0

	// The id of the last session that this GUI started, or confirmed, cancelled or dismissed.
	property string ownSessionId
	readonly property bool isOwnSession: sessionId.length > 0 && sessionId === ownSessionId

	// Whether this GUI can start adding or updating an app now.
	readonly property bool canStartInstall: mode === VenusOS.AppManager_Mode_Normal
			&& installAvailable && !sessionActive && !requestPending
	readonly property bool canStartUpdate: mode === VenusOS.AppManager_Mode_Normal
			&& updateAvailable && !sessionActive && !requestPending

	// The address of the upload page, which a phone opens from the QR code, or "" when there is
	// no address.
	readonly property string uploadUrl: gxAddress.length > 0 && capabilityRef.length > 0
			? "%1://%2/exchange/%3".arg(_secured ? "https" : "http").arg(gxAddress).arg(encodeURIComponent(capabilityRef))
			: ""

	// The GX device's IP address on the local network, or "" if it has none.
	readonly property string gxAddress: {
		let services
		try {
			services = JSON.parse(_networkServices.value ?? "{}")
		} catch (e) {
			return ""
		}
		for (const tech of ["ethernet", "wifi"]) {
			const networks = services?.[tech] ?? {}
			for (const network of Object.values(networks)) {
				if (network?.Address && (network.State === "ready" || network.State === "online")) {
					return network.Address
				}
			}
		}
		return ""
	}

	// Emitted when the app manager refuses a request that this GUI wrote.
	signal requestRefused(int errorCode, string error)

	function startInstall() {
		_writeRequest({ "requestId": _newRequestId(), "action": "app-install", "parameters": {} })
	}

	function startUpdate(name) {
		_writeRequest({ "requestId": _newRequestId(), "action": "app-update", "parameters": { "name": name } })
	}

	function confirm() {
		_writeControl("confirm")
	}

	function cancel() {
		_writeControl("cancel")
	}

	function dismiss() {
		_writeControl("dismiss")
	}

	// Returns the text for an error code. For AppManager_Error_None, which means that no reason was
	// given, it returns "Error". For a code that is not known, it returns "Error" and the code.
	function errorText(code) {
		const text = VenusOS.appManager_errorToText(code)
		if (text.length > 0) {
			return text
		} else if (code === VenusOS.AppManager_Error_None) {
			return CommonWords.error
		}
		//: %1 = an error code number
		//% "Error %1"
		return qsTrId("appmanager_error_code").arg(code)
	}

	// Returns whether version is the same as, or newer than, minimum. Each is one or more
	// numbers separated by dots, which may start with "v", such as "4", "3.90" or "v3.70~20". The
	// build after the numbers is ignored, so a beta of a version counts as that version. A
	// missing number counts as 0, so "4" is the same as "4.0".
	// Returns true if either version cannot be read.
	function versionAtLeast(version, minimum) {
		const versionNumbers = _versionNumbers(version)
		const minimumNumbers = _versionNumbers(minimum)
		if (!versionNumbers || !minimumNumbers) {
			return true
		}
		for (let i = 0; i < Math.max(versionNumbers.length, minimumNumbers.length); ++i) {
			const a = versionNumbers[i] ?? 0
			const b = minimumNumbers[i] ?? 0
			if (a !== b) {
				return a > b
			}
		}
		return true
	}

	// Returns whether an app that needs minVenusOs runs on the installed Venus OS. An app
	// without a minimum, or a Venus OS version that is not known, counts as compatible.
	function isCompatible(minVenusOs) {
		return !minVenusOs || !firmwareVersion || versionAtLeast(firmwareVersion, minVenusOs)
	}

	// Returns a version without a leading "v", as it is shown, such as "3.90".
	function displayVersion(version) {
		return String(version ?? "").replace(/^v/i, "")
	}

	// Returns a size in bytes as text, in units of 1000 bytes, such as "1.2 MB".
	function formatSize(bytes) {
		if (bytes < 1000) {
			return bytes + " B"
		} else if (bytes < 1000 * 1000) {
			return (bytes / 1000).toFixed(1) + " kB"
		} else if (bytes < 1000 * 1000 * 1000) {
			return (bytes / 1000 / 1000).toFixed(1) + " MB"
		} else {
			return (bytes / 1000 / 1000 / 1000).toFixed(1) + " GB"
		}
	}

	// Returns the review as an object, with the values that the review gives for an app file,
	// or null if it is empty or not valid JSON. appSize and components are numbers.
	function parseReview(json) {
		if (!json) {
			return null
		}
		let review
		try {
			review = JSON.parse(json)
		} catch (e) {
			console.warn("AppManager: the review is not valid JSON:", e)
			return null
		}
		if (review === null || typeof review !== "object") {
			return null
		}
		const text = (value) => typeof value === "string" ? value : ""
		const number = (value) => {
			const n = parseInt(value)
			return isNaN(n) ? 0 : n
		}
		return {
			"name": text(review.name),
			"version": text(review.version),
			"title": text(review.title),
			"description": text(review.description),
			"organization": text(review.organization),
			"support": text(review.support),
			"minVenusOs": text(review.minVenusOs),
			"license": text(review.license),
			"installedVersion": text(review.installedVersion),
			"appSize": number(review.appSize),
			"components": number(review.components)
		}
	}

	// Returns the address of an app's website, from its Support value, as an http or https
	// URL; or "" if Support is not a website, such as an email address.
	function websiteUrl(support) {
		const site = String(support ?? "").trim()
		if (site.length === 0 || (site.indexOf("@") >= 0 && !/^https?:\/\//i.test(site))) {
			return ""
		}
		// A colon followed by a digit is a port, not a scheme.
		const url = /^https?:\/\//i.test(site) ? site
				: /^[a-z][a-z0-9+.-]*:(?!\d)/i.test(site) ? ""
				: "https://" + site
		// BackendConnection.openUrl() puts the address in a script, so a quote, a backslash or a
		// space is not allowed.
		return /^[^\s"'\\<>]+$/.test(url) ? url : ""
	}

	function _versionNumbers(version) {
		const match = /^v?(\d+(?:\.\d+)*)/i.exec(String(version ?? "").trim())
		return match ? match[1].split(".").map(Number) : null
	}

	function _newRequestId() {
		return "gui-v2-" + Date.now().toString(36) + "-" + Math.floor(Math.random() * 0x7fffffff).toString(36)
	}

	function _writeRequest(request) {
		_pendingRequestId = request.requestId
		_requestTimeout.restart()
		_request.setValue(JSON.stringify(request))
	}

	function _writeControl(command) {
		if (sessionId.length === 0) {
			return
		}
		// A session that this GUI has acted on counts as its own, so that this GUI shows the
		// result, even if another GUI started it.
		ownSessionId = sessionId
		const request = { "requestId": _newRequestId(), "sessionId": sessionId, "command": command }
		_pendingControlId = request.requestId
		_controlRequest.setValue(JSON.stringify(request))
	}

	// Returns the reply as an object, if it is the reply to requestId, or null.
	function _replyTo(requestId, json) {
		if (requestId.length === 0 || !json) {
			return null
		}
		try {
			const reply = JSON.parse(json)
			return reply?.requestId === requestId ? reply : null
		} catch (e) {
			return null
		}
	}

	function _handleReply(reply) {
		if (reply.result !== 1) {
			const code = reply.errorCode ?? 0
			console.warn("AppManager: request refused:", code, reply.error ?? "")
			root.requestRefused(code, reply.error ?? "")
		}
	}

	property string _pendingRequestId
	property string _pendingControlId

	// If no reply to a start request has come within 10 seconds, stop waiting for it, so that
	// another request can be started.
	readonly property Timer _requestTimeout: Timer {
		interval: 10000
		onTriggered: root._pendingRequestId = ""
	}

	readonly property bool _secured: _securityProfile.value === VenusOS.Security_Profile_Secured

	readonly property VeQuickItem _mode: VeQuickItem {
		uid: root.serviceUid + "/Mode"
	}
	readonly property VeQuickItem _customBranding: VeQuickItem {
		uid: root.serviceUid + "/CustomBranding"
	}
	readonly property VeQuickItem _firmwareVersion: VeQuickItem {
		uid: Services.platform.serviceUid + "/Firmware/Installed/Version"
	}
	readonly property VeQuickItem _networkServices: VeQuickItem {
		uid: Services.platform.serviceUid + "/Network/Services"
	}
	readonly property VeQuickItem _securityProfile: VeQuickItem {
		uid: Services.settings.serviceUid + "/Settings/System/SecurityProfile"
	}

	readonly property VeQuickItem _request: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Request"
	}
	readonly property VeQuickItem _requestReply: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/RequestReply"
		onValueChanged: {
			const reply = root._replyTo(root._pendingRequestId, value)
			if (reply) {
				root._pendingRequestId = ""
				root._requestTimeout.stop()
				if (reply.result === 1) {
					root.ownSessionId = reply.sessionId ?? ""
				}
				root._handleReply(reply)
			}
		}
	}
	readonly property VeQuickItem _controlRequest: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/ControlRequest"
	}
	readonly property VeQuickItem _controlReply: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/ControlReply"
		onValueChanged: {
			const reply = root._replyTo(root._pendingControlId, value)
			if (reply) {
				root._pendingControlId = ""
				root._handleReply(reply)
			}
		}
	}

	readonly property VeQuickItem _sessionId: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Id"
	}
	readonly property VeQuickItem _action: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Action"
	}
	readonly property VeQuickItem _state: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/State"
	}
	readonly property VeQuickItem _review: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Review"
	}
	readonly property VeQuickItem _errorCode: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/ErrorCode"
	}
	readonly property VeQuickItem _error: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Error"
	}
	readonly property VeQuickItem _canConfirm: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/CanConfirm"
	}
	readonly property VeQuickItem _canCancel: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/CanCancel"
	}
	readonly property VeQuickItem _transferReady: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Transfer/Ready"
	}
	readonly property VeQuickItem _capabilityRef: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Transfer/CapabilityRef"
	}
	readonly property VeQuickItem _filename: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Transfer/Filename"
	}
	readonly property VeQuickItem _fileSize: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Transfer/FileSize"
	}
	readonly property VeQuickItem _bytesTransferred: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Session/Transfer/BytesTransferred"
	}

	readonly property VeQuickItem _installAvailable: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Actions/app_install/Available"
	}
	readonly property VeQuickItem _installUnavailableReason: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Actions/app_install/UnavailableReason"
	}
	readonly property VeQuickItem _installMaxTransferSize: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Actions/app_install/MaxTransferSize"
	}
	readonly property VeQuickItem _updateAvailable: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Actions/app_update/Available"
	}
	readonly property VeQuickItem _updateUnavailableReason: VeQuickItem {
		uid: root.serviceUid + "/FileExchange/Actions/app_update/UnavailableReason"
	}
}
