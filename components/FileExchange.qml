/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

pragma Singleton

import QtQml
import Victron.VenusOS

// The file exchange session of com.victronenergy.extensionmanager, which takes a GX App, or the installer
// information, from a phone or browser, has it reviewed and confirmed in the GUI, and installs it.
// There is at most one session at a time, under /FileExchange/Session.
QtObject {
	id: root

	readonly property string serviceUid: BackendConnection.serviceUidForType("extensionmanager")
	readonly property string uid: serviceUid + "/FileExchange"

	readonly property bool valid: _state.valid && _request.valid
	readonly property int state: _state.valid ? _state.value : VenusOS.FileExchange_State_Idle
	readonly property bool ended: state === VenusOS.FileExchange_State_Complete
			|| state === VenusOS.FileExchange_State_Failed
			|| state === VenusOS.FileExchange_State_Cancelled
	// A session is open that has not ended: only one can be, whichever GUI started it.
	readonly property bool active: valid && state !== VenusOS.FileExchange_State_Idle && !ended
	readonly property string sessionId: _sessionId.value || ""
	readonly property string action: _action.value || ""
	readonly property string component: _component.value || ""
	readonly property var review: parseJson(_review.value) || ({})
	readonly property int errorCode: _errorCode.value || 0
	readonly property string error: _error.value || ""
	readonly property bool canConfirm: _canConfirm.value === 1
	readonly property bool canCancel: _canCancel.value === 1
	readonly property bool transferReady: _transferReady.value === 1
	readonly property string capabilityRef: _capabilityRef.value || ""
	readonly property real expires: _expires.value || 0
	readonly property real fileSize: _fileSize.valid ? _fileSize.value : -1
	readonly property real bytesTransferred: _bytesTransferred.value || 0
	readonly property string filename: _filename.value || ""
	// The Venus OS version running, such as "v3.90~beta14"; "" until known.
	readonly property string venusOsVersion: _venusOsVersion.value || ""

	// The ended session this GUI has dismissed, so it is not shown again while the dismiss is sent.
	property string dismissedSessionId
	// The session this GUI started. Only this GUI follows it and reviews it: another GUI, such as
	// a browser elsewhere, only sees that a session is open.
	property string startedSessionId
	// The parameters it was started with, as JSON, such as the app an update is for.
	property string startedParameters
	readonly property bool started: sessionId.length > 0 && sessionId === startedSessionId

	//% "File exchange failed"
	readonly property string failedText: qsTrId("fileexchange_failed")

	signal startReplied(string requestId, bool accepted, string error, string sessionId, int errorCode)
	signal controlReplied(string requestId, bool accepted, string error)

	// Starts a session for the action. Returns the request's id, which startReplied() echoes.
	function start(actionId, parameters) {
		const requestId = _newRequestId(actionId)
		_startRequestId = requestId
		_startParameters = JSON.stringify(parameters || {})
		_request.setValue(JSON.stringify({ requestId: requestId, action: actionId, parameters: parameters || {} }))
		return requestId
	}

	// Sends confirm, cancel or dismiss for the session. Returns the request's id, which
	// controlReplied() echoes, or "" if there is no session.
	function control(command) {
		if (!sessionId) {
			return ""
		}
		const requestId = _newRequestId(command)
		if (command === "dismiss") {
			dismissedSessionId = sessionId
		}
		_controlRequest.setValue(JSON.stringify({ requestId: requestId, sessionId: sessionId, command: command }))
		return requestId
	}

	function parseJson(raw) {
		if (typeof raw !== "string" || raw.length === 0) {
			return null
		}
		try {
			return JSON.parse(raw)
		} catch (error) {
			return null
		}
	}

	function errorCodeText(code) {
		switch (code) {
		//% "Another file exchange is in progress"
		case 100: return qsTrId("fileexchange_error_busy")
		//% "Not allowed now"
		case 101: return qsTrId("fileexchange_error_invalid_state")
		case 102:
		case 103:
		//% "Invalid request"
		case 104: return qsTrId("fileexchange_error_invalid_request")
		//% "Not the current file exchange"
		case 106: return qsTrId("fileexchange_error_session_mismatch")
		case 107:
		//% "Not supported"
		case 108: return qsTrId("fileexchange_error_unsupported")
		//% "Not available"
		case 109: return qsTrId("fileexchange_error_action_unavailable")
		//% "Timed out"
		case 202: return qsTrId("fileexchange_error_expired")
		//% "File too large"
		case 204: return qsTrId("fileexchange_error_too_large")
		//% "Upload interrupted"
		case 205: return qsTrId("fileexchange_error_incomplete_body")
		//% "Refused"
		case 305: return qsTrId("fileexchange_error_validation_failed")
		//% "Invalid parameters"
		case 306: return qsTrId("fileexchange_error_invalid_parameters")
		//% "No storage for GX Apps"
		case 400: return qsTrId("fileexchange_error_backend_unavailable")
		//% "Could not be installed"
		case 401: return qsTrId("fileexchange_error_backend_rejected")
		//% "Not enough storage"
		case 500: return qsTrId("fileexchange_error_no_space")
		//% "Storage error"
		case 502: return qsTrId("fileexchange_error_io_error")
		//% "Unexpected error"
		case 505: return qsTrId("fileexchange_error_internal")
		default: return ""
		}
	}

	// What the open session is doing, for a GUI that did not start it.
	function inProgressText() {
		switch (action) {
		//% "A GX App is being added"
		case "app-install": return qsTrId("fileexchange_in_progress_app_install")
		//% "A GX App is being updated"
		case "app-update": return qsTrId("fileexchange_in_progress_app_update")
		case "component-install":
			if (component === "installerInformation") {
				//% "The installer information is being set up"
				return qsTrId("fileexchange_in_progress_installer_information")
			}
			break
		}
		return errorCodeText(100)
	}

	// Why an action is not available, from /FileExchange/Actions/<key>/UnavailableReason.
	readonly property var unavailableReasonTexts: ({
		//% "No storage available"
		2: qsTrId("fileexchange_unavailable_backend_unavailable")
	})

	// The reasons that mean the storage for GX Apps is missing, so nothing on it can be used.
	function isStorageReason(reason) {
		return reason === 2
	}

	function unavailableReasonText(reason) {
		return unavailableReasonTexts[reason] || qsTrId("fileexchange_error_action_unavailable")
	}

	// The numbers of a version such as "v3.90~beta14" or "3.90": [3, 90].
	function _versionNumbers(version) {
		const text = String(version || "").replace(/^v/, "").split("~")[0]
		return text.length > 0 ? text.split(".").map(part => parseInt(part, 10) || 0) : []
	}

	// True unless the running Venus OS is known to be older than minimum, such as "3.90". The app
	// manager doesn't refuse such an app; the GUI shows it can't be used.
	function runsOn(minimum) {
		const wanted = _versionNumbers(minimum)
		const running = _versionNumbers(venusOsVersion)
		if (wanted.length === 0 || running.length === 0) {
			return true
		}
		for (let i = 0; i < Math.max(wanted.length, running.length); ++i) {
			const a = running[i] || 0
			const b = wanted[i] || 0
			if (a !== b) {
				return a > b
			}
		}
		return true
	}

	// "Venus OS 3.90 and later", or "" without a minimum.
	function worksWithText(minimum) {
		//: %1 = the oldest Venus OS version an app runs on, such as 3.90
		//% "Venus OS %1 and later"
		return minimum ? qsTrId("fileexchange_works_with_venus_os").arg(String(minimum).replace(/^v/, "")) : ""
	}

	// "Requires Venus OS 4.00 or later."
	function requiresText(minimum) {
		//: %1 = the oldest Venus OS version an app runs on, such as 4.00
		//% "Requires Venus OS %1 or later."
		return qsTrId("fileexchange_requires_venus_os").arg(String(minimum).replace(/^v/, ""))
	}

	// A size in bytes, rounded, such as "1.2 MB".
	function sizeText(bytes) {
		const size = Number(bytes)
		if (!(size >= 0)) {
			return ""
		}
		if (size < 1000) {
			return "%1 B".arg(size)
		} else if (size < 1000000) {
			return "%1 kB".arg((size / 1000).toFixed(size < 10000 ? 1 : 0))
		}
		return "%1 MB".arg((size / 1000000).toFixed(1))
	}

	// What the app adds, from the bits of its Components in the review, the same bits as
	// com.victronenergy.extensionmanager /GxApps/<AppId>/Components: 1 Gui, 2 Branding, 4 Sshkey, 8 Logo.
	function componentTexts(components) {
		let texts = []
		if (components & 0x1) {
			//% "Pages and settings"
			texts.push(qsTrId("fileexchange_adds_gui"))
		}
		if (components & 0x2) {
			//% "Branding"
			texts.push(qsTrId("fileexchange_adds_branding"))
		}
		if (components & 0x8) {
			//% "Installer logo and details"
			texts.push(qsTrId("fileexchange_adds_logo"))
		}
		if (components & 0x4) {
			//% "SSH keys"
			texts.push(qsTrId("fileexchange_adds_sshkey"))
		}
		return texts
	}

	// The heading and the one reason a failed session is shown with:
	// { title, reason }. uploadError is set when the browser could not send the file.
	function failure(code, text, uploadError, failedTitle) {
		if (uploadError || code === 202 || code === 205) {
			return {
				//% "Upload failed"
				title: qsTrId("fileexchange_upload_failed_title"),
				//% "Check the connection and try again."
				reason: qsTrId("fileexchange_upload_failed_reason")
			}
		}
		if (code >= 310 && code <= 322) {
			return {
				//% "Cannot add this file"
				title: qsTrId("fileexchange_cannot_add_file"),
				reason: code === 322
					//% "It is not an app file. An app file ends in .gx-app or .gx-partner-pack."
					? qsTrId("fileexchange_not_an_app_file")
					//% "The app file is damaged. Download it again."
					: qsTrId("fileexchange_file_damaged")
			}
		}
		if (code === 330 || code === 332 || code === 333 || code === 500) {
			return {
				//% "Cannot add this app"
				title: qsTrId("fileexchange_cannot_add_app"),
				reason: code === 330
					? (filename.toLowerCase().endsWith(".gx-partner-pack")
						//% "This GX already has branding, and only one can be installed."
						? qsTrId("fileexchange_branding_already_installed")
						//% "It is already installed. Update it from its own page."
						: qsTrId("fileexchange_already_installed"))
					: code === 500
						//% "There is not enough storage on this GX."
						? qsTrId("fileexchange_not_enough_storage")
						//% "This GX already has this version or a newer one."
						: qsTrId("fileexchange_not_newer")
			}
		}
		return { title: failedTitle || failedText, reason: errorSummary(code, text) }
	}

	// The reason, from the error code and the app manager's own text.
	function errorSummary(code, text) {
		const label = errorCodeText(code)
		const detail = text ? String(text).trim() : ""
		if (label && detail) {
			return label + ": " + detail
		}
		return label || detail
	}

	function _newRequestId(prefix) {
		return prefix + "-" + Date.now().toString(36) + "-" + Math.floor(Math.random() * 0x100000000).toString(36)
	}

	function _reply(raw) {
		const reply = parseJson(raw)
		return reply && typeof reply.requestId === "string" ? reply : null
	}

	// A reply is taken when its reply or its sequence changes, whichever comes last: over MQTT,
	// each path is a message of its own, and the sequence can arrive before the reply. The
	// request's id, unique to each request, says which request it answers, so each is taken once.
	property string _startReplyId
	// The last start request this GUI sent: every GUI sees every reply.
	property string _startRequestId
	property string _startParameters
	property string _controlReplyId

	function _takeStartReply() {
		const reply = _reply(_requestReply.value)
		if (reply && reply.requestId !== _startReplyId) {
			_startReplyId = reply.requestId
			if (reply.requestId === _startRequestId && reply.result === 1) {
				startedSessionId = reply.sessionId || ""
				startedParameters = _startParameters
			}
			startReplied(reply.requestId, reply.result === 1, reply.error || "", reply.sessionId || "",
					reply.errorCode || 0)
		}
	}

	function _takeControlReply() {
		const reply = _reply(_controlReply.value)
		if (reply && reply.requestId !== _controlReplyId) {
			_controlReplyId = reply.requestId
			controlReplied(reply.requestId, reply.result === 1, reply.error || "")
		}
	}

	// While a session this GUI started waits for a file, is checked or is reviewed, the GUI says
	// once a second that it is still there: if it stops, because a browser tab was closed or the
	// GUI restarted, the app manager cancels the session after 3 s, so another GUI can start one.
	// While the file arrives, the data itself keeps the session alive. The count changes the
	// value each time, as a write of the value a path already has is not sent.
	readonly property bool _keepingAlive: started
			&& (state === VenusOS.FileExchange_State_Waiting
				|| state === VenusOS.FileExchange_State_Validating
				|| state === VenusOS.FileExchange_State_Review)
	property int _keepAliveCount

	function _sendKeepAlive() {
		_keepAlive.setValue(JSON.stringify({ sessionId: startedSessionId, count: ++_keepAliveCount }))
	}

	on_KeepingAliveChanged: if (_keepingAlive) _sendKeepAlive()
	onStateChanged: if (_keepingAlive) _sendKeepAlive()

	readonly property Timer _keepAliveTimer: Timer {
		interval: 1000
		repeat: true
		running: root._keepingAlive
		onTriggered: root._sendKeepAlive()
	}

	readonly property VeQuickItem _keepAlive: VeQuickItem { uid: root.uid + "/KeepAlive" }
	readonly property VeQuickItem _request: VeQuickItem { uid: root.uid + "/Request" }
	readonly property VeQuickItem _requestReply: VeQuickItem {
		uid: root.uid + "/RequestReply"
		onValueChanged: root._takeStartReply()
	}
	readonly property VeQuickItem _requestSequence: VeQuickItem {
		uid: root.uid + "/RequestSequence"
		onValueChanged: root._takeStartReply()
	}
	readonly property VeQuickItem _controlRequest: VeQuickItem { uid: root.uid + "/ControlRequest" }
	readonly property VeQuickItem _controlReply: VeQuickItem {
		uid: root.uid + "/ControlReply"
		onValueChanged: root._takeControlReply()
	}
	readonly property VeQuickItem _controlSequence: VeQuickItem {
		uid: root.uid + "/ControlSequence"
		onValueChanged: root._takeControlReply()
	}
	readonly property VeQuickItem _sessionId: VeQuickItem { uid: root.uid + "/Session/Id" }
	readonly property VeQuickItem _action: VeQuickItem { uid: root.uid + "/Session/Action" }
	readonly property VeQuickItem _component: VeQuickItem { uid: root.uid + "/Session/Component" }
	readonly property VeQuickItem _state: VeQuickItem { uid: root.uid + "/Session/State" }
	readonly property VeQuickItem _review: VeQuickItem { uid: root.uid + "/Session/Review" }
	readonly property VeQuickItem _errorCode: VeQuickItem { uid: root.uid + "/Session/ErrorCode" }
	readonly property VeQuickItem _error: VeQuickItem { uid: root.uid + "/Session/Error" }
	readonly property VeQuickItem _canConfirm: VeQuickItem { uid: root.uid + "/Session/CanConfirm" }
	readonly property VeQuickItem _canCancel: VeQuickItem { uid: root.uid + "/Session/CanCancel" }
	readonly property VeQuickItem _transferReady: VeQuickItem { uid: root.uid + "/Session/Transfer/Ready" }
	readonly property VeQuickItem _capabilityRef: VeQuickItem { uid: root.uid + "/Session/Transfer/CapabilityRef" }
	readonly property VeQuickItem _expires: VeQuickItem { uid: root.uid + "/Session/Transfer/Expires" }
	readonly property VeQuickItem _fileSize: VeQuickItem { uid: root.uid + "/Session/Transfer/FileSize" }
	readonly property VeQuickItem _bytesTransferred: VeQuickItem { uid: root.uid + "/Session/Transfer/BytesTransferred" }
	readonly property VeQuickItem _filename: VeQuickItem { uid: root.uid + "/Session/Transfer/Filename" }
	readonly property VeQuickItem _venusOsVersion: VeQuickItem { uid: Services.platform.serviceUid + "/Firmware/Installed/Version" }
}
