/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix
	readonly property int numberOfPhases: phases.valid ? phases.value : 1

	VeQuickItem {
		id: phases
		uid: root.bindPrefix + "/Ac/NumberOfPhases"
	}

	VeBusAlarmQuantityObjectModel {
		id: phaseRotationAlarmModel

		bindPrefix: root.bindPrefix
		alarmSuffix: "/PhaseRotation"
		multiPhase: false
		errorItem: true
	}

	VeBusAlarmQuantityObjectModel {
		id: temperatureAlarmModel

		bindPrefix: root.bindPrefix
		numOfPhases: root.numberOfPhases
		alarmSuffix: "/HighTemperature"
		multiPhase: false
	}

	VeBusAlarmQuantityObjectModel {
		id: overloadAlarmModel

		bindPrefix: root.bindPrefix
		alarmSuffix: "/Overload"
		multiPhase: false
	}

	ListItemComponentModel {
		id: validAlarmsModel

		ListItemComponent {
			preferredVisible: phaseRotationAlarmModel.count > 0

			ListQuantityGroup {
				//% "Phase rotation"
				text: qsTrId("rssystemalarms_phase_rotation")
				model: phaseRotationAlarmModel
			}
		}

		ListItemComponent {
			preferredVisible: temperatureAlarmModel.count > 0

			ListQuantityGroup {
				text: CommonWords.temperature
				model: temperatureAlarmModel
			}
		}

		ListItemComponent {
			preferredVisible: overloadAlarmModel.count > 0

			ListQuantityGroup {
				//% "Overload"
				text: qsTrId("rssystemalarms_overload")
				model: overloadAlarmModel
			}
		}
	}

	ListItemComponentModel {
		id: noAlarmsModel

		ListItemComponent {
			PrimaryListLabel {
				//% "No system alarms"
				text: qsTrId("rs_no_system_alarms")
			}
		}
	}

	GradientListView {
		model: phaseRotationAlarmModel.count > 0
			   || temperatureAlarmModel.count > 0
			   || overloadAlarmModel.count > 0
					? validAlarmsModel : noAlarmsModel
	}
}
