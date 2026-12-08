/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a temperature device.
*/
DevicePage {
	id: root

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Status" }
			preferredVisible: dataItem.valid

			ListText {
				text: CommonWords.status
				dataItem: listItemComponent.dataItem
				secondaryText: {
					switch (dataItem.value) {
					case 0:
						return CommonWords.ok
					case 1:
						return CommonWords.open_circuit
					case 2:
						//% "Short circuited"
						return qsTrId("temperature_short_circuited")
					case 3:
						//% "Reverse polarity"
						return qsTrId("temperature_reverse_polarity")
					case 5:
						//% "Sensor battery low"
						return qsTrId("temperature_sensor_battery_low")
					case 4: // status = Unknown
					default:
						return CommonWords.unknown_status
					}
				}
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/IAQS" }
			preferredVisible: dataItem.valid

			ListText {
				readonly property string qualityLabel: Services.environment.airQualityToText(dataItem.value)

				//% "Air quality"
				text: qsTrId("temperature_air_quality")
				dataItem: listItemComponent.dataItem
				secondaryText: dataItem.valid
						//% "%1/100 (%2)"
						? qsTrId("temperature_air_quality_score").arg(dataItem.value).arg(qualityLabel)
						: ""
			}
		}

		ListItemComponent {
			ListQuantity {
				text: CommonWords.temperature
				dataItem: TemperatureDataItem { uid: root.serviceUid + "/Temperature" }
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Humidity" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Humidity"
				text: qsTrId("temperature_humidity")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Pressure" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Pressure"
				text: qsTrId("temperature_pressure")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Hectopascal
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/PM25" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "PM2.5"
				text: qsTrId("temperature_pm25")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_MicrogramPerCubicMeter
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/CO2" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "CO₂"
				text: qsTrId("temperature_co2")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_PartsPerMillion
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/VOC" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "VOC index"
				text: qsTrId("temperature_voc")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_None
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/NOX" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "NOx index"
				text: qsTrId("temperature_nox")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_None
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Luminosity" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Luminosity"
				text: qsTrId("temperature_luminosity")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Lux
			}
		}

		ListItemComponent {
			preferredVisible: batteryVoltage.valid

			ListQuantityGroup {
				//% "Sensor battery"
				text: qsTrId("temperature_sensor_battery")
				model: QuantityObjectModel {
					filterType: QuantityObjectModel.HasValue

					QuantityObject { object: batteryVoltage; unit: VenusOS.Units_Volt_DC }
					QuantityObject {
						object: lowBattery.valid ? lowBattery : null
						key: "textValue"
						unit: VenusOS.Units_None
						valueColor: lowBattery.textColor
					}
				}

				VeQuickItem {
					id: lowBattery

					readonly property string textValue: {
						if (valid) {
							//% "Low"
							return value === 1 ? qsTrId("temperature_sensor_battery_status_low") : CommonWords.ok
						} else {
							return ""
						}
					}
					readonly property color textColor: value === 1 ? Theme.color_critical : Theme.color_success

					uid: root.serviceUid + "/Alarms/LowBattery"
				}
			}
		}

		ListItemComponent {
			ListNavigation {
				text: CommonWords.setup
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/temperature/PageTemperatureSensorSetup.qml",
							{ "title": text, "bindPrefix": root.serviceUid })
				}
			}
		}
	}

	VeQuickItem {
		id: batteryVoltage
		uid: root.serviceUid + "/BatteryVoltage"
	}

	VeQuickItem {
		id: temperatureType
		uid: root.serviceUid + "/TemperatureType"
	}
}
