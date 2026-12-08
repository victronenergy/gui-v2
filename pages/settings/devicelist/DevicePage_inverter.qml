/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for an inverter device.
*/
DevicePage {
	id: root

	readonly property bool isInverterCharger: isInverterChargerItem.value === 1

	VeQuickItem {
		id: isInverterChargerItem
		uid: root.serviceUid + "/IsInverterCharger"
	}

	VeQuickItem {
		id: pvV
		uid: root.serviceUid + "/Pv/V"
	}

	VeQuickItem {
		id: pvYieldPower
		uid: root.serviceUid + "/Yield/Power"
	}

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			ListInverterChargerModeButton {
				serviceUid: root.serviceUid
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.state
				secondaryText: VenusOS.system_stateToText(dataItem.value)
				dataItem.uid: root.serviceUid + "/State"
			}
		}

		ListItemComponent {
			InverterAcOutSettings {
				bindPrefix: root.serviceUid
			}
		}

		ListItemComponent {
			ListQuantityGroup {
				text: CommonWords.dc
				model: QuantityObjectModel {
					QuantityObject { object: dcVoltage; unit: VenusOS.Units_Volt_DC }
					QuantityObject { object: dcCurrent; unit: VenusOS.Units_Amp }
				}

				VeQuickItem {
					id: dcVoltage
					uid: root.serviceUid + "/Dc/0/Voltage"
				}

				VeQuickItem {
					id: dcCurrent
					uid: root.serviceUid + "/Dc/0/Current"
				}
			}
		}

		ListItemComponent {
			preferredVisible: pvV.valid || pvYieldPower.valid

			ListQuantityGroup {
				//% "PV"
				text: qsTrId("inverter_pv")
				model: QuantityObjectModel {
					QuantityObject { object: pvV; unit: VenusOS.Units_Volt_DC }
					QuantityObject { object: pvYieldPower; unit: VenusOS.Units_Watt }
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Yield/User" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Total yield"
				text: qsTrId("inverter_total_yield")
				unit: VenusOS.Units_Energy_KiloWattHour
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Yield/System" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "System yield"
				text: qsTrId("inverter_system_yield")
				unit: VenusOS.Units_Energy_KiloWattHour
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Soc" }
			preferredVisible: root.isInverterCharger

			ListQuantity {
				text: CommonWords.state_of_charge
				unit: VenusOS.Units_Percentage
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Dc/0/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				text: CommonWords.battery_temperature
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/ErrorCode" }
			preferredVisible: root.isInverterCharger

			ListText {
				text: CommonWords.error
				secondaryText: ChargerError.description(dataItem.value)
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListRelayState {
				dataItem.uid: root.serviceUid + "/Relay/0/State"
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/NrOfTrackers" }
			preferredVisible: (dataItem.value || 0) > 0

			ListNavigation {
				text: CommonWords.daily_history
				onClicked: {
					Global.pageManager.pushPage("/pages/solar/SolarHistoryPage.qml",
							{ "serviceUid": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.isInverterCharger

			ListNavigation {
				text: CommonWords.overall_history
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/inverter/PageSolarStats.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.isInverterCharger

			ListNavigation {
				text: CommonWords.alarm_status
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/rs/PageRsAlarms.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.isInverterCharger

			ListNavigation {
				text: CommonWords.alarm_setup
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/rs/PageRsAlarmSettings.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}
	}
}
