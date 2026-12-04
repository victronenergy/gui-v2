/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListItem {
					id: statusLeds

					contentItem: RowLayout {
						spacing: statusLeds.spacing

						Label {
							//% "Status LEDs"
							text: qsTrId("batterydiagnostics_status_leds")
							font: statusLeds.font
							Layout.fillWidth: true
						}

						Repeater {
							model: [
								{ servicePath: "/Diagnostics/LedStatus/Green", color: "#00FF00" },
								{ servicePath: "/Diagnostics/LedStatus/Amber", color: "#FFBF00" },
								{ servicePath: "/Diagnostics/LedStatus/Blue", color: "#0000FF" },
								{ servicePath: "/Diagnostics/LedStatus/Red", color: "#FF0000" },
							]
							delegate: Led {
								dataItem.uid: root.bindPrefix + modelData.servicePath
								color: modelData.color
							}
						}
					}
				}
			}

			ListItemComponent {
				ListText {
					text: CommonWords.alarm
					dataItem.uid: root.bindPrefix + "/Diagnostics/IoStatus/AlarmOutActive"
					secondaryText: dataItem.value
							 //: Indicates no alarm is set
							 //% "None"
						   ? qsTrId("batterydiagnostics_none")
						   : CommonWords.active_status
				}
			}

			ListItemComponent {
				ListText {
					//% "Main switch"
					text: qsTrId("batterydiagnostics_main_switch")
					dataItem.uid: root.bindPrefix + "/Diagnostics/IoStatus/MainSwitchClosed"
					secondaryText: dataItem.value ? CommonWords.closed_status : CommonWords.open_status
				}
			}

			ListItemComponent {
				ListText {
					//% "Heater"
					text: qsTrId("batterydiagnostics_heater")
					dataItem.uid: root.bindPrefix + "/Diagnostics/IoStatus/HeaterOn"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					//% "Internal fan"
					text: qsTrId("batterydiagnostics_internal_fan")
					dataItem.uid: root.bindPrefix + "/Diagnostics/IoStatus/InternalFanActive"
					secondaryText: CommonWords.onOrOff(dataItem.value)
				}
			}

			ListItemComponent {
				ListText {
					//% "Warning flags"
					text: qsTrId("batterydiagnostics_warning_flags")
					dataItem.uid: root.bindPrefix + "/Diagnostics/WarningFlags"
				}
			}

			ListItemComponent {
				ListText {
					//% "Alarm flags"
					text: qsTrId("batterydiagnostics_alarm_flags")
					dataItem.uid: root.bindPrefix + "/Diagnostics/AlarmFlags"
				}
			}
		}
	}
}
