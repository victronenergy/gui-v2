/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a solarcharger device.
*/
DevicePage {
	id: root

	readonly property int trackerCount: nrOfTrackers.valid ? nrOfTrackers.value : 1

	function _isModelSupported() {
		if (!device.productId || !firmwareVersion.valid) {
			return true
		}

		// MPPT 70/15 (product id 0x300) has limited VE.Text support
		if (device.productId === 0x300) {
			return false
		}

		// Reserved space for VE.Direct Solar chargers 0xA040..0xA07F: 64 items
		if (device.productId >= 0xA040 && device.productId <= 0xA07F) {
			// Fw versions < v1.09 are not supported
			return firmwareVersion.value >= 0x109
		}

		// Supported: e.g. VE.Can
		return true
	}

	settingsModel: _isModelSupported() ? supportedProductModel : unsupportedProductModel

	VeQuickItem {
		id: firmwareVersion
		uid: root.serviceUid + "/FirmwareVersion"
	}

	VeQuickItem {
		id: nrOfTrackers
		uid: root.serviceUid + "/NrOfTrackers"
	}

	VeQuickItem {
		id: highTemperatureAlarm
		uid: root.serviceUid + "/Alarms/HighTemperature"
	}

	VeQuickItem {
		id: shortCircuitAlarm
		uid: root.serviceUid + "/Alarms/ShortCircuit"
	}

	VeQuickItem {
		id: pvVoltage
		uid: root.serviceUid + "/Pv/V"
	}

	VeQuickItem {
		id: pvTotalPower
		uid: root.serviceUid + "/Yield/Power"
	}

	ListItemComponentModel {
		id: unsupportedProductModel

		ListItemComponent {
			PrimaryListLabel {
				text: {
					//% "Unfortunately the connected MPPT Solar Charger is not compatible."
					const unsupported = qsTrId("solarcharger_not_supported")
					let reason = ""
					if (root.device.productId === 0x300) { // MPPT 70/15
						//% "The 70/15 needs to be from year/week 1308 or later. MPPT 70/15's currently shipped from our warehouse are compatible."
						reason = qsTrId("solarcharger_not_supported_reason_70_15")
					} else if (firmwareVersion.value < 0x109) {
						//% "The firmware version in the MPPT Solar Charger must be v1.09 or later. Contact Victron Service for update instructions and files."
						reason = qsTrId("solarcharger_not_supported_reason_version")
					}
					return unsupported + (reason ? "\n" + reason : "")
				}
			}
		}
	}

	ListItemComponentModel {
		id: supportedProductModel

		ListItemComponent {
			ListText {
				text: CommonWords.state
				secondaryText: VenusOS.system_stateToText(dataItem.value)
				dataItem.uid: root.serviceUid + "/State"
			}
		}

		ListItemComponent {
			preferredVisible: root.trackerCount < 2

			ListQuantityGroup {
				id: pvQuantities

				readonly property real pvCurrent: {
					if (!pvVoltage.value || !pvTotalPower.valid) {
						return NaN
					}
					return pvTotalPower.value / pvVoltage.value
				}

				//: PV power for solar charger
				//% "PV"
				text: qsTrId("solarcharger_pv")

				// PV voltage and current are not visible in parallel mode
				model: QuantityObjectModel {
					filterType: QuantityObjectModel.HasValue

					QuantityObject { object: pvVoltage; unit: VenusOS.Units_Volt_DC }
					QuantityObject { object: pvQuantities; key: "pvCurrent"; unit: VenusOS.Units_Amp }
					QuantityObject { object: pvTotalPower; unit: VenusOS.Units_Watt; defaultValue: "--" }
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.trackerCount >= 2

			ListQuantity {
				//% "Total PV power"
				text: qsTrId("solarcharger_total_power")
				dataItem: pvTotalPower
				unit: VenusOS.Units_Watt
			}
		}

		ListItemComponent {
			preferredVisible: root.trackerCount > 1

			ListItem {
				topPadding: 0
				bottomPadding: bottomInset
				leftPadding: leftInset
				rightPadding: rightInset

				contentItem: QuantityTable {
					model: root.trackerCount > 1 ? root.trackerCount : 0
					header: count > 0 ? tableHeaderComponent : null
					delegate: QuantityTable.TableRow {
						id: tableRow

						preferredVisible: tracker.enabled
						headerText: tracker.name
						model: QuantityObjectModel {
							QuantityObject { object: tracker; key: "voltage"; unit: VenusOS.Units_Volt_DC }
							QuantityObject { object: tracker; key: "current"; unit: VenusOS.Units_Amp }
							QuantityObject { object: tracker; key: "power"; unit: VenusOS.Units_Watt }
						}

						SolarTracker {
							id: tracker
							serviceUid: root.serviceUid
							trackerIndex: tableRow.index
							trackerCount: root.trackerCount
						}
					}

					Component {
						id: tableHeaderComponent

						QuantityTable.TableHeader {
							headerText: CommonWords.tracker
							model: [
								{ text: CommonWords.voltage, unit: VenusOS.Units_Volt_DC },
								{ text: CommonWords.current_amps, unit: VenusOS.Units_Amp },
								{ text: CommonWords.power_watts, unit: VenusOS.Units_Watt }
							]
						}
					}
				}
			}
		}

		ListItemComponent {
			ListQuantityGroup {
				text: CommonWords.battery
				model: QuantityObjectModel {
					filterType: QuantityObjectModel.HasValue

					QuantityObject { object: batteryVoltage; unit: VenusOS.Units_Volt_DC; defaultValue: "--" }
					QuantityObject { object: batteryCurrent; unit: VenusOS.Units_Amp; defaultValue: "--" }

					// Only available on CANbus chargers
					QuantityObject { object: batteryTemperature; unit: VenusOS.Units_Watt }
				}

				VeQuickItem {
					id: batteryVoltage
					uid: root.serviceUid + "/Dc/0/Voltage"
				}

				VeQuickItem {
					id: batteryCurrent
					uid: root.serviceUid + "/Dc/0/Current"
				}

				VeQuickItem {
					id: batteryTemperature
					uid: root.serviceUid + "/Dc/0/Temperature"
					sourceUnit: Units.unitToVeUnit(VenusOS.Units_Temperature_Celsius)
					displayUnit: Units.unitToVeUnit(Services.settings.temperatureUnit)
				}
			}
		}

		// This is actually the user resettable yield
		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Yield/User" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//: Solar charger total yield
				//% "Total yield"
				text: qsTrId("solarcharger_total_yield")
				unit: VenusOS.Units_Energy_KiloWattHour
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Yield/System" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//: Solar charger system yield
				//% "System yield"
				text: qsTrId("solarcharger_system_yield")
				unit: VenusOS.Units_Energy_KiloWattHour
				dataItem: listItemComponent.dataItem
			}
		}

		// Only available on 15A chargers.
		// If load is on and current present, show current.
		// Otherwise show the state of the load output.
		ListItemComponent {
			id: loadQuantityComponent

			//% "Load"
			readonly property string text: qsTrId("solarcharger_load")

			dataItem: VeQuickItem { uid: root.serviceUid + "/Load/I" }
			preferredVisible: dataItem.valid && loadStateComponent.dataItem.value === 1

			ListQuantity {
				text: loadQuantityComponent.text
				unit: VenusOS.Units_Amp
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			id: loadStateComponent

			dataItem: VeQuickItem { uid: root.serviceUid + "/Load/State" }
			preferredVisible: dataItem.valid && !loadQuantityComponent.effectiveVisible

			ListText {
				text: loadQuantityComponent.text
				secondaryText: CommonWords.yesOrNo(dataItem.value)
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.error
				dataItem.uid: root.serviceUid + "/ErrorCode"
				secondaryText: ChargerError.description(dataItem.value)
			}
		}

		// This is the master´s relay state
		ListItemComponent {
			ListRelayState {
				dataItem.uid: root.serviceUid + "/Relay/0/State"
			}
		}

		ListItemComponent {
			preferredVisible: highTemperatureAlarm.valid
							  || shortCircuitAlarm.valid

			ListNavigation {
				text: CommonWords.alarm_status
				onClicked: {
					Global.pageManager.pushPage(alarmStatusComponent, { "title": text })
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.trackerCount > 0

			ListNavigation {
				text: CommonWords.daily_history
				onClicked: {
					Global.pageManager.pushPage("/pages/solar/SolarHistoryPage.qml",
							{ "serviceUid": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			preferredVisible: root.trackerCount > 0

			ListNavigation {
				text: CommonWords.overall_history
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/inverter/PageSolarStats.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Link/NetworkStatus" }
			preferredVisible: dataItem.valid

			ListNavigation {
				//% "Networked operation"
				text: qsTrId("charger_networked_operation")
				onClicked: {
					Global.pageManager.pushPage("/pages/solar/PageSolarParallelOperation.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}
	}

	Component {
		id: alarmStatusComponent

		Page {
			GradientListView {
				model: [
					//% "High temperature alarm"
					{ display: qsTrId("charger_alarms_high_temperature_alarm"), path: highTemperatureAlarm.uid },
					//% "Short circuit alarm"
					{ display: qsTrId("charger_alarms_short_circuit_alarm"), path: shortCircuitAlarm.uid },
				]
				delegate: ListAlarm {
					text: modelData.display
					dataItem.uid: modelData.path
					preferredVisible: dataItem.valid
				}
			}
		}
	}
}
