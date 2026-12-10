/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Controls.impl as CP

Rectangle {
	id: root

	required property CamperTheme theme

	// Screen px per design px, from the scene.
	required property real designScale
	property bool active: true
	property bool alarm: false

	implicitWidth: Math.round(theme.hubWidth * designScale)
	implicitHeight: Math.round(theme.hubHeight * designScale)
	radius: theme.hubRadius * designScale
	color: alarm ? theme.colors.deviceAlarm
		: active ? theme.colors.deviceActive
		: theme.colors.deviceInactive

	CP.ColorImage {
		anchors.centerIn: parent
		width: Math.round(root.theme.hubLogoSize * root.designScale)
		height: width
		sourceSize: Qt.size(width, height)
		source: "qrc:/images/camper/camper_device.svg"
		fillMode: Image.PreserveAspectFit
		smooth: true
		color: root.alarm ? root.theme.colors.deviceAlarmLogo
			: root.active ? root.theme.colors.deviceLogo
			: root.theme.colors.deviceInactiveLogo
	}
}
