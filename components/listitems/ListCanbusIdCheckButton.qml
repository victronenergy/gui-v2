/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

ListButton {
	id: root

	property string caption

	//% "Check unique id numbers"
	text: qsTrId("settings_canbus_unique_id_choose")

	contentItem: Item {
		implicitWidth: Theme.geometry_listItem_width
		implicitHeight: contentLayout.isMultiLine || root.caption.length > 0 ? contentLayout.implicitHeight : 0

		ListItemLoaderLayout {
			id: contentLayout

			anchors.verticalCenter: parent.verticalCenter
			width: parent.width
			text: root.text
			label.font: root.font
			loader.sourceComponent: ListItemButton {
				enabled: root.clickable && !root.readOnly
				text: root.secondaryText
				focusPolicy: Qt.NoFocus
				onClicked: root.click()
			}

			CaptionLabel {
				text: root.caption
				visible: text.length > 0
				Layout.fillWidth: true
				Layout.columnSpan: parent.columns
			}
		}
	}
}
