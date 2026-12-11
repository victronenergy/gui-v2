/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Controls.impl as CP
import Victron.VenusOS

/*
	Asks whether to remove an app. Remove asks venus-extension-manager to remove it. Once the app is no
	longer listed, a toast says that it was removed.
*/
ModalDialog {
	id: root

	required property ExtensionManager extensionManager
	// The app's AppId, in the /GxApps/<AppId> path.
	required property string appId
	// The app's title, shown above the question. It is shown as plain text.
	required property string appTitle

	//% "Remove app?"
	title: qsTrId("appremovedialog_title")
	headerShowsTitles: false
	dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
	acceptText: CommonWords.remove
	// The access level may be lowered while the dialog is open, such as on another display. Apps
	// may also stop being removable, such as when venus-extension-manager stops or another GUI starts a
	// session.
	canAccept: Services.settings.canAccess(VenusOS.User_AccessType_Installer)
			&& root.extensionManager.canRemoveApp
	footer.focus: true

	onAccepted: {
		root.extensionManager.watchRemoval(root.appId, root.appTitle)
		removeItem.setValue(1)
	}

	VeQuickItem {
		id: removeItem
		uid: root.extensionManager.serviceUid + "/GxApps/" + root.appId + "/Remove"
	}

	contentItem: Column {
		spacing: Theme.geometry_modalDialog_content_spacing
		bottomPadding: Theme.geometry_modalDialog_content_spacing

		CP.IconImage {
			anchors.horizontalCenter: parent.horizontalCenter
			source: "qrc:/images/icon_alarm_48.svg"
			color: Theme.color_warning
		}

		Column {
			anchors {
				left: parent.left
				leftMargin: Theme.geometry_page_content_horizontalMargin
				right: parent.right
				rightMargin: Theme.geometry_page_content_horizontalMargin
			}

			Label {
				objectName: "appTitle"
				width: parent.width
				text: root.appTitle
				textFormat: Text.PlainText
				font.pixelSize: Theme.font_dialog_secondaryTitle_size
				horizontalAlignment: Text.AlignHCenter
				elide: Text.ElideRight
			}

			Label {
				width: parent.width
				text: root.title
				font.pixelSize: Theme.font_dialog_title_size
				horizontalAlignment: Text.AlignHCenter
				wrapMode: Text.Wrap
			}
		}

		Label {
			anchors {
				left: parent.left
				leftMargin: Theme.geometry_page_content_horizontalMargin
				right: parent.right
				rightMargin: Theme.geometry_page_content_horizontalMargin
			}
			//% "Its settings are deleted too. This cannot be undone."
			text: qsTrId("appremovedialog_description")
			font.pixelSize: Theme.font_dialog_body_size
			horizontalAlignment: Text.AlignHCenter
			wrapMode: Text.Wrap
		}
	}
}
