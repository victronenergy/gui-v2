/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a meteo device.
*/
DevicePage {
	id: root

	readonly property string settingsPrefix: Services.settings.serviceUid + "/Settings/Service/meteo/" + device.deviceInstance

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			// Check bits 26-27 of ErrorCode for Configuration Incomplete status
			// 0=Unsupported, 1=OK, 2=Warning, 3=Alarm
			readonly property int configStatus: dataItem.valid ? ((dataItem.value >> 26) & 0x3) : 1

			dataItem: VeQuickItem { uid: root.serviceUid + "/ErrorCode" }
			preferredVisible: dataItem.valid && (configStatus === 2 || configStatus === 3)

			ListLink {
				//% "Configuration required"
				text: qsTrId("page_meteo_configuration_required")
				url: "https://ve3.nl/solarsense"
				//: %1 = url text
				//% "Setup is needed for power estimation. For instructions, open the QR code to scan it with your portable device.<br />Or insert the link: %1"
				caption: qsTrId("page_meteo_config_caption").arg(formattedUrl)
			}
		}

		ListItemComponent {
			ListQuantity {
				//% "Irradiance"
				text: qsTrId("page_meteo_irradiance")
				dataItem.uid: root.serviceUid + "/Irradiance"
				value: Units.getDisplayText(VenusOS.Units_WattsPerSquareMetre, dataItem.value, 1).number
				unit: VenusOS.Units_WattsPerSquareMetre
				decimals: 1
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/CellTemperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Cell temperature"
				text: qsTrId("page_meteo_cell_temperature")
				decimals: 1
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/ExternalTemperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				text: sensor2.dataItem.valid
					//% "External temperature (1)"
					? qsTrId("page_meteo_external_temperature_1")
					//% "External temperature"
					: qsTrId("page_meteo_external_temperature")
				decimals: 1
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			id: sensor2

			dataItem: TemperatureDataItem { uid: root.serviceUid + "/ExternalTemperature2" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "External temperature (2)"
				text: qsTrId("page_meteo_external_temperature_2")
				decimals: 1
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/WindSpeed" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Wind speed"
				text: qsTrId("page_meteo_wind_speed")
				unit: VenusOS.Units_Speed_MetresPerSecond
				decimals: 1
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/WindDirection" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Wind direction"
				text: qsTrId("page_meteo_wind_direction")
				unit: VenusOS.Units_CardinalDirection
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/InstallationPower" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Estimated power"
				text: qsTrId("page_meteo_estimated_power")
				unit: VenusOS.Units_Watt
				decimals: 1
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/TodaysYield" }
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Today's yield"
				text: qsTrId("page_meteo_daily_yield")
				unit: VenusOS.Units_Energy_KiloWattHour
				decimals: 1
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			preferredVisible: root.device.productId === ProductInfo.ProductId_MeteoSensor_Imt

			ListNavigation {
				text: CommonWords.settings
				onClicked: Global.pageManager.pushPage("/pages/settings/devicelist/PageMeteoSettings.qml", {
					title: CommonWords.settings,
					meteoSettingsPrefix: root.settingsPrefix
				})
			}
		}
	}
}
