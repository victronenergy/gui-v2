/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string inputUid

	GenericInput {
		id: genericInput
		uid: root.inputUid
	}

	// For Aurelia products, some settings are not visible at the user-access level. For now, hard
	// code this configuration in gui-v2, but later on we will generalise this to configure the
	// setting visibility in the backend data values instead. See #2941.
	VeQuickItem {
		id: productId

		readonly property bool isAurelia: valid && (value === ProductInfo.ProductId_Dcdb_Aurelia)

		uid: genericInput.serviceUid + "/ProductId"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListIOChannelNameField {
					dataItem.uid: genericInput.uid + "/Settings/CustomName"
				}
			}

			ListItemComponent {
				ListIOChannelGroupField {
					dataItem.uid: genericInput.uid + "/Settings/Group"
				}
			}

			ListItemComponent {
				ListIOChannelTypeRadioButtonGroup {
					ioChannel: genericInput
				}
			}

			ListItemComponent {
				ListIOChannelShowDetails {
					capabilitiesUid: genericInput.serviceUid + "/SwitchableOutput/Capabilities"
					showUiUid: genericInput.uid + "/Settings/ShowUIInput"
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: genericInput.uid + "/Settings/Invert" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Invert"
					text: qsTrId("page_generic_input_invert")
					writeAccessLevel: VenusOS.User_AccessType_User
					dataItem: listItemComponent.dataItem
					optionModel: [
						//% "Normal"
						{ display: qsTrId("iochannel_invert_normal"), value: 0 },
						//% "Inverted"
						{ display: qsTrId("iochannel_invert_inverted"), value: 1 },
					]
				}
			}

			ListItemComponent {
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User
				dataItem: VeQuickItem { uid: genericInput.uid + "/Settings/DigitalInputMode" }

				ListRadioButtonGroup {
					//% "Input mode"
					text: qsTrId("iochannel_input_mode")
					writeAccessLevel: VenusOS.User_AccessType_User
					dataItem: listItemComponent.dataItem
					optionModel: [
						{ display: CommonWords.disabled, value: 0 },
						//% "Sensor | Outputs → follow state"
						{ display: qsTrId("iochannel_digital_input_mode_follow_state"), value: 1 },
						//% "Switch | Outputs → follow position"
						{ display: qsTrId("iochannel_digital_input_mode_follow_position"), value: 2 },
						//% "Switch | Outputs → toggle on change"
						{ display: qsTrId("iochannel_digital_input_mode_toggle_on_change"), value: 3 },
						//% "Button | Outputs → toggle on press"
						{ display: qsTrId("iochannel_digital_input_mode_toggle_on_press"), value: 4 },
						//% "Button | Outputs → toggle and dim"
						{ display: qsTrId("iochannel_digital_input_mode_toggle_and_dim"), value: 5 },
					]
				}
			}
		}
	}
}
