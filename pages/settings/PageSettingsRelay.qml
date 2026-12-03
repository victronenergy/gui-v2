/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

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
		model: VisibleItemModel {

			ListRadioButtonGroup {
				id: relayFunction

				text: relay1State.seen
					  //% "Function (relay 1)"
					? qsTrId("settings_relay_function_relay1")
					  //% "Function"
					: qsTrId("settings_relay_function")
				dataItem.uid: Services.settings.serviceUid + "/Settings/Relay/Function"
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

			ListRadioButtonGroup {
				id: relayPolaritySwitch
				text: relay1State.seen
					  //% "Polarity (relay 1)"
					? qsTrId("settings_relay_polarity_relay1")
					  //% "Polarity"
					: qsTrId("settings_relay_polarity")
				dataItem.uid: Services.settings.serviceUid + "/Settings/Relay/Polarity"
				preferredVisible: [VenusOS.SwitchableOutput_Function_Alarm, VenusOS.SwitchableOutput_Function_Manual].indexOf(relayFunction.currentValue) >= 0
				optionModel: [
					//% "Normally open"
					{ display: qsTrId("settings_relay_normally_open"), value: 0 },
					//% "Normally closed"
					{ display: qsTrId("settings_relay_normally_closed"), value: 1 },
				]
			}

			ListRadioButtonGroup {
				id: relay1Function

				//% "Function (relay 2)"
				text: qsTrId("settings_relay_function_relay2")
				dataItem.uid: Services.settings.serviceUid + "/Settings/Relay/1/Function"
				preferredVisible: relay1State.seen
				optionModel: [
					{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Disabled), value: VenusOS.SwitchableOutput_Function_Disabled },
					{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Manual), value: VenusOS.SwitchableOutput_Function_Manual },
					{ display: VenusOS.switchableOutput_functionToText(VenusOS.SwitchableOutput_Function_Temperature), value: VenusOS.SwitchableOutput_Function_Temperature },
				]
				onOptionClicked: function(index) {
					root.notifyRelayFunctionChange(optionModel[index].value)
				}
			}

			ListRadioButtonGroup {
				id: relay1PolaritySwitch
				//% "Polarity (relay 2)"
				text: qsTrId("settings_relay_polarity_relay2")
				dataItem.uid: Services.settings.serviceUid + "/Settings/Relay/1/Polarity"
				preferredVisible: relay1Function.currentValue === VenusOS.SwitchableOutput_Function_Manual
				optionModel: relayPolaritySwitch.optionModel
			}

			ListNavigation {
				//% "Temperature control rules"
				text: qsTrId("settings_relay_temp_control_rules")
				preferredVisible: relayFunction.currentValue === VenusOS.SwitchableOutput_Function_Temperature
					|| relay1Function.currentValue === VenusOS.SwitchableOutput_Function_Temperature
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/PageSettingsRelayTempSensors.qml", { title: text })
				}
			}
		}
	}

	VeQuickItem {
		id: relay1State
		uid: Services.system.serviceUid + "/Relay/1/State"
	}
}
