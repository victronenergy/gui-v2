/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick

/*
	The RV illustration, for a given set of system values.

	This has no backend dependencies. The owner provides the values, and may replace the text.
*/
Item {
	id: root

	property int colorScheme: 0  // 0: light, 1: dark
	property CamperTheme theme: CamperTheme {
		colors.dark: root.colorScheme === 1
	}

	// The rules that interpret the values, also for a host that picks which values to pass.
	readonly property alias camperState: rvState

	// The raw system values, which CamperState interprets. See CamperState for their meaning.
	property alias activeInputSource: rvState.activeInputSource
	property alias acInputSources: rvState.acInputSources
	property alias systemState: rvState.systemState
	property alias inverterChargerPower: rvState.inverterChargerPower
	property alias alternatorStates: rvState.alternatorStates
	property alias lowSocAlarm: rvState.lowSocAlarm
	property alias veBusLowBatteryAlarm: rvState.veBusLowBatteryAlarm
	property alias solarDeviceCount: rvState.solarDeviceCount
	property alias activeInputPower: rvState.activeInputPower
	property alias generatorPower: rvState.generatorPower
	property alias solarPower: rvState.solarPower
	property alias alternatorPower: rvState.alternatorPower
	property alias batteryPower: rvState.batteryPower
	property alias dcLoadsPower: rvState.dcLoadsPower
	property alias acLoadsPower: rvState.acLoadsPower
	property alias hubInputPower: rvState.hubInputPower
	property alias acOutputPower: rvState.acOutputPower
	property real batterySoc: NaN

	// Translated defaults, which a host may replace with its own, e.g. gui-v2's CommonWords.
	//% "Shore"
	property string shoreTitle: qsTrId("camperview_shore")
	//% "Grid"
	property string gridTitle: qsTrId("camperview_grid")
	//% "PV"
	property string solarTitle: qsTrId("camperview_solar_pv")
	//% "Generator"
	property string generatorTitle: qsTrId("camperview_generator")
	//% "Alternator"
	property string alternatorTitle: qsTrId("camperview_alternator")
	//% "DC"
	property string dcLoadsTitle: qsTrId("camperview_dc_loads")
	//% "AC"
	property string acLoadsTitle: qsTrId("camperview_ac_loads")
	//% "AC off"
	property string acOffTitle: qsTrId("camperview_ac_off")
	//% "AC cut"
	property string acCutTitle: qsTrId("camperview_ac_cut")

	// Formats a finite power in Watts as { number, unit }. This default follows gui-v2's Units for
	// Watts (src/units.cpp), for hosts that have no Units: below 1 W is noise and shows 0, whole
	// Watts up to 9999 W, then four digits in the next larger unit. Halves round away from zero.
	property var powerFormatter: function(watts) {
		if (Math.abs(watts) < 1) {
			return { number: "0", unit: "W" }
		}
		const round = (value, decimals) => {
			const factor = Math.pow(10, decimals)
			return Math.sign(value) * Math.round(Math.abs(value) * factor) / factor
		}

		// kW from 10000 W, then MW, GW and TW from 1000 of each, and anything over 9999 scales up.
		const prefixes = ["", "k", "M", "G", "T"]
		let scale = 0
		for (let s = prefixes.length - 1; s >= 1; --s) {
			if (Math.abs(watts) >= (s === 1 ? 10000 : Math.pow(1000, s))) {
				scale = s
				break
			}
		}
		let scaled = watts / Math.pow(1000, scale)
		if (scale < prefixes.length - 1 && Math.abs(scaled) > 9999) {
			++scale
			scaled /= 1000
		}
		const unit = prefixes[scale] + "W"
		if (Math.abs(watts) <= 9999) {
			return { number: round(scaled, 0).toFixed(0), unit: unit }
		}

		// Show four digits in total, e.g. 10.50 kW.
		const wholeDigits = Math.abs(scaled).toFixed(0).length
		const decimals = (scaled === Math.floor(scaled) && wholeDigits === 4) ? 0
				: Math.abs(scaled) < 1 ? 3
				: Math.max(0, 4 - wholeDigits)
		let number = round(scaled, decimals).toFixed(decimals)
		const digits = number.replace("-", "").replace(".", "").length
		if (digits < 4) {
			number += (decimals === 0 ? "." : "") + "0".repeat(4 - digits)
		}
		return { number: number, unit: unit }
	}

	CamperState {
		id: rvState
	}

	CamperScene {
		anchors.fill: parent
		camperState: rvState
		theme: root.theme
		powerFormatter: root.powerFormatter
		gridShoreTitle: rvState.gridInput ? root.gridTitle : root.shoreTitle
		solarTitle: root.solarTitle
		generatorTitle: root.generatorTitle
		alternatorTitle: root.alternatorTitle
		dcLoadsTitle: root.dcLoadsTitle
		acLoadsTitle: root.acLoadsTitle
		acOffTitle: root.acOffTitle
		acCutTitle: root.acCutTitle
		batterySoc: root.batterySoc
	}
}
