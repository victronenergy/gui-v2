/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.impl as CP
import Victron.VenusOS

/*
	A list setting item with additional secondary text.

	On Wasm, where text cannot be selected, a copyable item with secondary text shows a copy icon,
	and activating the item copies that text to the clipboard.
*/
ListSetting {
	id: root

	property VeQuickItem dataItem: VeQuickItem {}
	property string secondaryText: dataItem?.value ?? ""
	property color secondaryTextColor: Theme.color_font_secondary
	property bool copyable

	function click() {
		if (interactive && BackendConnection.copyToClipboard(secondaryText)) {
			//% "Copied to clipboard"
			Global.showToastNotification(VenusOS.Notification_Info, qsTrId("listtext_copied_to_clipboard"), 3000)
		}
	}

	interactive: copyable && Qt.platform.os === "wasm" && secondaryText.length > 0
	rightPadding: rightInset + horizontalContentPadding
			+ (interactive ? spacing + Theme.geometry_icon_size_medium : 0)

	contentItem: ListItemLabelLayout {
		primaryText: root.text
		primaryLabel.font: root.font
		primaryLabel.textFormat: root.textFormat
		secondaryText: root.secondaryText
		secondaryLabel.color: root.secondaryTextColor
	}

	Loader {
		anchors.fill: root.background
		active: root.interactive
		sourceComponent: ListPressArea {
			onClicked: root.click()

			CP.ColorImage {
				z: 1
				anchors {
					right: parent.right
					rightMargin: root.horizontalContentPadding
					verticalCenter: parent.verticalCenter
				}
				source: "qrc:/images/icon_copy_32.svg"
				color: Theme.color_listItem_forwardIcon
			}
		}
	}

	Keys.onSpacePressed: click()
}
