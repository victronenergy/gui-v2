/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property var polarityOptions: [
		//% "Normally open"
		{ display: qsTrId("settings_relay_normally_open"), value: 0 },
		//% "Normally closed"
		{ display: qsTrId("settings_relay_normally_closed"), value: 1 },
	]

	function notifyRelayFunctionChange(relayFunction) {
		switch (relayFunction) {
		case VenusOS.SwitchableOutput_Function_GeneratorStartStop:
			//% "The Genset menu can now be found in the Devices list"
			Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_relay_genset_can_now_be_found"), 5000)
			break
		case VenusOS.SwitchableOutput_Function_Tank_Pump:
			//% "The Tank Pump menu can now be found in the Devices list"
			Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_relay_tank_pump_can_now_be_found"), 5000)
			break
		case VenusOS.SwitchableOutput_Function_Manual:
			//% "The Relay menu can now be found in the Devices list"
			Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_relay_manual_can_now_be_found"), 5000)
			break
		default:
			break
		}
	}

	IOChannelProxyModel {
		id: systemRelayModel
		sourceModel: VeQItemTableModel {
			uids: [ Services.system.serviceUid + "/SwitchableOutput" ]
			flags: VeQItemTableModel.AddChildren | VeQItemTableModel.AddNonLeaves | VeQItemTableModel.DontAddItem
		}
		filterType: IOChannelProxyModel.ManualFunction
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				id: relayFunction
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Relay/Function" }

				ListRadioButtonGroup {
					text: relay1State.seen
						  //% "Function (relay 1)"
						? qsTrId("settings_relay_function_relay1")
						  //% "Function"
						: qsTrId("settings_relay_function")
					dataItem: listItemComponent.dataItem
					optionModel: [
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Disabled), value: VenusOS.SwitchableOutput_Function_Disabled },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Alarm), value: VenusOS.SwitchableOutput_Function_Alarm },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_GeneratorStartStop), value: VenusOS.SwitchableOutput_Function_GeneratorStartStop },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_GensetHelperRelay), value: VenusOS.SwitchableOutput_Function_GensetHelperRelay },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Tank_Pump), value: VenusOS.SwitchableOutput_Function_Tank_Pump },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Manual), value: VenusOS.SwitchableOutput_Function_Manual },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Temperature), value: VenusOS.SwitchableOutput_Function_Temperature },
					]
					onOptionClicked: function(index) {
						root.notifyRelayFunctionChange(optionModel[index].value)
					}
				}
			}

			ListItemComponent {
				preferredVisible: [VenusOS.SwitchableOutput_Function_Alarm, VenusOS.SwitchableOutput_Function_Manual].indexOf(relayFunction.dataItem.value) >= 0

				ListRadioButtonGroup {
					text: relay1State.seen
						  //% "Polarity (relay 1)"
						? qsTrId("settings_relay_polarity_relay1")
						  //% "Polarity"
						: qsTrId("settings_relay_polarity")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Relay/Polarity"
					optionModel: root.polarityOptions
				}
			}

			ListItemComponent {
				id: relay1Function
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Relay/1/Function" }
				preferredVisible: relay1State.seen

				ListRadioButtonGroup {
					//% "Function (relay 2)"
					text: qsTrId("settings_relay_function_relay2")
					dataItem: listItemComponent.dataItem
					optionModel: [
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Disabled), value: VenusOS.SwitchableOutput_Function_Disabled },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Manual), value: VenusOS.SwitchableOutput_Function_Manual },
						{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Temperature), value: VenusOS.SwitchableOutput_Function_Temperature },
					]
					onOptionClicked: function(index) {
						root.notifyRelayFunctionChange(optionModel[index].value)
					}
				}
			}

			ListItemComponent {
				preferredVisible: relay1Function.dataItem.value === VenusOS.SwitchableOutput_Function_Manual

				ListRadioButtonGroup {
					//% "Polarity (relay 2)"
					text: qsTrId("settings_relay_polarity_relay2")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Relay/1/Polarity"
					optionModel: root.polarityOptions
				}
			}

			ListItemComponent {
				preferredVisible: relayFunction.dataItem.value === VenusOS.SwitchableOutput_Function_Temperature
						|| relay1Function.dataItem.value === VenusOS.SwitchableOutput_Function_Temperature

				ListNavigation {
					//% "Temperature control rules"
					text: qsTrId("settings_relay_temp_control_rules")
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageSettingsRelayTempSensors.qml", { title: text })
					}
				}
			}
		}
	}

	VeQuickItem {
		id: relay1State
		uid: Services.system.serviceUid + "/Relay/1/State"
	}
}
