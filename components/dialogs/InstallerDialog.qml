/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl as CP
import Victron.VenusOS

ModalDialog {
	id: root

	// The company name is content, not the dialog title. A title would draw the header bar.
	property string companyTitle: GuiPluginLoader.installer.title
	readonly property url logo: GuiPluginLoader.installer.logo
	readonly property string contactName: GuiPluginLoader.installer.contactName
	readonly property string phone: GuiPluginLoader.installer.phone
	readonly property string email: GuiPluginLoader.installer.email
	readonly property string website: GuiPluginLoader.installer.website

	readonly property bool hasWebsite: website.length > 0
	readonly property bool portrait: Theme.screenSize === Theme.Portrait
	readonly property string websiteQrSource: hasWebsite
			? "image://QZXing/encode/" + website + "?correctionLevel=M&format=qrcode"
			: ""

	dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkOnly
	//% "Close"
	acceptText: qsTrId("installerdialog_close")
	header: null
	footer.focus: true

	contentItem: ModalDialog.FocusableContentItem {
		focus: false
		implicitHeight: content.implicitHeight

		ColumnLayout {
			id: content

			anchors.left: parent.left
			anchors.right: parent.right
			anchors.leftMargin: Theme.geometry_modalDialog_content_horizontalMargin
			anchors.rightMargin: Theme.geometry_modalDialog_content_horizontalMargin
			spacing: Theme.geometry_modalDialog_content_spacing

			RowLayout {
				Layout.fillWidth: true
				spacing: Theme.geometry_modalDialog_content_spacing

				ColumnLayout {
					objectName: "details"
					Layout.fillWidth: true
					Layout.alignment: Qt.AlignTop
					spacing: Theme.geometry_modalDialog_content_spacing

					CP.ColorImage {
						objectName: "installerLogo"
						source: root.logo
						color: Theme.color_font_primary
						fillMode: Image.PreserveAspectFit
						horizontalAlignment: Image.AlignLeft
						verticalAlignment: Image.AlignVCenter
						// Source aspect, not the size set below. 48 tall, and no wider than 200.
						readonly property real sourceAspect: implicitHeight > 0 ? implicitWidth / implicitHeight : 1
						height: Math.min(48, sourceAspect > 0 ? 200 / sourceAspect : 48)
						width: height * sourceAspect

						Layout.alignment: Qt.AlignLeft
					}

					Label {
						objectName: "companyTitle"
						text: root.companyTitle
						color: Theme.color_font_primary
						font.pixelSize: Theme.font_size_body3
						wrapMode: Text.Wrap
						Layout.fillWidth: true
					}

					GridLayout {
						columns: 2
						columnSpacing: Theme.geometry_modalDialog_content_spacing
						rowSpacing: Theme.geometry_modalDialog_content_spacing
						Layout.fillWidth: true

						Label {
							//% "Contact:"
							text: qsTrId("installerdialog_contact")
							color: Theme.color_font_secondary
							font.pixelSize: Theme.font_size_caption
							visible: contactValue.visible
						}
						Label {
							id: contactValue
							objectName: "contactValue"
							text: root.contactName
							color: Theme.color_font_primary
							font.pixelSize: Theme.font_size_body2
							wrapMode: Text.Wrap
							visible: text.length > 0
							Layout.fillWidth: true
						}

						Label {
							//% "Phone:"
							text: qsTrId("installerdialog_phone")
							color: Theme.color_font_secondary
							font.pixelSize: Theme.font_size_caption
							visible: phoneValue.visible
						}
						Label {
							id: phoneValue
							objectName: "phoneValue"
							text: root.phone
							color: Theme.color_font_primary
							font.pixelSize: Theme.font_size_body2
							wrapMode: Text.Wrap
							visible: text.length > 0
							Layout.fillWidth: true
						}

						Label {
							//% "Email:"
							text: qsTrId("installerdialog_email")
							color: Theme.color_font_secondary
							font.pixelSize: Theme.font_size_caption
							visible: emailValue.visible
						}
						Label {
							id: emailValue
							objectName: "emailValue"
							text: root.email
							color: Theme.color_font_primary
							font.pixelSize: Theme.font_size_body2
							wrapMode: Text.Wrap
							visible: text.length > 0
							Layout.fillWidth: true
						}

						Label {
							//% "Website:"
							text: qsTrId("installerdialog_website")
							color: Theme.color_font_secondary
							font.pixelSize: Theme.font_size_caption
							visible: websiteValue.visible
						}
						Label {
							id: websiteValue
							objectName: "websiteValue"
							text: root.website
							color: Theme.color_font_primary
							font.pixelSize: Theme.font_size_body2
							wrapMode: Text.Wrap
							visible: text.length > 0
							Layout.fillWidth: true
						}
					}
				}

				Loader {
					Layout.alignment: Qt.AlignVCenter
					active: root.hasWebsite && !root.portrait
					sourceComponent: qrColumn
				}
			}

			Loader {
				Layout.alignment: Qt.AlignHCenter
				active: root.hasWebsite && root.portrait
				sourceComponent: qrColumn
			}
		}
	}

	Component {
		id: qrColumn

		Column {
			objectName: "websiteQr"
			spacing: Theme.geometry_modalDialog_content_spacing

			Rectangle {
				color: Theme.color_white
				width: Theme.geometry_icon_size_medium * 4 + Theme.geometry_modalDialog_content_spacing
				height: width

				Image {
					objectName: "websiteQrImage"
					readonly property int qrCodeSize: Theme.geometry_icon_size_medium * 4
					anchors.fill: parent
					anchors.margins: Theme.geometry_modalDialog_content_spacing / 2
					source: root.websiteQrSource
					sourceSize: Qt.size(qrCodeSize, qrCodeSize)
					fillMode: Image.PreserveAspectFit
				}
			}

			Label {
				width: parent.width
				horizontalAlignment: Text.AlignHCenter
				color: Theme.color_font_secondary
				font.pixelSize: Theme.font_size_caption
				wrapMode: Text.Wrap
				//% "Scan for website"
				text: qsTrId("installerdialog_scan_for_website")
			}
		}
	}
}
