/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix
	property var veBusDevice
	property int numberOfPhases: phases.valid ? phases.value : 1
	property bool isMulti

	VeQuickItem {
		id: phases

		uid: root.bindPrefix + "/Ac/NumberOfPhases"
	}

	title: CommonWords.alarm_status

	GradientListView {
		header: SettingsColumn {
			width: parent?.width ?? 0

			ListText {
				text: CommonWords.vebus_error
				dataItem.uid: root.bindPrefix + "/VebusError"
			}
		}

		footer: SettingsColumn {
			width: parent?.width ?? 0

			ListNavigation {
				//% "VE.Bus Error 8 / 11 report"
				text: qsTrId("vebus_device_error_8_11_report")
				onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusError11View.qml", {
								bindPrefix: root.bindPrefix,
								title: text
				})
			}
		}

		model: VeBusDeviceAlarmStatusModel { id: alarmStatusModel }

		delegate: ListQuantityGroup {
			id: alarmDelegate

			required property int index
			required property string pathSuffix
			required property bool errorItem
			required property bool multiPhase
			required property bool showOnlyIfMulti

			text: alarmStatusModel.displayTexts[index]
			preferredVisible: !showOnlyIfMulti || root.isMulti
			model: VeBusAlarmQuantityObjectModel {
				bindPrefix: root.bindPrefix
				numOfPhases: root.numberOfPhases
				multiPhase: alarmDelegate.multiPhase
				alarmSuffix: pathSuffix
				errorItem: alarmDelegate.errorItem
			}
		}
	}
}
