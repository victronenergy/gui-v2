/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

DevicePage {
	id: root

	function _systemDistanceUnit() {
		switch (Services.settings.speedUnit) {
		case VenusOS.Units_Speed_KilometresPerHour:
			return VenusOS.Units_Kilometre
		case VenusOS.Units_Speed_MetresPerSecond:
			return VenusOS.Units_Metre
		case VenusOS.Units_Speed_Knots:
			return VenusOS.Units_Nautical_Mile
		case VenusOS.Units_Speed_MilesPerHour:
			return VenusOS.Units_Mile
		default:
			return VenusOS.Units_Metre
		}
	}

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			ListQuantity {
				text: CommonWords.state_of_charge
				dataItem.uid: root.serviceUid + "/Soc"
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			ListQuantity {
				//% "Target state of charge"
				text: qsTrId("ev_target_soc")
				dataItem.uid: root.serviceUid + "/TargetSoc"
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			ListQuantity {
				//% "Range"
				text: qsTrId("ev_range")
				dataItem.uid: root.serviceUid + "/RangeToGo"
				dataItem.sourceUnit: Units.unitToVeUnit(VenusOS.Units_Kilometre)
				dataItem.displayUnit: Units.unitToVeUnit(root._systemDistanceUnit())
				unit: root._systemDistanceUnit()
				formatHints: Units.NoScaling
			}
		}

		ListItemComponent {
			ListQuantity {
				//% "Battery capacity"
				text: qsTrId("ev_battery_capacity")
				dataItem.uid: root.serviceUid + "/BatteryCapacity"
				unit: VenusOS.Units_Energy_KiloWattHour
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Ac/Power" }
			preferredVisible: dataItem.valid && chargingState.valid &&
							 (chargingState.value === 3 || chargingState.value === 256 || chargingState.value === 259)

			ListQuantity {
				//% "Power"
				text: qsTrId("ev_power")
				dataItem: listItemComponent.dataItem
				unit: VenusOS.Units_Watt
			}
		}

		ListItemComponent {
			ListText {
				//% "Charging state"
				text: qsTrId("ev_charging_state")
				secondaryText: {
					if (!dataItem.valid) return "--"
					switch (dataItem.value) {
					case 0:
						//% "Not charging"
						return qsTrId("ev_charging_state_not_charging")
					case 1:
						//% "Low power mode"
						return qsTrId("ev_charging_state_low_power")
					case 3:
						//% "Charging"
						return qsTrId("ev_charging_state_charging")
					case 244:
						//% "Sustain"
						return qsTrId("ev_charging_state_sustain")
					case 245:
						//% "Wake up"
						return qsTrId("ev_charging_state_wake_up")
					case 256:
						//% "Discharging"
						return qsTrId("ev_charging_state_discharging")
					case 259:
						//% "Scheduled charging"
						return qsTrId("ev_charging_state_scheduled_charging")
					default:
						//% "Unknown"
						return qsTrId("ev_charging_state_unknown")
					}
				}
				dataItem.uid: root.serviceUid + "/ChargingState"
			}
		}

		ListItemComponent {
			ListText {
				//% "At site"
				text: qsTrId("ev_at_site")
				secondaryText: dataItem.valid ? (dataItem.value === 1 ? CommonWords.yes : CommonWords.no) : "--"
				dataItem.uid: root.serviceUid + "/AtSite"
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/LastUpdated/EvContact" }
			preferredVisible: dataItem.valid

			ListText {
				//% "Last contact"
				text: qsTrId("ev_last_contact")
				secondaryText: dataItem.valid ? Utils.formatTimestamp(new Date(dataItem.value * 1000), ClockTime.dateTime) : ""
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListText {
				//% "VIN"
				text: qsTrId("ev_vin")
				secondaryText: dataItem.valid ? dataItem.value : "--"
				dataItem.uid: root.serviceUid + "/VIN"
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem {
				uid: root.serviceUid + "/Odometer"
				sourceUnit: Units.unitToVeUnit(VenusOS.Units_Kilometre)
				displayUnit: Units.unitToVeUnit(root._systemDistanceUnit())
			}
			preferredVisible: dataItem.valid

			ListQuantity {
				//% "Odometer"
				text: qsTrId("ev_odometer")
				dataItem: listItemComponent.dataItem
				unit: root._systemDistanceUnit()
				formatHints: Units.NoScaling
			}
		}

		ListItemComponent {
			preferredVisible: latitude.valid && longitude.valid

			ListText {
				//: Geographic location of the vehicle, shown as GPS coordinates
				//% "Location"
				text: qsTrId("ev_position")
				secondaryText: latitude.valid && longitude.valid
						? "%1, %2"
							.arg(Services.settings.formatLatitude(latitude.value))
							.arg(Services.settings.formatLongitude(longitude.value))
						: "--"
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/BatteryTemperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				text: CommonWords.battery_temperature
				dataItem: listItemComponent.dataItem
				unit: Services.settings.temperatureUnit
			}
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Ac/NrOfPhases" }
			preferredVisible: dataItem.valid

			ListText {
				//% "Number of phases"
				text: qsTrId("ev_nr_phases")
				secondaryText: dataItem.valid ? dataItem.value.toString() : "--"
				dataItem: listItemComponent.dataItem
			}
		}
	}

	VeQuickItem {
		id: chargingState
		uid: root.serviceUid + "/ChargingState"
	}

	VeQuickItem {
		id: latitude
		uid: root.serviceUid + "/Position/Latitude"
	}

	VeQuickItem {
		id: longitude
		uid: root.serviceUid + "/Position/Longitude"
	}
}
