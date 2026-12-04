/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ModalDialog {
	id: root

	property alias showMinuteSecondOnly: timeSelector.showMinuteSecondOnly

	property alias hour: timeSelector.hour
	property alias minute: timeSelector.minute
	property alias second: timeSelector.second

	property alias maximumHour: timeSelector.maximumHour
	property alias maximumMinute: timeSelector.maximumMinute
	property alias maximumSecond: timeSelector.maximumSecond

	//% "Set time"
	title: qsTrId("timeselectordialog_set_time")

	contentItem: ModalDialog.FocusableContentItem {
		dialog: root

		implicitHeight: timeSelector.implicitHeight

		TimeSelector {
			id: timeSelector

			anchors {
				centerIn: parent
				verticalCenterOffset: -Theme.geometry_modalDialog_content_spacing
			}
			width: parent.width - (2 * Theme.geometry_modalDialog_content_horizontalMargin)
			focus: true
			KeyNavigation.up: timeSelector
			KeyNavigation.down: root.footer
		}
	}
}
