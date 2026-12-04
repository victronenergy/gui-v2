/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// Dialog for changing the charging mode for EVCS chargers

ModalDialog {
	id: root

	property int mode

	title: CommonWords.mode

	contentItem: ModalDialog.FocusableContentItem {
		dialog: root

		implicitHeight: contentColumn.implicitHeight

		SettingsColumn {
			id: contentColumn
			x: Theme.geometry_modalDialog_content_horizontalMargin
			width: parent.width - (2 * Theme.geometry_modalDialog_content_horizontalMargin)

			Repeater {
				id: repeater
				model: Services.evChargers.modeOptionModel
				delegate: SettingsColumn {
					width: parent.width

					ListRadioButton {
						flat: true
						checked: modelData.value === root.mode
						text: modelData.display
						writeAccessLevel: VenusOS.User_AccessType_User
						onClicked: root.mode = modelData.value
					}

					FlatListItemSeparator {
						width: parent.width
						visible: model.index !== repeater.count - 1
					}
				}
			}
		}
	}
}
