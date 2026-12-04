/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponent {
	id: root

	required property string bindPrefix

	readonly property VeQuickItem productionLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Production/Active"
	}
	readonly property VeQuickItem productionPowerLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Production/Ac/Power"
	}
	readonly property VeQuickItem productionL1CurrentLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Production/Ac/L1/Current"
	}
	readonly property VeQuickItem productionL2CurrentLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Production/Ac/L2/Current"
	}
	readonly property VeQuickItem productionL3CurrentLimit: VeQuickItem {
		uid: root.bindPrefix + "/PowerGuard/Production/Ac/L3/Current"
	}

	preferredVisible: productionLimit.valid ||
			productionPowerLimit.valid ||
			productionL1CurrentLimit.valid ||
			productionL2CurrentLimit.valid ||
			productionL3CurrentLimit.valid

	SettingsColumn {
		width: parent ? parent.width : 0

		ListSwitch {
			//% "Production limit"
			text: qsTrId("powerguard_production_active")
			dataItem: root.productionLimit
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Production power limit"
			text: qsTrId("powerguard_production_power_limit")
			dataItem: root.productionPowerLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Watt)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Production L1 current limit"
			text: qsTrId("powerguard_production_l1_current_limit")
			dataItem: root.productionL1CurrentLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Production L2 current limit"
			text: qsTrId("powerguard_production_l2_current_limit")
			dataItem: root.productionL2CurrentLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}

		ListSpinBox {
			//% "Production L3 current limit"
			text: qsTrId("powerguard_production_l3_current_limit")
			dataItem: root.productionL3CurrentLimit
			suffix: Units.defaultUnitString(VenusOS.Units_Amp)
			writeAccessLevel: VenusOS.User_AccessType_SuperUser
			preferredVisible: dataItem.valid
		}
	}
}
