/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// Dialog for changing the ESS mode on acsystem services, that is Multi-RS
// and HS-19 systems.

ModalDialog {
	id: root

	property int essMode

	//% "ESS mode"
	title: qsTrId("controlcard_inverter_charger_ess_mode")
	contentItem: ModalDialog.FocusableContentItem {
		dialog: root

		implicitHeight: contentColumn.implicitHeight

		SettingsColumn {
			id: contentColumn
			x: Theme.geometry_modalDialog_content_horizontalMargin
			width: parent.width - (2 * Theme.geometry_modalDialog_content_horizontalMargin)

			Repeater {
				id: repeater
				model: Services.settings.ess.stateModel
				delegate: SettingsColumn {
					width: parent.width

					ListRadioButton {
						flat: true
						checked: modelData.value === root.essMode
						text: modelData.display
						onClicked: root.essMode = modelData.value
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
