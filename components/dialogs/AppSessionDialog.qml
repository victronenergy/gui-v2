/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

/*
	Shows this GUI's own session, which adds an app or a partner pack, or updates an app, apart
	from the review, which has its own page (PageSettingsAppReview).
*/
ModalDialog {
	id: root

	required property ExtensionManager extensionManager
	// Sends the file, when gui-v2 runs in a browser.
	readonly property AppFileUploader uploader: extensionManager.uploader

	readonly property int sessionState: extensionManager.sessionState
	readonly property bool waiting: sessionState === VenusOS.FileExchange_State_Preparing
			|| sessionState === VenusOS.FileExchange_State_Waiting
	readonly property bool receiving: sessionState === VenusOS.FileExchange_State_Receiving
	readonly property bool validating: sessionState === VenusOS.FileExchange_State_Validating
	readonly property bool processing: sessionState === VenusOS.FileExchange_State_Processing
	readonly property bool failed: sessionState === VenusOS.FileExchange_State_Failed
	readonly property bool usesUploader: !!uploader && uploader.supported
	readonly property bool sendingFile: usesUploader && waiting
			&& (uploader.uploading || uploader.fileName.length > 0)
	// The QR code lets a phone send a file to the session, so it is shown once the session is
	// ready for the file.
	readonly property bool showsQrCode: !usesUploader
			&& sessionState === VenusOS.FileExchange_State_Waiting && extensionManager.transferReady
			&& extensionManager.uploadUrl.length > 0
	readonly property int qrCodeSize: Theme.geometry_icon_size_medium * 4
	readonly property real qrCodeWidth: qrCodeSize + Theme.geometry_modalDialog_content_spacing

	readonly property string bodyText: {
		if (showsQrCode) {
			//% "Scan to send the app file from your phone. Your phone must be on the same network. Or go to:"
			return qsTrId("appsessiondialog_scan_body")
		} else if (sendingFile || receiving) {
			const fileName = extensionManager.filename || (usesUploader ? uploader.fileName : "")
			return fileName.length > 0
					//: %1 = the name of the file that is being sent
					//% "Sending %1"
					? qsTrId("appsessiondialog_sending_file").arg(fileName)
					//% "Sending the file."
					: qsTrId("appsessiondialog_sending")
		} else if (waiting) {
			return !usesUploader && extensionManager.gxAddress.length === 0
					//% "This GX has no network address. Connect it to a network, then try again."
					? qsTrId("appsessiondialog_no_address")
					//% "Waiting for the file."
					: qsTrId("appsessiondialog_waiting")
		} else if (validating) {
			//% "Checking the file."
			return qsTrId("appsessiondialog_checking")
		} else if (processing) {
			return extensionManager.isUpdate
					//% "Updating the app."
					? qsTrId("appsessiondialog_updating")
					//% "Adding the app."
					: qsTrId("appsessiondialog_adding")
		} else if (failed) {
			const reason = extensionManager.failureText(extensionManager.errorCode, extensionManager.filename)
			return extensionManager.filename.length > 0
					//: %1 = why the file was refused, %2 = the name of the file
					//% "%1\n\nFile: %2"
					? qsTrId("appsessiondialog_failed_file").arg(reason).arg(extensionManager.filename)
					: reason
		}
		return ""
	}

	// Adding or updating an app needs the Installer access level. Close does the same as Cancel:
	// see _closed().
	readonly property bool buttonCancels: !failed && !showsQrCode && extensionManager.canCancel
			&& Services.settings.canAccess(VenusOS.User_AccessType_Installer)

	title: failed
			? (extensionManager.isUpdate
				? CommonWords.cannot_update_app
				//% "Cannot add this file"
				: qsTrId("appsessiondialog_cannot_add"))
			: showsQrCode
				//% "Scan to add an app"
				? qsTrId("appsessiondialog_scan_title")
				: extensionManager.isUpdate ? CommonWords.update_app : CommonWords.add_app
	// The title is drawn in the content, beside the QR code.
	headerShowsTitles: false
	// For errors 310 to 320, the spec (issue #3349) asks for an Upload button that dismisses the
	// failed session and starts another. Only Close is offered for now, because we have not decided:
	// - what to show if the browser's file picker is closed without a file
	// - what to show if another GUI starts a session between the dismiss and the new start
	// - whether other errors, such as 333 OlderVersion, should offer Upload too
	dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkOnly
	acceptText: buttonCancels ? CommonWords.cancel : CommonWords.close_action
	footer.focus: true

	onAccepted: _closed()
	onRejected: _closed()

	function _closed() {
		if (failed) {
			extensionManager.dismiss()
		} else if (extensionManager.canCancel) {
			extensionManager.cancel()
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
							? "image://QZXing/encode/" + root.extensionManager.uploadUrl + "?correctionLevel=M&format=qrcode"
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
					text: root.extensionManager.uploadUrl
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
					to: Math.max(1, root.extensionManager.fileSize)
					value: root.extensionManager.bytesTransferred
					indeterminate: !root.receiving || root.extensionManager.fileSize <= 0
					visible: root.sendingFile || root.receiving || root.validating || root.processing
					Layout.fillWidth: true
				}

				Label {
					objectName: "progressText"
					//: %1 = the size of the part of the file that has been received, %2 = the size of the file
					//% "%1 of %2"
					text: qsTrId("appsessiondialog_progress")
							.arg(root.extensionManager.formatSize(root.extensionManager.bytesTransferred))
							.arg(root.extensionManager.formatSize(root.extensionManager.fileSize))
					color: Theme.color_font_secondary
					font.pixelSize: Theme.font_dialog_body_secondary_size
					horizontalAlignment: Text.AlignHCenter
					visible: root.receiving && root.extensionManager.fileSize > 0
					Layout.fillWidth: true
				}
			}
		}
	}
}
