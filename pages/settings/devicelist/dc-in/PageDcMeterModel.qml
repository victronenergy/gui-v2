/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponentModel {
	id: root

	property string bindPrefix

	readonly property bool isSssDcEnergyMeter: productId.value === 0xB013

	property VeQuickItem monitorMode: VeQuickItem {
		uid: root.bindPrefix + "/Settings/MonitorMode"
	}

	property VeQuickItem productId: VeQuickItem {
		uid: root.bindPrefix + "/ProductId"
	}

	ListItemComponent {
		ListDcOutputQuantityGroup {
			text: VenusOS.dcMeter_typeToText(VenusOS.dcMeter_type(BackendConnection.serviceTypeFromUid(root.bindPrefix), monitorMode.value))
			bindPrefix: root.bindPrefix
		}
	}

	ListItemComponent {
		dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Dc/0/Temperature" }
		preferredVisible: dataItem.valid

		ListQuantity {
			text: CommonWords.temperature
			dataItem: listItemComponent.dataItem
			unit: Services.settings.temperatureUnit
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Dc/1/Voltage" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Aux voltage"
			text: qsTrId("dcmeter_aux_voltage")
			unit: VenusOS.Units_Volt_DC
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		ListRelayState {
			dataItem.uid: root.bindPrefix + "/Relay/0/State"
		}
	}

	ListItemComponent {
		ListAlarmState {
			dataItem.uid: root.bindPrefix + "/Alarms/Alarm"
		}
	}

	ListItemComponent {
		preferredVisible: !isSssDcEnergyMeter

		ListNavigation {
			text: CommonWords.alarms
			onClicked: {
				Global.pageManager.pushPage("/pages/settings/devicelist/dc-in/PageDcMeterAlarms.qml",
						{ "title": text, "bindPrefix": root.bindPrefix })
			}
		}
	}

	ListItemComponent {
		preferredVisible: !isSssDcEnergyMeter

		ListNavigation {
			text: CommonWords.history
			onClicked: {
				Global.pageManager.pushPage("/pages/settings/devicelist/dc-in/PageDcMeterHistory.qml",
						{ "title": text, "bindPrefix": root.bindPrefix })
			}
		}
	}
}
