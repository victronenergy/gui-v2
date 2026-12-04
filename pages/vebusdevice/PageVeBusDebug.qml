/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	VeQuickItem {
		id: sustainDataItem
		uid: root.bindPrefix + "/Hub4/Sustain"
	}

	VeQuickItem {
		id: lowSocDataItem
		uid: root.bindPrefix + "/Hub4/LowSoc"
	}

	VeQuickItem {
		id: maxChargePower
		uid: BackendConnection.serviceUidForType("hub4") + "/MaxChargePower"
	}

	VeQuickItem {
		id: maxDischargePower
		uid: BackendConnection.serviceUidForType("hub4") + "/MaxDischargePower"
	}

	VeQuickItem {
		id: remoteSetpointL1
		uid: root.bindPrefix + "/Hub4/L1/AcPowerSetpoint"
	}

	VeQuickItem {
		id: remoteSetpointL2
		uid: root.bindPrefix + "/Hub4/L2/AcPowerSetpoint"
	}

	VeQuickItem {
		id: remoteSetpointL3
		uid: root.bindPrefix + "/Hub4/L3/AcPowerSetpoint"
	}

	Timer {
		property bool toggle

		interval: 1000
		repeat: true
		running: doSend.checked

		onTriggered: {
			toggle = !toggle
			let noise = (toggle ? 0 : 1)

			// FIXME: only do this if the paths are valid (but that is unknown yet)
			remoteSetpointL1.setValue(sliderL1.value + noise)
			remoteSetpointL2.setValue(sliderL2.value + noise)
			remoteSetpointL3.setValue(sliderL3.value + noise)
		}
	}

	component SetpointSliderComponent: ListItemComponent {
		id: setpointSlider

		property real value

		ListSlider {
			from: -5000
			to: 5000
			stepSize: 50
			value: setpointSlider.value
			onValueChanged: setpointSlider.value = value
		}
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListNavigation {
					text: CommonWords.ac_sensors
					onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageAcSensors.qml", {
															   "title": text,
															   "bindPrefix": root.bindPrefix + "/AcSensor"
														   }
														   )
				}
			}

			ListItemComponent {
				ListNavigation {
					text: "kWh Counters"
					onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusKwhCounters.qml", {
															   "title": text,
															   "bindPrefix": root.bindPrefix + "/Energy",
															   "service": root.bindPrefix
														   }
														   )
				}
			}

			ListItemComponent {
				ListText {
					text: "Multi SOC"
					dataItem.uid: root.bindPrefix + "/Soc"
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					id: flagsGroup

					readonly property string sustain: "Sustain: " + Units.getDisplayText(VenusOS.Units_None, sustainDataItem.value).number
					readonly property string lowSoc: "Low SOC: " + Units.getDisplayText(VenusOS.Units_None, lowSocDataItem.value).number

					text: "Flags"
					model: QuantityObjectModel {
						QuantityObject { object: flagsGroup; key: "sustain" }
						QuantityObject { object: flagsGroup; key: "lowSoc" }
					}
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					text: "AC power setpoint"
					model: QuantityObjectModel {
						QuantityObject { object: remoteSetpointL1; unit: VenusOS.Units_Watt }
						QuantityObject { object: remoteSetpointL2; unit: VenusOS.Units_Watt }
						QuantityObject { object: remoteSetpointL3; unit: VenusOS.Units_Watt }
					}
				}
			}

			ListItemComponent {
				ListQuantityGroup {
					id: limitsGroup

					readonly property string charge: "Charge: " + Units.getDisplayText(VenusOS.Units_None, maxChargePower.value).number
					readonly property string discharge: "Discharge: " + Units.getDisplayText(VenusOS.Units_None, maxDischargePower.value).number

					text: "Limits"
					model: QuantityObjectModel {
						QuantityObject { object: limitsGroup; key: "charge" }
						QuantityObject { object: limitsGroup; key: "discharge" }
					}
				}
			}

			ListItemComponent {
				id: doSend

				property bool checked

				ListSwitch {
					text: "Send setpoints"
					checked: doSend.checked
					onClicked: doSend.checked = !doSend.checked
				}
			}

			SetpointSliderComponent {
				id: sliderL1
			}

			SetpointSliderComponent {
				id: sliderL2
			}

			SetpointSliderComponent {
				id: sliderL3
			}

			ListItemComponent {
				ListSwitch {
					text: "Disable Charge"
					dataItem.uid: root.bindPrefix + "/Hub4/DisableCharge"
				}
			}

			ListItemComponent {
				ListSwitch {
					text: "Disable Feed In"
					dataItem.uid: root.bindPrefix + "/Hub4/DisableFeedIn"
				}
			}
		}
	}
}
