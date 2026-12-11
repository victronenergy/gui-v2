/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The apps that venus-app-manager has installed, and a button that adds an app.

	Adding or updating an app is a file exchange session, which every GUI shares. While this page,
	an app's page (PageSettingsApp) or the review page is the current page, this page follows the
	session: it shows the session in a dialog (AppSessionDialog), and the review on its own page
	(PageSettingsAppReview). While the settings page of an app's plugin is open, the session is not
	followed until the user goes back. When an app that this GUI added has been added, this page
	opens the app's page once this page is the current page.
*/
Page {
	id: root

	readonly property AppManager appManager: AppManager {}
	// Sends the file from the browser, when gui-v2 runs in a browser.
	readonly property AppFileUploader uploader: AppFileUploader {}

	// Starts adding an app, or updating the app named updateName. In a browser, the file is
	// chosen first, and the session starts when it has been chosen.
	function addApp(updateName) {
		root._resetClosedDialog()
		root._updateName = updateName
		if (uploader.supported) {
			uploader.chooseFile(".gxa,.gxb")
		} else {
			root._startSession()
		}
	}

	// Shows the session again, after its dialog or review page was closed.
	function showSession() {
		root._resetClosedDialog()
		root._reviewClosedSessionId = ""
		root._followSession()
	}

	// Called when the review page is about to be popped, such as when the user leaves it. If the
	// session is still in review and is this GUI's own, cancels it. Another GUI's session is left
	// to that GUI, as its user may still be reviewing it.
	function leaveReview() {
		if (appManager.sessionState !== VenusOS.FileExchange_State_Review) {
			return
		}
		// Do not show the review again, while the cancel is written, or until the user opens it.
		root._reviewClosedSessionId = appManager.sessionId
		if (appManager.isOwnSession && appManager.canCancel) {
			appManager.cancel()
		}
	}

	function appUid(appName) {
		return appManager.serviceUid + "/GxApps/" + appName
	}

	// The text that says why an app cannot be added or updated now, or "" if it can.
	function unavailableText(forUpdate) {
		if (!appManager.running) {
			//% "The app manager is not running."
			return qsTrId("pagesettingsapps_not_running")
		} else if (appManager.mode === VenusOS.AppManager_Mode_SafeMode) {
			//% "Safe mode is on. Apps can only be removed."
			return qsTrId("pagesettingsapps_safe_mode")
		} else if (appManager.mode !== VenusOS.AppManager_Mode_Normal) {
			//% "Apps cannot be added, updated or removed on this GX."
			return qsTrId("pagesettingsapps_locked")
		} else if (!(forUpdate ? appManager.updateAvailable : appManager.installAvailable)) {
			return (forUpdate ? appManager.updateUnavailableReason : appManager.installUnavailableReason)
						=== VenusOS.FileExchange_UnavailableReason_BackendUnavailable
					//% "The storage for apps is not available."
					? qsTrId("pagesettingsapps_no_storage")
					: forUpdate
						//% "Apps cannot be updated now."
						? qsTrId("pagesettingsapps_update_unavailable")
						//% "Apps cannot be added now."
						: qsTrId("pagesettingsapps_unavailable")
		} else if (appManager.sessionActive && !(appManager.isAppSession && !_sessionEndedElsewhere)) {
			//% "Busy. Try again shortly."
			return qsTrId("pagesettingsapps_busy")
		}
		return ""
	}

	// True while a session that this GUI can show is active.
	readonly property bool sessionShown: appManager.isAppSession && appManager.sessionActive
			&& !_sessionEndedElsewhere

	// The review of the current session, or null. It is kept after the review step, while the
	// session lasts.
	readonly property var sessionReview: appManager.review
			?? (_sessionReviewId.length > 0 && _sessionReviewId === appManager.sessionId ? _sessionReview : null)

	// A session that another GUI started has ended. That GUI shows the result, and dismisses it.
	readonly property bool _sessionEndedElsewhere: appManager.sessionEnded && !appManager.isOwnSession

	property string _updateName
	property AppSessionDialog _sessionDialog
	// The session and state in which the user closed the dialog, so that it is not opened again
	// until the state changes, or the user opens it.
	property string _closedDialogSessionId
	property int _closedDialogState: -1
	// The session whose review page the user left, so that it is not pushed again.
	property string _reviewClosedSessionId
	// The session whose end this GUI has handled.
	property string _handledSessionId
	// The review of the current session, which is kept for when the session has ended.
	property var _sessionReview
	property string _sessionReviewId
	// The app to open when the current page is this page again.
	property string _openAppName

	function _startSession() {
		if (root._updateName.length > 0) {
			appManager.startUpdate(root._updateName)
		} else {
			appManager.startInstall()
		}
	}

	function _resetClosedDialog() {
		root._closedDialogSessionId = ""
		root._closedDialogState = -1
	}

	function _isAppsPage(page) {
		return !!page && (page === root || page.appsPage === root)
	}

	function _isReviewPage(page) {
		return _isAppsPage(page) && !!page.isAppReviewPage
	}

	function _openSessionDialog() {
		if (root._sessionDialog) {
			return
		}
		if (root._closedDialogSessionId === appManager.sessionId && root._closedDialogState === appManager.sessionState) {
			return
		}
		// Do not cover another dialog.
		if (Global.dialogLayer.currentDialog) {
			return
		}
		root._sessionDialog = Global.dialogLayer.open(sessionDialogComponent,
				{ "appManager": root.appManager, "uploader": root.uploader })
	}

	function _closeSessionDialog() {
		if (root._sessionDialog) {
			root._sessionDialog.close()
			root._sessionDialog = null
		}
	}

	function _popReviewPage() {
		const page = Global.mainView.currentPage
		if (_isReviewPage(page)) {
			Global.pageManager.popToAbovePage(page)
			return true
		}
		return false
	}

	function _pushReviewPage() {
		if (!_isReviewPage(Global.mainView.currentPage)) {
			Global.pageManager.pushPage("/pages/settings/PageSettingsAppReview.qml", { "appsPage": root })
		}
	}

	function _showToast(text) {
		Global.showToastNotification(VenusOS.Notification_Info, text, 5000, Qt.PlainText)
	}

	// Only the GUI whose session it is dismisses the session when it ends, and only while its Apps
	// page exists, as the page keeps the session's id. If that page is gone before the session
	// ends, such as when the user went back, closed the browser tab, or the UI was reloaded, no
	// GUI dismisses the session. On every GUI, the Apps page then shows "Busy. Try again
	// shortly.", and no app can be added or updated, until venus-app-manager clears the session.
	// So venus-app-manager needs to clear an ended session that no GUI dismisses, such as after a
	// time-out.
	function _handleSessionEnd() {
		const state = appManager.sessionState
		if (!appManager.isOwnSession || root._handledSessionId === appManager.sessionId) {
			return
		}
		root._handledSessionId = appManager.sessionId
		if (state === VenusOS.FileExchange_State_Complete) {
			const review = root._sessionReviewId === appManager.sessionId ? root._sessionReview : null
			const title = review ? (review.title || review.name) : ""
			if (appManager.isUpdate) {
				_showToast(title.length > 0
						//: %1 = the app's name
						//% "%1 updated."
						? qsTrId("pagesettingsapps_updated").arg(title)
						//% "App updated."
						: qsTrId("pagesettingsapps_updated_no_title"))
			} else {
				_showToast(title.length > 0
						//: %1 = the app's name
						//% "%1 added. It is turned off."
						? qsTrId("pagesettingsapps_added").arg(title)
						//% "App added. It is turned off."
						: qsTrId("pagesettingsapps_added_no_title"))
				root._openAppName = review ? review.name : ""
			}
		}
		// A failed session is dismissed from its dialog, so that the user can read why.
		if (state !== VenusOS.FileExchange_State_Failed) {
			appManager.dismiss()
		}
	}

	// Shows the session's current step. Called when the session or the current page changes.
	function _followSession() {
		const currentPage = Global.mainView?.currentPage
		if (!_isAppsPage(currentPage) || Global.mainView.animating) {
			return
		}
		const state = appManager.sessionState
		if (appManager.review && appManager.sessionId.length > 0) {
			root._sessionReview = appManager.review
			root._sessionReviewId = appManager.sessionId
		}
		if (!appManager.sessionActive || !appManager.isAppSession) {
			_closeSessionDialog()
			if (!_popReviewPage() && root._openAppName.length > 0 && currentPage === root) {
				const appName = root._openAppName
				root._openAppName = ""
				Global.pageManager.pushPage("/pages/settings/PageSettingsApp.qml",
						{ "appsPage": root, "appName": appName })
			}
			if (!uploader.uploading) {
				uploader.clear()
			}
			return
		}

		switch (state) {
		case VenusOS.FileExchange_State_Review:
			_closeSessionDialog()
			if (root._reviewClosedSessionId !== appManager.sessionId) {
				_pushReviewPage()
			}
			break
		case VenusOS.FileExchange_State_Processing:
			// The dialog covers the review page, which stays until the session ends.
			_openSessionDialog()
			break
		case VenusOS.FileExchange_State_Complete:
		case VenusOS.FileExchange_State_Cancelled:
			_closeSessionDialog()
			_popReviewPage()
			_handleSessionEnd()
			break
		case VenusOS.FileExchange_State_Failed:
			_popReviewPage()
			if (appManager.isOwnSession) {
				_openSessionDialog()
			} else {
				_closeSessionDialog()
			}
			break
		default:
			// Preparing, Waiting, Receiving or Validating.
			_popReviewPage()
			_openSessionDialog()
			break
		}
		_sendFile()
	}

	// In a browser, sends the chosen file when this GUI's session is ready for it.
	function _sendFile() {
		if (uploader.supported && uploader.fileName.length > 0 && !uploader.uploading
				&& appManager.isOwnSession && appManager.transferReady
				&& appManager.sessionState === VenusOS.FileExchange_State_Waiting
				&& appManager.capabilityRef.length > 0) {
			uploader.upload(appManager.capabilityRef)
		}
	}

	Component.onCompleted: Qt.callLater(root._followSession)

	Connections {
		target: root.appManager

		function onSessionStateChanged() { Qt.callLater(root._followSession) }
		function onSessionIdChanged() { Qt.callLater(root._followSession) }
		function onIsAppSessionChanged() { Qt.callLater(root._followSession) }
		function onIsOwnSessionChanged() { Qt.callLater(root._followSession) }
		function onTransferReadyChanged() { Qt.callLater(root._followSession) }
		function onCapabilityRefChanged() { Qt.callLater(root._followSession) }

		function onRequestRefused(errorCode, error) {
			if (!root.uploader.uploading) {
				root.uploader.clear()
			}
			root._showToast(root.appManager.errorText(errorCode))
		}
	}

	Connections {
		target: Global.mainView
		ignoreUnknownSignals: true

		// The dialog layer closes the dialog when the current page changes, so follow the
		// session after that.
		function onCurrentPageChanged() { Qt.callLater(root._followSession) }
		function onAnimatingChanged() {
			if (!Global.mainView.animating) {
				Qt.callLater(root._followSession)
			}
		}
	}

	// The session dialog is not opened over another dialog, so follow the session again when the
	// other dialog has closed.
	Connections {
		target: Global.dialogLayer
		ignoreUnknownSignals: true

		function onCurrentDialogChanged() {
			if (!Global.dialogLayer.currentDialog) {
				Qt.callLater(root._followSession)
			}
		}
	}

	Connections {
		target: root.uploader

		function onFileChosen() {
			if (root.appManager.maxTransferSize > 0 && root.uploader.fileSize > root.appManager.maxTransferSize) {
				//: %1 = a size, such as "8.0 MB"
				//% "This file is too large. The largest file that can be added is %1."
				root._showToast(qsTrId("pagesettingsapps_file_too_large")
						.arg(root.appManager.formatSize(root.appManager.maxTransferSize)))
				root.uploader.clear()
				return
			}
			root._startSession()
		}

		function onUploadFinished() {
			root.uploader.clear()
		}

		function onUploadFailed(message) {
			root.uploader.clear()
			// The message comes from the GX device or the browser, and is not one of gui-v2's
			// translated texts, so it is only logged.
			if (message.length > 0) {
				console.warn("PageSettingsApps: the file could not be sent:", message)
			}
			// If the session has ended, such as when the user cancelled it, there is nothing to say.
			if (root.appManager.isOwnSession
					&& (root.appManager.sessionState === VenusOS.FileExchange_State_Waiting
						|| root.appManager.sessionState === VenusOS.FileExchange_State_Receiving)) {
				//% "The file could not be sent."
				root._showToast(qsTrId("pagesettingsapps_upload_failed"))
				root.appManager.cancel()
			}
		}
	}

	Component {
		id: sessionDialogComponent

		AppSessionDialog {
			onAccepted: root._dialogClosedByUser()
			onRejected: root._dialogClosedByUser()
		}
	}

	function _dialogClosedByUser() {
		root._closedDialogSessionId = appManager.sessionId
		root._closedDialogState = appManager.sessionState
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				AppUploadButton {
					id: addButton

					readonly property string unavailableText: root.unavailableText(false)

					text: CommonWords.add_app
					secondaryText: root.uploader.supported
							? CommonWords.upload
							//% "Show QR code"
							: qsTrId("pagesettingsapps_show_qr_code")
					available: root.sessionShown || (unavailableText.length === 0 && root.appManager.canStartInstall)
					caption: root.sessionShown
							? (root.appManager.isUpdate
								//% "An app is being updated."
								? qsTrId("pagesettingsapps_session_update")
								//% "An app is being added."
								: qsTrId("pagesettingsapps_session_add"))
							: addButton.unavailableText.length > 0
								? addButton.unavailableText
								: root.uploader.supported
									? ""
									//% "Add an app from your phone or a computer on the same network."
									: qsTrId("pagesettingsapps_add_caption")
					onClicked: {
						if (root.sessionShown) {
							root.showSession()
						} else {
							root.addApp("")
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: root.appManager.appsModel.rowCount > 0

				SettingsListHeader {
					//% "Installed"
					text: qsTrId("pagesettingsapps_installed")
				}
			}

			ListItemComponent {
				preferredVisible: root.appManager.appsModel.rowCount > 0

				SettingsColumn {
					width: parent ? parent.width : 0

					Repeater {
						model: root.appManager.appsModel
						delegate: ListNavigation {
							id: appDelegate

							required property VeQItem item
							readonly property string uid: item.itemParent().uid
							// The app's name in the path, which names its folder.
							readonly property string appName: uid.substring(uid.lastIndexOf("/") + 1)

							text: titleItem.value || item.value || appName
							textFormat: Text.PlainText
							// Shows /StartEnable, as the switch on the app's page does.
							secondaryText: corruptItem.value === 1 ? CommonWords.failed
									: startEnableItem.value === 1 ? CommonWords.enabled
									: CommonWords.disabled

							onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsApp.qml",
									{ "appsPage": root, "appName": appDelegate.appName })

							VeQuickItem {
								id: titleItem
								uid: appDelegate.uid + "/Title"
							}
							VeQuickItem {
								id: startEnableItem
								uid: appDelegate.uid + "/StartEnable"
							}
							VeQuickItem {
								id: corruptItem
								uid: appDelegate.uid + "/Corrupt"
							}
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: root.appManager.appsModel.rowCount === 0 && root.appManager.running

				PrimaryListLabel {
					//% "No apps are installed."
					text: qsTrId("pagesettingsapps_no_apps")
				}
			}
		}
	}
}
