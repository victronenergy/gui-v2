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

	readonly property InstallerInformation information: Services.installerInformation
	readonly property bool hasContact: information.contactName.length > 0
	readonly property bool hasTelephone: information.telephone.length > 0
	readonly property bool hasEmail: information.contactEmail.length > 0
	readonly property bool hasWebsite: information.companySite.length > 0
	readonly property bool portrait: Theme.screenSize === Theme.Portrait
	readonly property string websiteQrSource: hasWebsite
			? "image://QZXing/encode/" + information.companySite + "?correctionLevel=M&format=qrcode"
			: ""
	// BackendConnection.openUrl() opens a new browser tab or window on wasm, and does nothing elsewhere.
	property bool websiteIsLink: Qt.platform.os === "wasm"
	readonly property bool showsQrCode: hasWebsite && !websiteIsLink && !portrait
	readonly property real qrCodeWidth: Theme.geometry_icon_size_medium * 4 + Theme.geometry_modalDialog_content_spacing
	// BackendConnection.openUrl() puts this address in a script, so a quote, a backslash or a space is not opened.
	readonly property string websiteUrl: {
		const site = information.companySite
		// A colon followed by a digit is a port, not a scheme.
		const url = /^https?:\/\//i.test(site) ? site
				: /^[a-z][a-z0-9+.-]*:(?!\d)/i.test(site) ? ""
				: "https://" + site
		return site.length > 0 && /^[^\s"'\\]+$/.test(url) ? url : ""
	}

	//% "Contact"
	readonly property string contactTitle: qsTrId("installerdialog_contact")
	//% "Phone"
	readonly property string telephoneTitle: qsTrId("installerdialog_phone")
	//% "Email"
	readonly property string emailTitle: qsTrId("installerdialog_email")
	//% "Website"
	readonly property string websiteTitle: qsTrId("installerdialog_website")

	readonly property bool showsDetailsList: portrait && (hasContact || hasTelephone || hasEmail || hasWebsite)

	//% "Installer info"
	title: qsTrId("installerdialog_title")
	dialogDoneOptions: portrait ? VenusOS.ModalDialog_DoneOptions_CancelOnly : VenusOS.ModalDialog_DoneOptions_OkOnly
	//% "Close"
	acceptText: qsTrId("installerdialog_close")
	// In landscape, the company name stands in for a title, so there is no header.
	header.visible: portrait
	topPadding: topInset + (portrait ? Theme.geometry_modalDialog_topPadding
			: Theme.geometry_modalDialog_content_horizontalMargin / 2)
	// In portrait, the dialog uses the page background, so the rows stand out.
	backgroundColor: portrait ? Theme.color_page_background : Theme.color_background_secondary
	footer.visible: !portrait
	footer.focus: !portrait
	// Up moves the focus from Close to the website only when the website is a link.
	footer.KeyNavigation.up: Global.keyNavigationEnabled && !portrait
			&& contentLoader.item?.websiteLinkButton?.enabled ? contentLoader.item.websiteLinkButton : null

	contentItem: ModalDialog.FocusableContentItem {
		dialog: root

		focus: root.portrait
		implicitHeight: contentLoader.implicitHeight
		clip: true

		Loader {
			id: contentLoader

			width: parent.width
			focus: true
			sourceComponent: root.portrait ? portraitContent : landscapeContent
		}
	}

	// The logo and the company name, above the other details.
	component Heading : ColumnLayout {
		id: heading

		required property InstallerInformation information

		spacing: Theme.geometry_modalDialog_content_spacing

		InstallerLogo {
			objectName: "installerLogo"
			source: heading.information.logo
			maximumWidth: Theme.geometry_installerDialog_logo_maximumWidth
			maximumHeight: Theme.geometry_installerDialog_logo_maximumHeight
		}

		Label {
			objectName: "companyName"
			text: heading.information.companyName
			color: Theme.color_font_primary
			font.pixelSize: Theme.font_size_body3
			wrapMode: Text.Wrap
			Layout.fillWidth: true
		}
	}

	component DetailTitle : Label {
		color: Theme.color_font_primary
		font.pixelSize: Theme.font_dialog_body_size
	}

	component DetailValue : Label {
		color: Theme.color_font_secondary
		font.pixelSize: Theme.font_dialog_body_size
		wrapMode: Text.Wrap
	}

	Component {
		id: landscapeContent

		Item {
			readonly property Item websiteLinkButton: websiteLink

			implicitHeight: landscapeRow.implicitHeight

			RowLayout {
				id: landscapeRow

				anchors {
					left: parent.left
					leftMargin: Theme.geometry_modalDialog_content_horizontalMargin
					right: parent.right
					rightMargin: Theme.geometry_modalDialog_content_horizontalMargin
				}
				spacing: Theme.geometry_modalDialog_content_spacing

				ColumnLayout {
					objectName: "details"
					Layout.fillWidth: true
					Layout.alignment: Qt.AlignTop
					spacing: Theme.geometry_modalDialog_content_spacing

					Heading {
						information: root.information
						Layout.fillWidth: true
					}

					GridLayout {
						columns: 2
						columnSpacing: Theme.geometry_modalDialog_content_spacing
						rowSpacing: Theme.geometry_modalDialog_content_spacing
						Layout.fillWidth: true

						DetailTitle {
							text: root.contactTitle
							visible: contactValue.visible
						}
						DetailValue {
							id: contactValue
							objectName: "contactValue"
							text: root.information.contactName
							visible: text.length > 0
							Layout.fillWidth: true
						}

						DetailTitle {
							text: root.telephoneTitle
							visible: telephoneValue.visible
						}
						DetailValue {
							id: telephoneValue
							objectName: "telephoneValue"
							text: root.information.telephone
							visible: text.length > 0
							Layout.fillWidth: true
						}

						DetailTitle {
							text: root.emailTitle
							visible: emailValue.visible
						}
						DetailValue {
							id: emailValue
							objectName: "emailValue"
							text: root.information.contactEmail
							visible: text.length > 0
							Layout.fillWidth: true
						}

						DetailTitle {
							text: root.websiteTitle
							visible: websiteLink.visible
						}
						// A disabled button still shows the website as text.
						Button {
							id: websiteLink

							objectName: "websiteLink"
							visible: websiteValue.text.length > 0
							enabled: root.websiteIsLink && root.websiteUrl.length > 0
							focusPolicy: enabled ? Qt.TabFocus : Qt.NoFocus
							topPadding: 0
							bottomPadding: 0
							leftPadding: 0
							rightPadding: 0
							defaultBackgroundHeight: 0
							Layout.fillWidth: true
							// Only as wide as the website, so that the link's icon is beside it.
							Layout.maximumWidth: implicitWidth

							KeyNavigation.down: Global.keyNavigationEnabled ? root.footer : null
							onClicked: BackendConnection.openUrl(root.websiteUrl)

							contentItem: DetailValue {
								id: websiteValue
								objectName: "websiteValue"
								text: root.information.companySite
								rightPadding: linkIcon.visible
										? linkIcon.width + Theme.geometry_modalDialog_content_spacing / 2
										: 0

								CP.ColorImage {
									id: linkIcon
									anchors {
										right: parent.right
										verticalCenter: parent.verticalCenter
									}
									source: "qrc:/images/icon_open_link_32.svg"
									color: Theme.color_button_icon
									visible: websiteLink.enabled
								}
							}
						}
					}
				}

				Loader {
					active: root.showsQrCode
					visible: active
					sourceComponent: qrColumn
				}
			}
		}
	}

	Component {
		id: portraitContent

		ColumnLayout {
			spacing: Theme.geometry_modalDialog_content_spacing

			Heading {
				information: root.information
				Layout.fillWidth: true
				Layout.leftMargin: Theme.geometry_modalDialog_content_horizontalMargin
				Layout.rightMargin: Theme.geometry_modalDialog_content_horizontalMargin
			}

			SettingsColumn {
				id: detailsList

				objectName: "detailsList"
				visible: root.showsDetailsList
				// The space beside the list lines up the background of each row with the company
				// name.
				Layout.leftMargin: Math.max(0, Theme.geometry_modalDialog_content_horizontalMargin
						- Theme.geometry_page_content_horizontalMargin)
				Layout.rightMargin: Math.max(0, Theme.geometry_modalDialog_content_horizontalMargin
						- Theme.geometry_page_content_horizontalMargin)
				Layout.fillWidth: true
				focus: root.showsDetailsList

				ListText {
					id: contactItem

					objectName: "contactItem"
					text: root.contactTitle
					secondaryText: root.information.contactName
					preferredVisible: root.hasContact
				}

				ListText {
					id: telephoneItem

					objectName: "telephoneItem"
					text: root.telephoneTitle
					secondaryText: root.information.telephone
					preferredVisible: root.hasTelephone
				}

				ListText {
					id: emailItem

					objectName: "emailItem"
					text: root.emailTitle
					secondaryText: root.information.contactEmail
					preferredVisible: root.hasEmail
				}

				ListLink {
					id: websiteLinkItem

					objectName: "websiteLinkItem"
					text: root.websiteTitle
					url: root.websiteUrl
					linkText: root.information.companySite
					mode: VenusOS.ListLink_Mode_LinkButton
					preferredVisible: root.websiteIsLink && root.websiteUrl.length > 0
				}

				ListText {
					id: websiteTextItem

					objectName: "websiteTextItem"
					text: root.websiteTitle
					secondaryText: root.information.companySite
					preferredVisible: root.hasWebsite && !websiteLinkItem.preferredVisible
				}
			}
		}
	}

	Component {
		id: qrColumn

		Column {
			objectName: "websiteQr"
			spacing: Theme.geometry_modalDialog_content_spacing

			// A QR code must be dark on light to be scanned reliably, so it has a white background.
			Rectangle {
				color: Theme.color_white
				width: root.qrCodeWidth
				height: width

				Image {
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
