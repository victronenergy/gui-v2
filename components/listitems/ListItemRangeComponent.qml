/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponent {
	id: root

	required property string firstDataUid
	required property string secondDataUid
	property int sourceUnit: VenusOS.Units_None
	property int displayUnit: VenusOS.Units_None

	readonly property VeQuickItem firstDataItem: VeQuickItem {
		uid: root.firstDataUid
		sourceUnit: Units.unitToVeUnit(root.sourceUnit)
		displayUnit: Units.unitToVeUnit(root.displayUnit)
	}
	readonly property VeQuickItem secondDataItem: VeQuickItem {
		uid: root.secondDataUid
		sourceUnit: Units.unitToVeUnit(root.sourceUnit)
		displayUnit: Units.unitToVeUnit(root.displayUnit)
	}
	readonly property bool dataValid: firstDataItem.valid && secondDataItem.valid

	preferredVisible: dataValid
}
