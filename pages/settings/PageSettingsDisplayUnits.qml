/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	GradientListView {
		id: settingsListView

		model: ListItemComponentModel {
			ListItemComponent {
				ListRadioButtonGroup {
					text: CommonWords.temperature
					writeAccessLevel: VenusOS.User_AccessType_User
					optionModel: [
						//% "Celsius"
						{ display: qsTrId("settings_units_celsius"), value: VenusOS.Units_Temperature_Celsius },
						//% "Fahrenheit"
						{ display: qsTrId("settings_units_fahrenheit"), value: VenusOS.Units_Temperature_Fahrenheit },
					]
					currentIndex: Services.settings.temperatureUnit === VenusOS.Units_Temperature_Fahrenheit ? 1 : 0

					onOptionClicked: function(index) {
						Services.settings.setTemperatureUnit(optionModel[index].value)
					}
				}
			}

			ListItemComponent {
				ListVolumeUnitRadioButtonGroup {
					//: Title for a list of units of volume (e.g. cubic metres, litres, gallons)
					//% "Volume"
					text: qsTrId("components_volumeunit_volume")
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					//% "Electrical power display"
					text: qsTrId("settings_units_energy")
					writeAccessLevel: VenusOS.User_AccessType_User
					optionModel: [
						//% "Power (watts)"
						{ display: qsTrId("settings_units_watts"), value: VenusOS.ElectricalPowerDisplay_PreferWatts },
						{
							//% "Current (amps)"
							display: qsTrId("settings_units_amps"),
							value: VenusOS.ElectricalPowerDisplay_PreferAmps,
							//% "Note: If current cannot be displayed (for example, when showing a total for combined AC and DC sources) then power will be shown instead."
							caption: qsTrId("settings_units_amps_exceptions"),
						},
						//% "Mixed (AC in watts, DC in amps)"
						{ display: qsTrId("settings_units_mixed"), value: VenusOS.ElectricalPowerDisplay_Mixed },
					]
					currentIndex: Services.settings.electricalPowerDisplay

					onOptionClicked: function(index) {
						Services.settings.setElectricalPowerDisplay(optionModel[index].value)
					}
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//: GPS units
					//% "GPS"
					text: qsTrId("settings_units_gps")
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					//: Format of reported GPS data
					//% "Format"
					text: qsTrId("settings_gps_format")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Gps/Format"
					writeAccessLevel: VenusOS.User_AccessType_User
					optionModel: [
						//: Example of GPS data in the 'Degrees, Minutes, Seconds' format
						//% "52° 20' 41.6\" N, 5° 13' 12.3\" E"
						{ display: qsTrId("settings_gps_format_dms_example"), value: VenusOS.GpsData_Format_DegreesMinutesSeconds },
						//: Example of GPS data in the 'Decimal Degrees' format
						//% "52.34489, 5.22008"
						{ display: qsTrId("settings_gps_format_dd_example"), value: VenusOS.GpsData_Format_DecimalDegrees },
						//: Example of GPS data in the 'Degrees Minutes' format
						//% "52° 20.693 N, 5° 13.205 E"
						{ display: qsTrId("settings_gps_format_dm_example"), value: VenusOS.GpsData_Format_DegreesMinutes },
					]
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					//: Speed unit for reported GPS data
					//% "Speed unit"
					text: qsTrId("settings_gps_speed_unit")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Gps/SpeedUnit"
					writeAccessLevel: VenusOS.User_AccessType_User
					optionModel: [
						//% "Kilometres per hour"
						{ display: qsTrId("settings_gps_format_kmh"), value: "km/h" },
						//% "Metres per second"
						{ display: qsTrId("settings_gps_format_ms"), value: "m/s" },
						//% "Miles per hour"
						{ display: qsTrId("settings_gps_format_mph"), value: "mph" },
						//% "Knots"
						{ display: qsTrId("settings_gps_format_kt"), value: "kt" },
					]
				}
			}
		}
	}
}
