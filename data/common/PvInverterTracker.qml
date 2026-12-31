/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides the voltage, current and power of one MPPT tracker of a PV inverter.

	The current is not calculated from the power and voltage, so that only measured values are shown.
*/
QtObject {
	id: root

	required property string serviceUid
	required property int trackerId

	readonly property real voltage: _voltage.valid ? _voltage.value : NaN
	readonly property real current: _current.valid ? _current.value : NaN
	readonly property real power: _power.valid ? _power.value : NaN

	readonly property string _trackerPath: root.serviceUid ? root.serviceUid + "/Pv/" + root.trackerId : ""

	readonly property VeQuickItem _voltage: VeQuickItem {
		uid: root._trackerPath ? root._trackerPath + "/V" : ""
	}

	readonly property VeQuickItem _current: VeQuickItem {
		uid: root._trackerPath ? root._trackerPath + "/I" : ""
	}

	readonly property VeQuickItem _power: VeQuickItem {
		uid: root._trackerPath ? root._trackerPath + "/P" : ""
	}
}
