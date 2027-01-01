/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Item {
	id: root

	// Animate gps values.
	Instantiator {
		model: FilteredServiceModel { serviceTypes: ["gps"] }
		delegate: Item {
			id: gps

			required property string uid

			MockDataRangeAnimator {
				active: Global.mainView && Global.mainView.mainViewVisible
				stepSize: 8
				maximumValue: MockManager.value(Services.settings.serviceUid + "/Settings/Gui/Gauges/Speed/Max") || 0
				VeQuickItem { uid: gps.uid + "/Speed" }
			}
		}
	}

	// Animate meteo values.
	Instantiator {
		model: FilteredServiceModel { serviceTypes: ["meteo"] }
		delegate: Item {
			id: meteo

			required property string uid

			MockDataRandomizer {
				active: Global.mainView && Global.mainView.mainViewVisible
				VeQuickItem { uid: meteo.uid + "/Irradiance" }
				VeQuickItem { uid: meteo.uid + "/WindSpeed" }
				VeQuickItem { uid: meteo.uid + "/InstallationPower" }
			}
			MockDataRangeAnimator {
				active: Global.mainView && Global.mainView.mainViewVisible
				stepSize: 45
				maximumValue: 360
				VeQuickItem { uid: meteo.uid + "/WindDirection" }
			}
		}
	}

	// When PowerGuard consumption or production is enabled (Active changes from 0 to 1), set its
	// power and phase limits to -1 (not limited).
	Instantiator {
		model: FilteredServiceModel { serviceTypes: [] }
		delegate: Instantiator {
			id: powerGuardService

			required property string uid

			model: ["Consumption", "Production"]
			delegate: VeQuickItem {
				id: powerGuardActive

				required property string modelData
				readonly property string bindPrefix: powerGuardService.uid + "/PowerGuard/" + modelData

				// The value before the latest change. The handler below does not run for the value
				// that is already there when the item is created, so it is stored on completion.
				property var previousValue

				// Each direction has its own function, as Qt.callLater() runs a function only once
				// per event loop pass, even if it is called several times.
				function resetLimits() {
					for (const path of ["/Ac/Power", "/Ac/L1/Current", "/Ac/L2/Current", "/Ac/L3/Current"]) {
						MockManager.setValue(bindPrefix + path, -1)
					}
				}

				uid: bindPrefix + "/Active"
				onValueChanged: {
					if (previousValue == 0 && value == 1) {
						Qt.callLater(powerGuardActive.resetLimits)
					}
					previousValue = value
				}
				Component.onCompleted: previousValue = value
			}
		}
	}
}
