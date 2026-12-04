/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import QtQuick.Controls.impl as CP

Page {
	id: root

	required property string bindPrefix

	GradientListView {
		id: chargerListView

		model: ListItemComponentModel {
			ListItemComponent {
				id: networkModeEnabled
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Link/NetworkMode" }
				preferredVisible: dataItem.valid

				ListText {
					//% "Networked"
					text: qsTrId("charger_networked")
					dataItem: listItemComponent.dataItem
					secondaryText: dataItem.valid ? CommonWords.yesOrNo(dataItem.value & 1) : ""
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.network_status
					secondaryText: Services.settings.networkStatusToText(dataItem.value)
					dataItem.uid: root.bindPrefix + "/Link/NetworkStatus"
				}
			}

			ListItemComponent {
				id: networkModeMode
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Link/NetworkMode" }
				preferredVisible: dataItem.valid && networkModeEnabled.dataItem.value

				ListText {
					//% "Mode setting"
					text: qsTrId("charger_mode_setting")
					secondaryText: {
						if (!dataItem.valid) {
							return ""
						}
						switch (dataItem.value & 0xE) {
						case 0:
							//% "Standalone"
							return qsTrId("charger_standalone")
						case 2:
							//% "Charge"
							return qsTrId("charger_charge")
						case 4:
							//% "External control"
							return qsTrId("charger_external_control")
						case 6:
							//% "Charge & HUB-1"
							return qsTrId("charger_charge_hub_1")
						case 8:
							//% "BMS"
							return qsTrId("charger_bms")
						case 0xA:
							//% "Charge & BMS"
							return qsTrId("charger_charge_bms")
						case 0xC:
							//% "Ext. Control & BMS"
							return qsTrId("charger_ext_control_bms")
						case 0xE:
							//% "Charge, Hub-1 & BMS"
							return qsTrId("charger_charge_hub_1_bms")
						default:
							return ""
						}
					}
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Link/NetworkMode" }
				preferredVisible: dataItem.valid && networkModeEnabled.dataItem.value && ((dataItem.value & 0x30) > 0x00)

				ListText {
					//% "Master setting"
					text: qsTrId("charger_master_setting")
					secondaryText: {
						if (!dataItem.valid) {
							return ""
						}
						switch (dataItem.value & 0x30) {
						case 0x00:
							//% "Slave"
							return qsTrId("charger_slave")
						case 0x10:
							//% "Group master"
							return qsTrId("charger_group_master")
						case 0x20:
							//% "Charge master"
							return qsTrId("charger_charge_master")
						case 0x30:
							//% "Group & Charge master"
							return qsTrId("charger_group_charge_master")
						default:
							return ""
						}
					}
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Link/ChargeVoltage" }
				preferredVisible: dataItem.valid && networkModeEnabled.dataItem.value > 0 && (networkModeMode.dataItem.value & 0x04)

				ListQuantity {
					//% "Charge voltage"
					text: qsTrId("charger_charge_voltage")
					dataItem: listItemComponent.dataItem
					unit: VenusOS.Units_Volt_DC
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Link/ChargeCurrent" }
				preferredVisible: dataItem.valid && networkModeEnabled.dataItem.value > 0 && (networkModeMode.dataItem.value & 0x08)

				ListText {
					text: CommonWords.charge_current
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: bmsControlled
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/BmsPresent" }
				preferredVisible: dataItem.valid

				ListText {
					text: CommonWords.bms_controlled
					secondaryText: CommonWords.yesOrNo(dataItem.value)
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: bmsControlled.dataItem.value === 1

				ListButton {
					text: CommonWords.bms_control
					secondaryText: CommonWords.reset
					onClicked: {
						bmsControlled.dataItem.setValue(0)
					}
				}
			}

			ListItemComponent {
				preferredVisible: bmsControlled.dataItem.value === 1

				ListInfoLabel {
					text: CommonWords.bms_control_info
				}
			}
		}
	}
}
