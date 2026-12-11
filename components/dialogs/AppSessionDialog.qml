/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

/*
	Shows a session that adds or updates an app. For this GUI's own session, it shows the QR code of
	the page that the file is sent from, or in a browser the file being sent. For any session, it
	shows the progress of the upload and of the checks. It also shows the session while the app is
	added after the review, and why this GUI's own session failed.

	The review is shown on its own page: see PageSettingsAppReview.qml.
*/
ModalDialog {
	id: root

	required property AppManager appManager
	// Sends the file, when gui-v2 runs in a browser.
	property AppFileUploader uploader

	readonly property int sessionState: appManager.sessionState
	readonly property bool waiting: sessionState === VenusOS.FileExchange_State_Preparing
			|| sessionState === VenusOS.FileExchange_State_Waiting
	readonly property bool receiving: sessionState === VenusOS.FileExchange_State_Receiving
	readonly property bool validating: sessionState === VenusOS.FileExchange_State_Validating
	readonly property bool processing: sessionState === VenusOS.FileExchange_State_Processing
	readonly property bool failed: sessionState === VenusOS.FileExchange_State_Failed
	readonly property bool usesUploader: !!uploader && uploader.supported
	readonly property bool sendingFile: usesUploader && waiting && appManager.isOwnSession
			&& (uploader.uploading || uploader.fileName.length > 0)
	// The QR code lets a phone send a file to the session, so it is shown only for this GUI's own
	// session.
	readonly property bool showsQrCode: !usesUploader && waiting && appManager.isOwnSession
			&& appManager.uploadUrl.length > 0
	readonly property int qrCodeSize: Theme.geometry_icon_size_medium * 4
	readonly property real qrCodeWidth: qrCodeSize + Theme.geometry_modalDialog_content_spacing

	readonly property string bodyText: {
		if (showsQrCode) {
			//% "Opens this GX in your phone's browser. Your phone must be on the same network. Or go to:"
			return qsTrId("appsessiondialog_scan_body")
		} else if (sendingFile || receiving) {
			const fileName = appManager.filename || (usesUploader ? uploader.fileName : "")
			return fileName.length > 0
					//: %1 = the name of the file that is being sent
					//% "Sending %1"
					? qsTrId("appsessiondialog_sending_file").arg(fileName)
					//% "Sending the file."
					: qsTrId("appsessiondialog_sending")
		} else if (waiting) {
			// Only this GUI's own session needs this GX's address, for the QR code.
			return !usesUploader && appManager.isOwnSession && appManager.gxAddress.length === 0
					//% "This GX has no network address. Connect it to a network, then try again."
					? qsTrId("appsessiondialog_no_address")
					//% "Waiting for the file."
					: qsTrId("appsessiondialog_waiting")
		} else if (validating) {
			//% "Checking the file."
			return qsTrId("appsessiondialog_checking")
		} else if (processing) {
			return appManager.isUpdate
					//% "Updating the app."
					? qsTrId("appsessiondialog_updating")
					//% "Adding the app."
					: qsTrId("appsessiondialog_adding")
		} else if (failed) {
			const reason = appManager.errorText(appManager.errorCode)
			return appManager.filename.length > 0
					//: %1 = why the file was refused, %2 = the name of the file
					//% "%1\n\nFile: %2"
					? qsTrId("appsessiondialog_failed_file").arg(reason).arg(appManager.filename)
					: reason
		}
		return ""
	}

	// While the session can be cancelled and no QR code is shown, the button is Cancel, which
	// cancels the session. Otherwise it is Close.
	// Closing the dialog of this GUI's own session, with Close or in any other way, also cancels
	// the session if it can be cancelled. Another GUI's session is cancelled only with Cancel, so
	// that closing the dialog on one GUI does not end a session that is being followed on another.
	readonly property bool buttonCancels: !failed && !showsQrCode && appManager.canCancel

	title: failed
			? (appManager.isUpdate
				? CommonWords.cannot_update_app
				//% "Cannot add this file"
				: qsTrId("appsessiondialog_cannot_add"))
			: showsQrCode
				//% "Scan to add an app"
				? qsTrId("appsessiondialog_scan_title")
				: appManager.isUpdate ? CommonWords.update_app : CommonWords.add_app
	// The title is drawn in the content, beside the QR code.
	headerShowsTitles: false
	dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkOnly
	acceptText: buttonCancels ? CommonWords.cancel : CommonWords.close
	footer.focus: true

	onAccepted: _closed(true)
	onRejected: _closed(false)

	function _closed(accepted) {
		if (failed) {
			if (appManager.isOwnSession) {
				appManager.dismiss()
			}
		} else if (appManager.canCancel && (appManager.isOwnSession || (accepted && buttonCancels))) {
			appManager.cancel()
		}
	}

	contentItem: Item {
		implicitWidth: Theme.geometry_modalDialog_width
		implicitHeight: contentLayout.implicitHeight + Theme.geometry_modalDialog_content_spacing

		GridLayout {
			id: contentLayout

			anchors {
				left: parent.left
				leftMargin: Theme.geometry_modalDialog_content_horizontalMargin
				right: parent.right
				rightMargin: Theme.geometry_modalDialog_content_horizontalMargin
			}
			columns: Theme.screenSize === Theme.Portrait ? 1 : 2
			columnSpacing: Theme.geometry_modalDialog_content_horizontalMargin / 2
			rowSpacing: Theme.geometry_modalDialog_content_spacing

			// A QR code must be dark on light to be scanned reliably, so it has a white background.
			Rectangle {
				objectName: "qrCode"
				color: Theme.color_white
				visible: root.showsQrCode
				Layout.preferredWidth: root.qrCodeWidth
				Layout.preferredHeight: root.qrCodeWidth
				Layout.alignment: Qt.AlignTop | Qt.AlignHCenter

				Image {
					anchors.centerIn: parent
					width: root.qrCodeSize
					height: root.qrCodeSize
					sourceSize: Qt.size(root.qrCodeSize, root.qrCodeSize)
					source: root.showsQrCode
							? "image://QZXing/encode/" + root.appManager.uploadUrl + "?correctionLevel=M&format=qrcode"
							: ""
				}
			}

			ColumnLayout {
				spacing: Theme.geometry_modalDialog_content_spacing
				Layout.fillWidth: true
				Layout.columnSpan: root.showsQrCode ? 1 : contentLayout.columns
				Layout.alignment: Qt.AlignTop

				Label {
					objectName: "title"
					text: root.title
					font.pixelSize: Theme.font_dialog_header_largeSize
					wrapMode: Text.Wrap
					horizontalAlignment: root.showsQrCode ? Text.AlignLeft : Text.AlignHCenter
					Layout.fillWidth: true
				}

				Label {
					objectName: "body"
					text: root.bodyText
					textFormat: Text.PlainText
					color: Theme.color_font_secondary
					font.pixelSize: Theme.font_dialog_body_size
					wrapMode: Text.Wrap
					horizontalAlignment: root.showsQrCode ? Text.AlignLeft : Text.AlignHCenter
					visible: text.length > 0
					Layout.fillWidth: true
				}

				Label {
					objectName: "uploadUrl"
					text: root.appManager.uploadUrl
					textFormat: Text.PlainText
					color: Theme.color_font_primary
					font.pixelSize: Theme.font_dialog_body_size
					wrapMode: Text.WrapAnywhere
					visible: root.showsQrCode
					Layout.fillWidth: true
				}

				ProgressBar {
					objectName: "progress"
					from: 0
					to: Math.max(1, root.appManager.fileSize)
					value: root.appManager.bytesTransferred
					indeterminate: !root.receiving || root.appManager.fileSize <= 0
					visible: root.sendingFile || root.receiving || root.validating || root.processing
					Layout.fillWidth: true
				}

				Label {
					objectName: "progressText"
					//: %1 = the size of the part of the file that has been received, %2 = the size of the file
					//% "%1 of %2"
					text: qsTrId("appsessiondialog_progress")
							.arg(root.appManager.formatSize(root.appManager.bytesTransferred))
							.arg(root.appManager.formatSize(root.appManager.fileSize))
					color: Theme.color_font_secondary
					font.pixelSize: Theme.font_dialog_body_secondary_size
					horizontalAlignment: Text.AlignHCenter
					visible: root.receiving && root.appManager.fileSize > 0
					Layout.fillWidth: true
				}
			}
		}
	}
}
