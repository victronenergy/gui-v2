/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	The apps that venus-extension-manager has installed, and a button that adds an app or a partner pack.
	A partner pack is not listed.

	While this page, an app's page (PageSettingsApp) or the review page (PageSettingsAppReview) is
	the current page, this page shows this GUI's own session in a dialog (AppSessionDialog), apart
	from the review, which has its own page.
*/
Page {
	id: root

	readonly property ExtensionManager extensionManager: Services.extensionManager

	// True while this GUI's own session is active.
	readonly property bool sessionShown: extensionManager.isOwnSession && extensionManager.isAppSession
			&& extensionManager.sessionActive

	property AppSessionDialog _sessionDialog
	// The session and state in which the user closed the dialog, so that it is not opened again
	// until the state changes, or the user opens it.
	property string _closedDialogSessionId
	property int _closedDialogState: -1
	// The session whose review page the user left, so that it is not pushed again.
	property string _reviewClosedSessionId
	// The AppId of the app to open when the current page is this page again.
	property string _openAppId

	// Starts adding an app or a partner pack, or updating the app whose AppId is updateAppId.
	function addApp(updateAppId) {
		root._resetClosedDialog()
		extensionManager.startSession(updateAppId)
	}

	// Shows the session again, after its dialog or review page was closed.
	function showSession() {
		root._resetClosedDialog()
		root._reviewClosedSessionId = ""
		root._followSession()
	}

	// Called when the review page is about to be popped, such as when the user leaves it.
	function leaveReview() {
		if (!extensionManager.isOwnSession || extensionManager.sessionState !== VenusOS.FileExchange_State_Review) {
			return
		}
		root._reviewClosedSessionId = extensionManager.sessionId
		if (extensionManager.canCancel) {
			extensionManager.cancel()
		}
	}

	function appUid(appId) {
		return extensionManager.serviceUid + "/GxApps/" + appId
	}

	// The text that says why an app cannot be added or updated now, or "" if it can.
	function unavailableText(forUpdate) {
		if (!extensionManager.running) {
			//% "The app manager is not running."
			return qsTrId("pagesettingsapps_not_running")
		} else if (extensionManager.mode === VenusOS.ExtensionManager_Mode_SafeMode) {
			//% "Safe mode is on. Apps can only be removed."
			return qsTrId("pagesettingsapps_safe_mode")
		} else if (extensionManager.mode !== VenusOS.ExtensionManager_Mode_Normal) {
			//% "Apps cannot be added, updated or removed on this GX."
			return qsTrId("pagesettingsapps_locked")
		} else if (!(forUpdate ? extensionManager.updateAvailable : extensionManager.installAvailable)) {
			return (forUpdate ? extensionManager.updateUnavailableReason : extensionManager.installUnavailableReason)
						=== VenusOS.FileExchange_UnavailableReason_BackendUnavailable
					//% "The storage for apps is not available."
					? qsTrId("pagesettingsapps_no_storage")
					: forUpdate
						//% "Apps cannot be updated now."
						? qsTrId("pagesettingsapps_update_unavailable")
						//% "Apps cannot be added now."
						: qsTrId("pagesettingsapps_unavailable")
		} else if (extensionManager.sessionActive && !extensionManager.isOwnSession) {
			return root.sessionText()
		}
		return ""
	}

	// The text that says that a session stops apps being added, updated or removed now, or "" if
	// there is no session.
	function sessionText() {
		if (extensionManager.sessionActive && !extensionManager.isOwnSession) {
			return extensionManager.sessionEnded
					// The GUI that started the session has not dismissed it yet.
					//% "Busy. Try again shortly."
					? qsTrId("pagesettingsapps_busy")
					//% "Another upload is in progress."
					: qsTrId("pagesettingsapps_other_session")
		} else if (extensionManager.sessionActive || extensionManager.ownSessionStarting) {
			//% "An app is being added or updated."
			return qsTrId("pagesettingsapp_session_active")
		}
		return ""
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
		if (root._closedDialogSessionId === extensionManager.sessionId && root._closedDialogState === extensionManager.sessionState) {
			return
		}
		// Do not cover another dialog.
		if (Global.dialogLayer.currentDialog) {
			return
		}
		root._sessionDialog = Global.dialogLayer.open(sessionDialogComponent, { "extensionManager": root.extensionManager })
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

	// Shows the session's current step. Called when the session or the current page changes.
	function _followSession() {
		const currentPage = Global.mainView?.currentPage
		if (!_isAppsPage(currentPage) || Global.mainView.animating) {
			return
		}
		const state = extensionManager.sessionState
		if (!root.sessionShown) {
			_closeSessionDialog()
			if (!_popReviewPage() && root._openAppId.length > 0 && currentPage === root) {
				const appId = root._openAppId
				root._openAppId = ""
				Global.pageManager.pushPage("/pages/settings/PageSettingsApp.qml",
						{ "appsPage": root, "appId": appId })
			}
			return
		}

		switch (state) {
		case VenusOS.FileExchange_State_Review:
			_closeSessionDialog()
			if (root._reviewClosedSessionId !== extensionManager.sessionId) {
				_pushReviewPage()
			}
			break
		case VenusOS.FileExchange_State_Processing:
			// The dialog covers the review page, which stays until the session ends.
			_openSessionDialog()
			break
		case VenusOS.FileExchange_State_Complete:
		case VenusOS.FileExchange_State_Cancelled:
			// ExtensionManager shows the result, and dismisses the session.
			_closeSessionDialog()
			_popReviewPage()
			break
		case VenusOS.FileExchange_State_Failed:
			_popReviewPage()
			_openSessionDialog()
			break
		default:
			// Preparing, Waiting, Receiving or Validating.
			_popReviewPage()
			_openSessionDialog()
			break
		}
	}

	Component.onCompleted: {
		extensionManager.appsPage = root
		Qt.callLater(root._followSession)
	}

	Connections {
		target: root.extensionManager

		function onSessionStateChanged() { Qt.callLater(root._followSession) }
		function onSessionIdChanged() { Qt.callLater(root._followSession) }
		function onIsAppSessionChanged() { Qt.callLater(root._followSession) }
		function onIsOwnSessionChanged() { Qt.callLater(root._followSession) }

		function onAppAdded(appId) {
			root._openAppId = appId
			Qt.callLater(root._followSession)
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

	Component {
		id: sessionDialogComponent

		AppSessionDialog {
			onAccepted: root._dialogClosedByUser()
			onRejected: root._dialogClosedByUser()
		}
	}

	function _dialogClosedByUser() {
		root._closedDialogSessionId = extensionManager.sessionId
		root._closedDialogState = extensionManager.sessionState
	}

	GradientListView {
		readonly property Item focusedItem: activeFocus && Global.keyNavigationEnabled
				? Window.activeFocusItem
				: null

		// The apps are in one row, which can be taller than the view. The built-in ListView
		// scrolling only shows the start of a row, so instead, scroll to show the focused item.
		highlightFollowsCurrentItem: false
		onFocusedItemChanged: {
			if (focusedItem) {
				scrollToFocusedItem(focusedItem)
			}
		}

		model: ListItemComponentModel {
			ListItemComponent {
				AppUploadButton {
					id: addButton

					readonly property string unavailableText: root.unavailableText(false)

					text: CommonWords.add_app
					secondaryText: root.extensionManager.uploader.supported
							? CommonWords.upload
							//% "Show QR code"
							: qsTrId("pagesettingsapps_show_qr_code")
					available: root.sessionShown || (unavailableText.length === 0 && root.extensionManager.canStartInstall)
					caption: root.sessionShown
							? (root.extensionManager.isUpdate
								//% "An app is being updated."
								? qsTrId("pagesettingsapps_session_update")
								//% "An app is being added."
								: qsTrId("pagesettingsapps_session_add"))
							: addButton.unavailableText.length > 0
								? addButton.unavailableText
								: root.extensionManager.uploader.supported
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
				preferredVisible: root.extensionManager.appsModel.rowCount > 0

				SettingsListHeader {
					//% "Installed"
					text: qsTrId("pagesettingsapps_installed")
				}
			}

			ListItemComponent {
				preferredVisible: root.extensionManager.appsModel.rowCount > 0

				SettingsColumn {
					width: parent ? parent.width : 0

					Repeater {
						model: root.extensionManager.appsModel
						delegate: ListNavigation {
							id: appDelegate

							required property VeQItem item
							readonly property string uid: item.itemParent().uid
							readonly property string appId: uid.substring(uid.lastIndexOf("/") + 1)

							// A corrupt app has an empty AppName.
							text: item.value || appId
							textFormat: Text.PlainText
							secondaryText: corruptItem.value === 1 ? CommonWords.failed
									: !root.extensionManager.isCompatible(minVenusOsItem.value ?? "")
										//% "Not compatible"
										? qsTrId("pagesettingsapps_not_compatible")
									: startEnableItem.value === 1 ? CommonWords.enabled
									: CommonWords.disabled
							// The color of the app's plugins, which marks what they add.
							indicatorColor: {
								const plugins = GuiPluginLoader.plugins
								for (let i = 0; i < plugins.length; ++i) {
									if (plugins[i].name.startsWith(appDelegate.appId + ".")) {
										return plugins[i].color
									}
								}
								return "transparent"
							}

							onClicked: Global.pageManager.pushPage("/pages/settings/PageSettingsApp.qml",
									{ "appsPage": root, "appId": appDelegate.appId })

							VeQuickItem {
								id: startEnableItem
								uid: appDelegate.uid + "/StartEnable"
							}
							VeQuickItem {
								id: corruptItem
								uid: appDelegate.uid + "/Corrupt"
							}
							VeQuickItem {
								id: minVenusOsItem
								uid: appDelegate.uid + "/MinVenusOs"
							}
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: root.extensionManager.appsModel.rowCount === 0 && root.extensionManager.running

				PrimaryListLabel {
					//% "No apps are installed."
					text: qsTrId("pagesettingsapps_no_apps")
				}
			}
		}
	}
}
