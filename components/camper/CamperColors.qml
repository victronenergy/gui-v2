/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick

/*
	The colours of the RV illustration, from the "Custom Illustrations" design.

	These are the standalone app's colours, as it has no Theme. gui-v2 replaces them with Theme
	colours in pages/CamperPage.qml, so that custom branding applies. It keeps widgetBorder, a
	translucent overlay that suits any background.
*/
QtObject {
	property bool dark: false

	property color background: dark ? "#0A0C0E" : "#E9ECEF"
	property color flow: dark ? "#66B0FF" : "#005FBE"

	property color widgetBackground: dark ? "#121518" : "#F8F9FA"
	property color widgetActiveBackground: dark ? "#002A54" : "#CCE5FF"
	property color widgetAlarmBackground: dark ? "#561400" : "#FBD2C5"
	property color widgetBorder: dark ? "#1AFFFFFF" : "#1A000000"  // white or black at 10%
	property color widgetActiveBorder: dark ? "#3395FF" : "#005FBE"
	property color widgetAlarmBorder: "#E84A1A"
	property color primaryText: dark ? "#DEE2E6" : "#343A40"
	property color secondaryText: dark ? "#ADB5BD" : "#495057"

	property color batteryBackground: dark ? "#121518" : "#F8F9FA"
	property color batteryIdleFill: dark ? "#002A54" : "#CCE5FF"
	property color batteryChargingFill: dark ? "#042E15" : "#C0F0D4"
	property color batteryDischargingFill: dark ? "#522F00" : "#FFE4B8"
	property color batteryAlarmFill: dark ? "#561400" : "#FBD2C5"
	property color batteryIdleBorder: dark ? "#3395FF" : "#005FBE"
	property color batteryChargingBorder: dark ? "#33E47D" : "#148443"
	property color batteryDischargingBorder: "#FF9500"
	property color batteryAlarmBorder: dark ? "#FF5C28" : "#DB3500"
	property color batteryIcon: dark ? "#F1F3F5" : "#121518"
	property color batteryText: dark ? "#DEE2E6" : "#343A40"

	property color deviceInactive: dark ? "#343A40" : "#ADB5BD"
	property color deviceActive: "#005FBE"
	property color deviceAlarm: dark ? "#FF5C28" : "#DB3500"
	property color deviceLogo: "#FFFFFF"
	property color deviceAlarmLogo: deviceLogo
	property color deviceInactiveLogo: deviceLogo
}
