/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	HubData {
		id: hubData
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListQuantityGroup {
					text: "PV On ACIn1"
					model: QuantityObjectModel {
						QuantityObject { object: hubData.pvOnAcIn1; key: "power"; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcIn1.powerL1; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcIn1.powerL2; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcIn1.powerL3; unit: VenusOS.Units_Watt }
					}
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					text: "PV On ACIn2"
					model: QuantityObjectModel {
						QuantityObject { object: hubData.pvOnAcIn2; key: "power"; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcIn2.powerL1; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcIn2.powerL2; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcIn2.powerL3; unit: VenusOS.Units_Watt }
					}
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					text: "PV On AC Out"
					model: QuantityObjectModel {
						QuantityObject { object: hubData.pvOnAcOut; key: "power"; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcOut.powerL1; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcOut.powerL2; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.pvOnAcOut.powerL3; unit: VenusOS.Units_Watt }
					}
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					text: "AC loads"
					model: QuantityObjectModel {
						QuantityObject { object: hubData.acLoad; key: "power"; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.acLoad.powerL1; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.acLoad.powerL2; unit: VenusOS.Units_Watt }
						QuantityObject { object: hubData.acLoad.powerL3; unit: VenusOS.Units_Watt }
					}
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					text: "Battery"
					model: QuantityObjectModel {
						QuantityObject { object: Services.system.battery; key: "power"; unit: VenusOS.Units_Watt }
						QuantityObject { object: Services.system.battery; key: "voltage"; unit: VenusOS.Units_Volt_DC }
						QuantityObject { object: Services.system.battery; key: "current"; unit: VenusOS.Units_Amp }
					}
				}
			}

			ListItemComponent {
				ListQuantity {
					text: "PV Charger"
					value: hubData.pvCharger.power.valid ? hubData.pvCharger.power.value : NaN
					unit: VenusOS.Units_Watt
				}
			}
		}
	}
}
