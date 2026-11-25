/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	A configuration for each of the states of the RV illustration.

	These set the paths that a real system publishes, and use fixed values so that captures of
	these configurations are reproducible.
*/
Item {
	id: root

	readonly property string _solarServiceUid: "com.victronenergy.solarcharger.camper"
	readonly property string _alternatorServiceUid: "com.victronenergy.alternator.ttyUSB0"
	readonly property string _batteryServiceUid: "com.victronenergy.battery.ttyUSB1"
	readonly property string _veBusServiceUid: "com.victronenergy.vebus.ttyS2"

	readonly property var configs: [
		{
			name: "Shore charging",
			source: VenusOS.AcInputs_InputSource_Shore, state: VenusOS.System_State_BulkCharging, inverterChargerPower: 560,
			inputPower: 1850, batteryPower: 560, soc: 80, solar: 320, dc: 210, ac: 1080,
		},
		{
			name: "Pass-through",
			source: VenusOS.AcInputs_InputSource_Shore, state: VenusOS.System_State_PassThrough, inverterChargerPower: 0,
			inputPower: 1080, batteryPower: 0, soc: 100, dc: 210, ac: 1080,
		},
		{
			name: "Shore charging, external control",
			source: VenusOS.AcInputs_InputSource_Shore, state: VenusOS.System_State_ExternalControl, inverterChargerPower: 560,
			inputPower: 1850, batteryPower: 560, soc: 80, solar: 320, dc: 210, ac: 1080,
		},
		{
			name: "Pass-through, external control",
			source: VenusOS.AcInputs_InputSource_Shore, state: VenusOS.System_State_ExternalControl, inverterChargerPower: 0,
			inputPower: 1080, batteryPower: 0, soc: 100, dc: 210, ac: 1080,
		},
		{
			name: "Grid charging",
			source: VenusOS.AcInputs_InputSource_Grid, state: VenusOS.System_State_BulkCharging, inverterChargerPower: 560,
			inputPower: 1850, batteryPower: 560, soc: 80, dc: 210, ac: 1080,
		},
		{
			name: "Driving",
			source: VenusOS.AcInputs_InputSource_Inverting, state: VenusOS.System_State_Off, inverterChargerPower: 0,
			alternatorState: 4, alternatorPower: 620, batteryPower: 480, soc: 60, solar: 320, dc: 210,
		},
		{
			name: "Off-grid, discharging",
			source: VenusOS.AcInputs_InputSource_Inverting, state: VenusOS.System_State_Inverting, inverterChargerPower: -950,
			alternatorState: 0, batteryPower: -780, soc: 50, solar: 320, dc: 210, ac: 890,
		},
		{
			name: "Off-grid, discharging (no alternator state)",
			source: VenusOS.AcInputs_InputSource_Inverting, state: VenusOS.System_State_Inverting, inverterChargerPower: -950,
			batteryPower: -780, soc: 50, solar: 320, dc: 210, ac: 890,
		},
		{
			name: "Off-grid, generator running",
			source: VenusOS.AcInputs_InputSource_Generator, state: VenusOS.System_State_BulkCharging, inverterChargerPower: 900,
			inputPower: 2600, batteryPower: 900, soc: 40, dc: 210, ac: 1400,
		},
		{
			name: "Solar only",
			source: VenusOS.AcInputs_InputSource_Inverting, state: VenusOS.System_State_Inverting, inverterChargerPower: -130,
			alternatorState: 0, noGenerator: true, batteryPower: 300, soc: 80, solar: 620, dc: 210, ac: 110,
		},
		{
			name: "Low battery alarm, AC output cut",
			source: VenusOS.AcInputs_InputSource_Inverting, state: VenusOS.System_State_FaultCondition, inverterChargerPower: 0,
			alternatorState: 0, lowSocAlarm: 2, veBusLowBatteryAlarm: 2, batteryPower: -320, soc: 12, solar: 0, dc: 320, ac: 0,
		},
		{
			name: "Low battery alarm, still inverting",
			source: VenusOS.AcInputs_InputSource_Inverting, state: VenusOS.System_State_Inverting, inverterChargerPower: -230,
			alternatorState: 0, lowSocAlarm: 2, batteryPower: -520, soc: 12, solar: 0, dc: 320, ac: 200,
		},
		{
			name: "No solar panels",
			source: VenusOS.AcInputs_InputSource_Shore, state: VenusOS.System_State_BulkCharging, inverterChargerPower: 560,
			noSolar: true, inputPower: 1850, batteryPower: 560, soc: 80, dc: 210, ac: 1080,
		},
		{
			name: "No solar panels, no generator",
			source: VenusOS.AcInputs_InputSource_Shore, state: VenusOS.System_State_BulkCharging, inverterChargerPower: 560,
			noSolar: true, noGenerator: true, inputPower: 1850, batteryPower: 560, soc: 80, dc: 210, ac: 1080,
		},
		{
			name: "No values available",
			source: VenusOS.AcInputs_InputSource_NotAvailable,
			noSolar: true, noGenerator: true,
		},
		{
			// The generator widget reads the connected input 2, not the disconnected input 1.
			name: "Generator on both inputs, input 2 running",
			source: VenusOS.AcInputs_InputSource_Generator, state: VenusOS.System_State_BulkCharging, inverterChargerPower: 900,
			generatorOnBothInputs: true, inputPower: 2600, batteryPower: 900, soc: 40, dc: 210, ac: 1400,
		},
	]

	function configCount() {
		return configs.length
	}

	function loadConfig(configIndex) {
		const config = configs[configIndex]
		if (!config) {
			return
		}

		const systemUid = Services.system.serviceUid
		const generatorActive = config.source === VenusOS.AcInputs_InputSource_Generator
		const externalActive = config.source === VenusOS.AcInputs_InputSource_Shore
				|| config.source === VenusOS.AcInputs_InputSource_Grid

		MockManager.setValue(systemUid + "/Ac/ActiveIn/Source", config.source)
		MockManager.setValue(systemUid + "/Ac/In/0/Source", config.generatorOnBothInputs ? VenusOS.AcInputs_InputSource_Generator
				: config.source === VenusOS.AcInputs_InputSource_Grid ? VenusOS.AcInputs_InputSource_Grid
				: VenusOS.AcInputs_InputSource_Shore)
		MockManager.setValue(systemUid + "/Ac/In/0/Connected", externalActive ? 1 : 0)
		MockManager.setValue(systemUid + "/Ac/In/1/Source", config.noGenerator
				? VenusOS.AcInputs_InputSource_NotAvailable : VenusOS.AcInputs_InputSource_Generator)
		MockManager.setValue(systemUid + "/Ac/In/1/Connected", generatorActive ? 1 : 0)
		// The mock copies the vebus state to /SystemState/State.
		MockManager.setValue(_veBusServiceUid + "/State", config.state ?? undefined)
		// The mock sums the inverter/charger DC power into /Dc/InverterCharger/Power: positive charges
		// the battery, negative draws from it.
		MockManager.setValue(_veBusServiceUid + "/Dc/0/Power", config.inverterChargerPower ?? undefined)
		MockManager.setValue(_veBusServiceUid + "/Alarms/LowBattery", config.veBusLowBatteryAlarm ?? 0)
		MockManager.setValue(_veBusServiceUid + "/Ac/ActiveIn/L1/P", config.inputPower ?? undefined)
		MockManager.setValue(_veBusServiceUid + "/Ac/ActiveIn/L2/P", undefined)
		MockManager.setValue(_veBusServiceUid + "/Ac/ActiveIn/L3/P", undefined)

		MockManager.setValue(_alternatorServiceUid + "/State", config.alternatorState ?? undefined)
		MockManager.setValue(_alternatorServiceUid + "/Dc/0/Power", config.alternatorPower ?? 0)
		MockManager.setValue(_batteryServiceUid + "/Alarms/LowSoc", config.lowSocAlarm ?? 0)

		if (config.noSolar) {
			if (MockManager.value(_solarServiceUid + "/DeviceInstance") !== undefined) {
				MockManager.removeValue(_solarServiceUid)
			}
		} else {
			MockManager.setValue(_solarServiceUid + "/DeviceInstance", 256)
			MockManager.setValue(_solarServiceUid + "/ProductName", "SmartSolar")
			MockManager.setValue(_solarServiceUid + "/Connected", 1)
			// SolarInputsImpl derives the system PV power from the solar chargers.
			MockManager.setValue(_solarServiceUid + "/Yield/Power", config.solar ?? undefined)
		}

		MockManager.setValue(systemUid + "/Dc/Battery/Power", config.batteryPower ?? undefined)
		MockManager.setValue(systemUid + "/Dc/Battery/Soc", config.soc ?? undefined)
		MockManager.setValue(systemUid + "/Dc/System/Power", config.dc ?? undefined)
		// SystemAcImpl derives the system AC consumption values from the vebus output.
		MockManager.setValue(_veBusServiceUid + "/Ac/Out/L1/P", config.ac ?? undefined)
		MockManager.setValue(_veBusServiceUid + "/Ac/Out/L2/P", undefined)
		MockManager.setValue(_veBusServiceUid + "/Ac/Out/L3/P", undefined)

		return config.name
	}

	objectName: "CamperPageConfig"
}
