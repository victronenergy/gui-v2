/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// What a file exchange session received, from /FileExchange/Session/Review, for the user to
// confirm or cancel. It comes from the file, so it is shown as plain text only.
Page {
	id: root

	required property FileExchangeAction fileExchangeAction
	readonly property var review: FileExchange.review
	readonly property bool isApp: FileExchange.action === "app-install" || FileExchange.action === "app-update"
	property string sessionId: FileExchange.sessionId
	property bool confirming

	readonly property bool isUpdate: !!root.review.installedVersion
	// The app needs a newer Venus OS than this GX runs. The app manager doesn't refuse it, but it
	// can't be used here, so it isn't offered.
	readonly property bool compatible: !root.isApp || FileExchange.runsOn(root.review.MinVenusOs)

	function confirm() {
		root.confirming = true
		// Later, once the click has been handled.
		Qt.callLater(root.fileExchangeAction.confirm, root)
	}

	Component.onCompleted: root.fileExchangeAction._reviewPageOpen = true
	Component.onDestruction: {
		root.fileExchangeAction._reviewPageOpen = false
		// Back cancels the review.
		if (!root.confirming && FileExchange.state === VenusOS.FileExchange_State_Review
				&& FileExchange.sessionId === root.sessionId && FileExchange.canCancel) {
			FileExchange.control("cancel")
		}
	}

	// A value from the file, shown as plain text only, with an optional caption under it.
	component ReviewText : ListSetting {
		id: reviewText

		property string secondaryText
		property string caption

		preferredVisible: secondaryText.length > 0
		contentItem: Item {
			// Fixed, as ListButtonCaptionContent's: from the caption's unwrapped width, the height
			// would depend on itself. A Column's implicit size is read-only, so it is wrapped.
			implicitWidth: Theme.geometry_listItem_width
			implicitHeight: reviewColumn.implicitHeight

			Column {
				id: reviewColumn

				width: parent.width
				spacing: reviewCaption.text.length > 0 ? Theme.geometry_listItem_content_verticalSpacing : 0

				ListItemLabelLayout {
					width: parent.width
					primaryText: reviewText.text
					primaryLabel.font: reviewText.font
					primaryLabel.textFormat: reviewText.textFormat
					secondaryText: reviewText.secondaryText
					secondaryLabel.textFormat: Text.PlainText
				}

				CaptionLabel {
					id: reviewCaption
					width: parent.width
					text: reviewText.caption
					textFormat: Text.PlainText
				}
			}
		}
	}

	Connections {
		target: FileExchange
		function onStateChanged() {
			if (root.confirming || FileExchange.sessionId !== root.sessionId
					|| FileExchange.state === VenusOS.FileExchange_State_Review) {
				return
			}
			// The review ran out of time, or the session was cancelled elsewhere.
			if (FileExchange.state === VenusOS.FileExchange_State_Failed) {
				const reason = FileExchange.errorSummary(FileExchange.errorCode, FileExchange.error)
				const title = root.fileExchangeAction.failedTitle || FileExchange.failedText
				Global.showToastNotification(VenusOS.Notification_Warning, reason ? title + "\n" + reason : title, 5000)
			}
			if (FileExchange.ended) {
				FileExchange.control("dismiss")
			}
			root.fileExchangeAction.finish(root)
		}
		function onSessionIdChanged() {
			if (!root.confirming && FileExchange.sessionId !== root.sessionId) {
				root.fileExchangeAction.finish(root)
			}
		}
	}

	GradientListView {
		model: VisibleItemModel {
			ListText {
				//% "Cannot add this app"
				text: qsTrId("fileexchange_review_cannot_add_app")
				preferredVisible: !root.compatible

				ListCaptionAttachment {
					// Only while shown: a caption on a hidden item makes a binding loop.
					caption: root.compatible ? "" : FileExchange.requiresText(root.review.MinVenusOs || "")
				}
			}

			// The app's name, with what it does under it.
			ReviewText {
				text: root.review.AppName || ""
				textFormat: Text.PlainText
				preferredVisible: root.isApp && text.length > 0
				caption: root.review.Description || ""
			}

			ReviewText {
				//% "Installed version"
				text: qsTrId("fileexchange_review_installed_version")
				secondaryText: root.review.installedVersion || ""
			}

			ReviewText {
				text: root.isUpdate
					  //% "New version"
					? qsTrId("fileexchange_review_new_version")
					  //% "Version"
					: qsTrId("fileexchange_review_version")
				secondaryText: root.isApp ? root.review.Version || "" : ""
			}

			ReviewText {
				//% "Works with"
				text: qsTrId("fileexchange_review_works_with")
				secondaryText: root.isApp ? FileExchange.worksWithText(root.review.MinVenusOs || "") : ""
			}

			ReviewText {
				//% "Company"
				text: qsTrId("fileexchange_review_company")
				secondaryText: root.isApp ? root.review.Company || "" : ""
				//% "Not a Victron Energy app. For help, contact this company."
				caption: qsTrId("fileexchange_review_company_caption")
			}

			ReviewText {
				//% "Size"
				text: qsTrId("fileexchange_review_size")
				secondaryText: root.isApp && root.review.appSize !== undefined ? FileExchange.sizeText(root.review.appSize) : ""
			}

			SettingsListHeader {
				//% "Adds"
				text: qsTrId("fileexchange_review_adds")
				preferredVisible: addsRepeater.count > 0
			}

			SettingsColumn {
				width: parent ? parent.width : 0
				preferredVisible: addsRepeater.count > 0

				Repeater {
					id: addsRepeater
					model: root.isApp ? FileExchange.componentTexts(parseInt(root.review.Components) || 0) : []
					delegate: ListText {
						required property string modelData
						text: modelData
					}
				}
			}

			ListButton {
				id: confirmButton

				text: root.isUpdate
					  //% "Update app"
					? qsTrId("fileexchange_review_update_app")
					: root.fileExchangeAction.confirmText
				secondaryText: root.fileExchangeAction.confirmButtonText
				writeAccessLevel: VenusOS.User_AccessType_User
				interactive: FileExchange.canConfirm && root.compatible && !root.confirming
				contentItem: ListButtonCaptionContent {
					listItem: confirmButton
					//% "Settings are kept."
					caption: root.isUpdate ? qsTrId("fileexchange_review_settings_kept") : ""
				}
				onClicked: {
					if (root.fileExchangeAction.confirmTitle) {
						Global.dialogLayer.open(confirmDialogComponent)
					} else {
						root.confirm()
					}
				}
			}

			SettingsListHeader {
				//% "License"
				text: qsTrId("fileexchange_review_license")
				preferredVisible: root.isApp && !!root.review.license
			}

			PrimaryListLabel {
				text: root.review.license || ""
				textFormat: Text.PlainText
				font.pixelSize: Theme.font_size_caption
				color: Theme.color_font_secondary
				preferredVisible: root.isApp && text.length > 0
			}
		}
	}

	Component {
		id: confirmDialogComponent

		ModalWarningDialog {
			title: root.fileExchangeAction.confirmTitle
			description: root.fileExchangeAction.confirmDescription.arg(root.review.AppName || "")
			dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
			onAccepted: root.confirming = true
			// Later, once the dialog layer has let this dialog go.
			onClosed: if (root.confirming) Qt.callLater(root.fileExchangeAction.confirm, root)
		}
	}
}
