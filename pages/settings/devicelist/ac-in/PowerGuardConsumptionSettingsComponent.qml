/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponent {
	id: root

	required property string bindPrefix

	readonly property VeQuickItem consumptionLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Consumption/Active"
	}
	readonly property VeQuickItem consumptionPowerLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Consumption/Ac/Power"
	}
	readonly property VeQuickItem consumptionL1CurrentLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Consumption/Ac/L1/Current"
	}
	readonly property VeQuickItem consumptionL2CurrentLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Consumption/Ac/L2/Current"
	}
	readonly property VeQuickItem consumptionL3CurrentLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Consumption/Ac/L3/Current"
	}

	preferredVisible: consumptionLimit.valid ||
			consumptionPowerLimit.valid ||
			consumptionL1CurrentLimit.valid ||
			consumptionL2CurrentLimit.valid ||
			consumptionL3CurrentLimit.valid

	SettingsColumn {
		width: parent ? parent.width : 0

		ListSwitch {
			//% "Consumption limit"
			text: qsTrId("powerguard_consumption_active")
			dataItem: root.consumptionLimit
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Consumption power limit"
			text: qsTrId("powerguard_consumption_power_limit")
			dataItem: root.consumptionPowerLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Watt)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Consumption L1 current limit"
			text: qsTrId("powerguard_consumption_l1_current_limit")
			dataItem: root.consumptionL1CurrentLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Consumption L2 current limit"
			text: qsTrId("powerguard_consumption_l2_current_limit")
			dataItem: root.consumptionL2CurrentLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Consumption L3 current limit"
			text: qsTrId("powerguard_consumption_l3_current_limit")
			dataItem: root.consumptionL3CurrentLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}
	}
}
