/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The apps and the file exchange session of venus-extension-manager, from BaseExtensionManager,
	with the texts that are shown for them.

	The pages use Services.extensionManager, which lasts while gui-v2 runs, so that this GUI still
	follows its own session after the UI is reloaded, such as when an app that has plugins is
	updated. The results of this GUI's own requests and sessions are shown in toasts from here, as
	they may come after the user has left the Apps page.
*/
BaseExtensionManager {
	id: root

	// A failure without an error code has ExtensionManager_Error_None, which has no text of its own.
	function errorText(code) {
		const text = VenusOS.extensionManager_errorToText(code)
		if (text.length > 0) {
			return text
		} else if (code === VenusOS.ExtensionManager_Error_None) {
			return CommonWords.error
		}
		//: %1 = an error code number
		//% "Error %1"
		return qsTrId("extensionmanager_error_code").arg(code)
	}

	function failureText(code, filename) {
		if (code === VenusOS.ExtensionManager_Error_AlreadyInstalled && isPartnerPackFile(filename)) {
			//% "This GX already has a partner pack, and only one can be installed."
			return qsTrId("extensionmanager_error_partner_pack_installed")
		}
		return errorText(code)
	}

	// This is not in BaseExtensionManager, as a binding that calls a C++ function is not updated
	// when a property that the function reads, such as firmwareVersion, changes.
	function isCompatible(minVenusOs) {
		return !minVenusOs || !firmwareVersion || versionAtLeast(firmwareVersion, minVenusOs)
	}

	function _showToast(text) {
		Global.showToastNotification(VenusOS.Notification_Info, text, 5000, Qt.PlainText)
	}

	function _fileTooLargeText(forUpdate) {
		const maxSize = forUpdate ? updateMaxTransferSize : installMaxTransferSize
		if (maxSize <= 0) {
			//% "This file is too large."
			return qsTrId("extensionmanager_file_too_large_no_size")
		}
		return forUpdate
				//: %1 = a size, such as "8.0 MB"
				//% "This file is too large. The largest file that can update an app is %1."
				? qsTrId("extensionmanager_update_file_too_large").arg(formatSize(maxSize))
				//: %1 = a size, such as "8.0 MB"
				//% "This file is too large. The largest file that can be added is %1."
				: qsTrId("extensionmanager_file_too_large").arg(formatSize(maxSize))
	}

	// The text is made when the toast is shown, so that it is in the language that is in use then.
	function _showResult() {
		if (!_result || Global.startupPhase !== VenusOS.Startup_Phase_Running) {
			return
		}
		const result = _result
		_result = null
		let text
		if (result.failed) {
			const reason = failureText(result.errorCode, result.filename)
			text = result.isUpdate
					//: %1 = why the app could not be updated
					//% "The app could not be updated. %1"
					? qsTrId("extensionmanager_update_failed").arg(reason)
					//: %1 = why the app could not be added
					//% "The app could not be added. %1"
					: qsTrId("extensionmanager_add_failed").arg(reason)
		} else if (result.isUpdate) {
			text = result.title.length > 0
					//: %1 = the app's name
					//% "%1 updated."
					? qsTrId("extensionmanager_updated").arg(result.title)
					//% "App updated."
					: qsTrId("extensionmanager_updated_no_title")
		} else if (isPartnerPackFile(result.filename)) {
			// Unlike an app, a partner pack cannot be turned on or off in the Apps page, so the toast
			// does not say that it is turned off.
			text = result.title.length > 0
					//: %1 = the partner pack's name
					//% "%1 added."
					? qsTrId("extensionmanager_partner_pack_added").arg(result.title)
					//% "Partner pack added."
					: qsTrId("extensionmanager_partner_pack_added_no_title")
		} else {
			text = result.title.length > 0
					//: %1 = the app's name
					//% "%1 added. It is turned off."
					? qsTrId("extensionmanager_added").arg(result.title)
					//% "App added. It is turned off."
					: qsTrId("extensionmanager_added_no_title")
		}
		Global.showToastNotification(VenusOS.Notification_Info, text, 5000, Qt.PlainText)
	}

	// The toasts wait until the UI is shown, as removing an app that has plugins reloads the UI.
	function _showRemoved() {
		if (_removedTitles.length === 0 || Global.startupPhase !== VenusOS.Startup_Phase_Running) {
			return
		}
		const titles = _removedTitles
		_removedTitles = []
		for (const title of titles) {
			//: %1 = the app's name
			//% "%1 removed."
			const text = qsTrId("extensionmanager_removed").arg(title)
			Global.showToastNotification(VenusOS.Notification_Info, text, 3000, Qt.PlainText)
		}
	}

	// The result of this GUI's own session, until it is shown.
	property var _result
	// The titles of the removed apps, until the toasts are shown.
	property var _removedTitles: []

	onRequestRefused: (errorCode, error) => _showToast(errorText(errorCode))
	onOwnSessionResult: function(failed, isUpdate, title, errorCode, filename) {
		_result = {
			"failed": failed,
			"isUpdate": isUpdate,
			"title": title,
			"errorCode": errorCode,
			"filename": filename
		}
		_showResult()
	}
	onAppRemoved: (appTitle) => {
		_removedTitles = _removedTitles.concat([appTitle])
		_showRemoved()
	}
	onFileTooLarge: (forUpdate) => _showToast(_fileTooLargeText(forUpdate))
	// The GX device refuses a file that is too large with 413, and a file that there is not enough
	// storage for with 507.
	onFileNotSent: (status) => _showToast(status === 413 ? _fileTooLargeText(isUpdate)
			: status === 507 ? errorText(VenusOS.ExtensionManager_Error_NoSpace)
			//% "The file could not be sent."
			: qsTrId("extensionmanager_upload_failed"))

	readonly property Connections _globalConnections: Connections {
		target: Global
		function onStartupPhaseChanged() {
			root._showResult()
			root._showRemoved()
		}
	}
}
