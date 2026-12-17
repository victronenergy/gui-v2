/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

/*
	Shows a name and a description, and a link as a QR code and as text.
	Set secondaryTitle for a detail above the title, such as a version.
*/
ModalDialog {
	id: root

	required property string name
	required property string description
	required property string url
	readonly property bool portrait: Theme.screenSize === Theme.Portrait

	title: CommonWords.more_info
	dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkOnly
	acceptText: CommonWords.close_action
	// The content has nothing to focus, so key navigation starts on Close.
	footer.focus: true

	contentItem: Item {
		implicitWidth: Theme.geometry_modalDialog_width
		implicitHeight: children[0].implicitHeight // the contentLayout

		GridLayout {
			anchors {
				left: parent.left
				leftMargin: Theme.geometry_modalDialog_content_horizontalMargin_small
				right: parent.right
				rightMargin: Theme.geometry_modalDialog_content_horizontalMargin_small
				verticalCenter: parent.verticalCenter
			}
			// When the dialog would be taller than the screen, the description is shortened.
			height: Math.min(implicitHeight, parent.height)
			// In portrait, the dialog is too narrow for the text beside the QR code.
			columns: root.portrait ? 1 : 2
			columnSpacing: Theme.geometry_modalDialog_content_horizontalMargin_small
			rowSpacing: Theme.geometry_modalDialog_content_spacing

			QrCode {
				text: root.url
				Layout.alignment: root.portrait ? Qt.AlignHCenter : Qt.AlignTop
			}

			ColumnLayout {
				spacing: Theme.geometry_modalDialog_content_spacing

				Layout.fillWidth: true
				Layout.fillHeight: true

				Label {
					text: root.name
					color: Theme.color_font_primary
					font.pixelSize: Theme.font_dialog_body_size_large
					wrapMode: Text.Wrap
					Layout.fillWidth: true
				}

				Label {
					text: root.description
					color: Theme.color_font_secondary
					font.pixelSize: Theme.font_dialog_body_size
					wrapMode: Text.Wrap
					elide: Text.ElideRight
					visible: text.length > 0
					Layout.fillWidth: true
					Layout.fillHeight: true
					Layout.maximumHeight: implicitHeight
				}

				Label {
					// The text uses markup to colour the url, so any markup characters in the url are escaped.
					text: CommonWords.scan_qr_code_with_phone.arg("<font color=\"%1\">%2</font>"
							.arg(Theme.color_font_primary)
							.arg(root.url.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")))
					color: Theme.color_font_secondary
					font.pixelSize: Theme.font_dialog_body_size
					wrapMode: Text.Wrap
					Layout.fillWidth: true
					Layout.topMargin: Theme.geometry_modalDialog_content_spacing
				}
			}
		}
	}
}
