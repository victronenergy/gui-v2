/*
 * Copyright (C) 2026 Victron Energy B.V.
 * See LICENSE.txt for license information.
*/

import QtQuick
import Victron.Camper
import Victron.VenusOS
import QtTest

/*
	Tests the derivation of the RV states, from the table in the "Custom Illustrations" section of
	the UI design document.
*/
TestCase {
	id: root

	name: "CamperStateTest"

	CamperState {
		id: model
	}

	CamperTheme {
		id: testTheme
		colors.deviceLogo: "#0000ff"
		colors.deviceAlarmLogo: "#ff0000"
		colors.deviceInactiveLogo: "#00ff00"
	}

	CamperBattery {
		id: battery
		theme: testTheme
		designScale: 1
	}

	CamperDevice {
		id: device
		theme: testTheme
		designScale: 1
	}

	CamperView {
		id: view
	}

	CamperFlowArrow {
		id: arrow
		theme: testTheme
		designScale: 1
	}

	function init() {
		model.activeInputSource = model.sourceNotAvailable
		model.acInputSources = []
		model.systemState = -1
		model.inverterChargerPower = NaN
		model.alternatorStates = []
		model.lowSocAlarm = model.alarmOk
		model.veBusLowBatteryAlarm = model.alarmOk
		model.solarDeviceCount = 0
		model.activeInputPower = NaN
		model.generatorPower = NaN
		model.solarPower = NaN
		model.alternatorPower = NaN
		model.batteryPower = NaN
		model.dcLoadsPower = NaN
		model.acLoadsPower = NaN
		model.inverterChargerInputPower = NaN
		model.acOutputPower = NaN
	}

	function test_shore_data() {
		return [
			{ tag: "bulk", state: 3, power: NaN, charging: true, passThrough: false },
			{ tag: "absorption", state: 4, power: NaN, charging: true, passThrough: false },
			{ tag: "float", state: 5, power: NaN, charging: true, passThrough: false },
			{ tag: "passthru", state: 8, power: NaN, charging: false, passThrough: true },
			{ tag: "inverting", state: 9, power: NaN, charging: false, passThrough: false },
			{ tag: "system state invalid", state: -1, power: 500, charging: false, passThrough: false },
			{ tag: "power ignored without external control", state: 8, power: 500, charging: false, passThrough: true },
			{ tag: "external control, charging", state: 252, power: 500, charging: true, passThrough: false },
			{ tag: "external control, at threshold", state: 252, power: 30, charging: true, passThrough: false },
			{ tag: "external control, below threshold", state: 252, power: 29, charging: false, passThrough: true },
			{ tag: "external control, discharging", state: 252, power: -100, charging: false, passThrough: true },
			{ tag: "external control, no power", state: 252, power: NaN, charging: false, passThrough: false },
		]
	}

	// Grid is treated as shore, so every row is checked for both.
	function test_shore(data) {
		for (const source of [model.sourceShore, model.sourceGrid]) {
			model.activeInputSource = source
			model.systemState = data.state
			model.inverterChargerPower = data.power
			compare(model.shoreCharging, data.charging)
			compare(model.passThrough, data.passThrough)
			compare(model.scenario, model.scenarioCharging)
		}
	}

	function test_notOnShore_data() {
		return [
			{ tag: "generator", source: 2 },
			{ tag: "inverting", source: 240 },
			{ tag: "not available", source: 0 },
		]
	}

	function test_notOnShore(data) {
		model.activeInputSource = data.source
		model.systemState = 3
		model.inverterChargerPower = 500
		compare(model.shoreCharging, false)
		compare(model.passThrough, false)
		compare(model.scenario, model.scenarioOffGrid)
	}

	function test_driving_data() {
		return [
			{ tag: "off", state: 0, driving: false },
			{ tag: "fault", state: 2, driving: false },
			{ tag: "bulk", state: 3, driving: true },
			{ tag: "absorption", state: 4, driving: true },
			{ tag: "float", state: 5, driving: true },
			{ tag: "storage", state: 6, driving: true },
			{ tag: "equalize", state: 7, driving: true },
			{ tag: "above range", state: 8, driving: false },
			{ tag: "external control", state: 252, driving: true },
			{ tag: "no alternator", state: -1, driving: false },
		]
	}

	function test_driving(data) {
		model.activeInputSource = model.sourceInverting
		model.alternatorStates = [data.state]
		compare(model.driving, data.driving)
		compare(model.scenario, data.driving ? model.scenarioDriving : model.scenarioOffGrid)
	}

	function test_drivingWithSeveralAlternators_data() {
		return [
			{ tag: "none", states: [], driving: false },
			{ tag: "one running", states: [0, 4], driving: true },
			{ tag: "first running", states: [252, 0], driving: true },
			{ tag: "none running", states: [0, 2], driving: false },
			{ tag: "one unknown, one running", states: [-1, 5], driving: true },
			{ tag: "all unknown", states: [-1, -1], driving: false },
		]
	}

	function test_drivingWithSeveralAlternators(data) {
		model.alternatorStates = data.states
		compare(model.driving, data.driving)
	}

	function test_scenario_data() {
		return [
			{ tag: "shore wins over driving", source: 3, state: 4, scenario: model.scenarioCharging },
			{ tag: "grid", source: 1, state: 0, scenario: model.scenarioCharging },
			{ tag: "driving wins over off-grid", source: 240, state: 4, scenario: model.scenarioDriving },
			{ tag: "engine off, inverting", source: 240, state: 0, scenario: model.scenarioOffGrid },
			{ tag: "generator", source: 2, state: 0, scenario: model.scenarioOffGrid },
			{ tag: "generator while driving", source: 2, state: 4, scenario: model.scenarioDriving },
			{ tag: "off-grid without alternator", source: 240, state: -1, scenario: model.scenarioOffGrid },
			{ tag: "no input available", source: 0, state: -1, scenario: model.scenarioOffGrid },
			{ tag: "source unknown", source: -1, state: -1, scenario: model.scenarioUnknown },
			{ tag: "source unknown, driving", source: -1, state: 4, scenario: model.scenarioDriving },
		]
	}

	function test_scenario(data) {
		model.activeInputSource = data.source
		model.alternatorStates = [data.state]
		compare(model.scenario, data.scenario)
	}

	function test_lowBatteryAlarm_data() {
		return [
			{ tag: "inactive", alarm: 0, active: false },
			{ tag: "warning", alarm: 1, active: false },
			{ tag: "alarm", alarm: 2, active: true },
		]
	}

	function test_lowBatteryAlarm(data) {
		model.lowSocAlarm = data.alarm
		compare(model.lowBatteryAlarm, data.active)
		// The battery's low SOC alarm does not stop the inverter/charger.
		compare(model.acOutputCut, false)
	}

	function test_acOutputCut_data() {
		return [
			{ tag: "inactive", alarm: 0, cut: false },
			{ tag: "warning", alarm: 1, cut: false },
			{ tag: "alarm", alarm: 2, cut: true },
		]
	}

	function test_acOutputCut(data) {
		model.veBusLowBatteryAlarm = data.alarm
		compare(model.acOutputCut, data.cut)
	}

	function test_inverterChargerOff_data() {
		return [
			{ tag: "unknown", state: -1, off: false },
			{ tag: "off", state: 0, off: true },
			{ tag: "bulk", state: 3, off: false },
			{ tag: "inverting", state: 9, off: false },
		]
	}

	function test_inverterChargerOff(data) {
		model.systemState = data.state
		compare(model.inverterChargerOff, data.off)
	}

	function test_lowBatteryAlarm_coexistsWithOtherStates() {
		model.activeInputSource = model.sourceShore
		model.systemState = 3
		model.lowSocAlarm = 2
		compare(model.lowBatteryAlarm, true)
		compare(model.shoreCharging, true)
	}

	// Unknown inputs must not read as a known state.
	function test_defaultsAreUnknown() {
		const state = Qt.createQmlObject("import Victron.Camper; CamperState {}", root)
		compare(state.activeInputSource, state.sourceUnknown)
		compare(state.systemState, state.systemStateUnknown)
		compare(state.lowSocAlarm, state.alarmUnknown)
		compare(state.veBusLowBatteryAlarm, state.alarmUnknown)
		compare(state.sourceKnown, false)
		compare(state.externalAcInput, false)
		compare(state.scenario, state.scenarioUnknown)
		compare(state.lowBatteryAlarm, false)
		compare(state.lowBatteryAlarmKnown, false)
		compare(state.acOutputCut, false)
		compare(state.acOutputCutKnown, false)
		compare(state.inverterChargerOff, false)
		state.destroy()
	}

	function test_alarmKnown_data() {
		return [
			{ tag: "unknown", alarm: -1, active: false, known: false },
			{ tag: "ok", alarm: 0, active: false, known: true },
			{ tag: "warning", alarm: 1, active: false, known: true },
			{ tag: "alarm", alarm: 2, active: true, known: true },
		]
	}

	function test_alarmKnown(data) {
		model.lowSocAlarm = data.alarm
		model.veBusLowBatteryAlarm = data.alarm
		compare(model.lowBatteryAlarm, data.active)
		compare(model.lowBatteryAlarmKnown, data.known)
		compare(model.acOutputCut, data.active)
		compare(model.acOutputCutKnown, data.known)
	}

	function test_presence_data() {
		return [
			{ tag: "nothing", solarDevices: 0, sources: [], solar: false, generator: false },
			{ tag: "one solar charger", solarDevices: 1, sources: [3, -1], solar: true, generator: false },
			{ tag: "generator on input 2", solarDevices: 0, sources: [3, 2], solar: false, generator: true },
			{ tag: "generator on input 1", solarDevices: 2, sources: [2, 1], solar: true, generator: true },
			{ tag: "inputs unknown", solarDevices: 0, sources: [-1, -1], solar: false, generator: false },
		]
	}

	function test_presence(data) {
		model.solarDeviceCount = data.solarDevices
		model.acInputSources = data.sources
		compare(model.solarPresent, data.solar)
		compare(model.generatorPresent, data.generator)
	}

	function test_activeWidgets_data() {
		return [
			{ tag: "unknown", power: NaN, active: false },
			{ tag: "zero", power: 0, active: false },
			{ tag: "noise", power: 29, active: false },
			{ tag: "at threshold", power: 30, active: true },
			{ tag: "negative noise", power: -29, active: false },
			{ tag: "negative", power: -30, active: true },
		]
	}

	// Every widget uses the same noise rule, in either direction.
	function test_activeWidgets(data) {
		model.activeInputSource = model.sourceShore
		model.acInputSources = [model.sourceShore, model.sourceGenerator]
		model.activeInputPower = data.power
		model.generatorPower = data.power
		model.solarPower = data.power
		model.alternatorPower = data.power
		model.batteryPower = data.power
		model.dcLoadsPower = data.power
		model.acLoadsPower = data.power
		compare(model.gridShoreActive, data.active)
		compare(model.generatorActive, data.active)
		compare(model.solarActive, data.active)
		compare(model.alternatorActive, data.active)
		compare(model.batteryActive, data.active)
		compare(model.dcLoadsActive, data.active)
		compare(model.acLoadsActive, data.active)
	}

	function test_gridShorePower_data() {
		return [
			{ tag: "shore", source: 3, power: 1850 },
			{ tag: "grid", source: 1, power: 1850 },
			{ tag: "generator", source: 2, power: NaN },
			{ tag: "inverting", source: 240, power: NaN },
			{ tag: "unknown", source: -1, power: NaN },
		]
	}

	// The active input's power belongs to the shore widget only while that input is shore or grid.
	function test_gridShorePower(data) {
		model.activeInputSource = data.source
		model.activeInputPower = 1850
		compare(model.gridShorePower, data.power)
		compare(model.gridShoreActive, !isNaN(data.power))
	}

	// The inverter/charger's input is read from the device, not from system/Ac/ActiveIn, which is
	// the input meter's reading when there is one.
	function test_inverterChargerInputPrefix_data() {
		return [
			{ tag: "VE.Bus", uid: "mqtt/vebus/274", type: "vebus", input: -1, prefix: "mqtt/vebus/274/Ac/ActiveIn" },
			{ tag: "Multi RS on input 1", uid: "mqtt/acsystem/0", type: "acsystem", input: 0, prefix: "mqtt/acsystem/0/Ac/In/1" },
			{ tag: "Multi RS on input 2", uid: "mqtt/acsystem/0", type: "acsystem", input: 1, prefix: "mqtt/acsystem/0/Ac/In/2" },
			{ tag: "Multi RS inverting", uid: "mqtt/acsystem/0", type: "acsystem", input: 240, prefix: "" },
			{ tag: "Multi RS input unknown", uid: "mqtt/acsystem/0", type: "acsystem", input: -1, prefix: "" },
			{ tag: "inverter without input", uid: "mqtt/inverter/276", type: "inverter", input: -1, prefix: "" },
			{ tag: "no inverter/charger", uid: "", type: "", input: -1, prefix: "" },
		]
	}

	function test_inverterChargerInputPrefix(data) {
		compare(model.inverterChargerInputPrefix(data.uid, data.type, data.input), data.prefix)
	}

	// A connected input comes before a disconnected one with the same source.
	function test_inputIndex_data() {
		return [
			{ tag: "no generator", source: 2, sources: [3, 1], connected: [true, false], index: -1 },
			{ tag: "generator on input 1", source: 2, sources: [2, 3], connected: [false, true], index: 0 },
			{ tag: "generator on input 2", source: 2, sources: [3, 2], connected: [false, false], index: 1 },
			{ tag: "two generators, none connected", source: 2, sources: [2, 2], connected: [false, false], index: 0 },
			{ tag: "two generators, input 1 connected", source: 2, sources: [2, 2], connected: [true, false], index: 0 },
			{ tag: "two generators, input 2 connected", source: 2, sources: [2, 2], connected: [false, true], index: 1 },
			{ tag: "two shore inputs, input 2 connected", source: 3, sources: [3, 3], connected: [false, true], index: 1 },
			{ tag: "unknown source", source: -1, sources: [3, 2], connected: [true, false], index: -1 },
			{ tag: "same service type, input 2 connected", source: "vebus", sources: ["vebus", "vebus"], connected: [false, true], index: 1 },
		]
	}

	function test_inputIndex(data) {
		compare(model.inputIndex(data.source, data.sources, data.connected), data.index)
	}

	function test_generatorNeedsAnInput() {
		model.generatorPower = 2600
		compare(model.generatorActive, false)
		compare(model.flowGeneratorToInverterCharger, false)
		model.acInputSources = [model.sourceShore, model.sourceGenerator]
		compare(model.generatorActive, true)
		compare(model.flowGeneratorToInverterCharger, false)
		model.activeInputSource = model.sourceGenerator
		compare(model.flowGeneratorToInverterCharger, false)
		model.activeInputPower = 2600
		compare(model.flowGeneratorToInverterCharger, true)
	}

	function test_inverterChargerActive_data() {
		return [
			{ tag: "off", state: 0, power: 500, active: false },
			{ tag: "inverting", state: 9, power: 0, active: true },
			{ tag: "unknown, power flowing", state: -1, power: 500, active: true },
			{ tag: "unknown, no power", state: -1, power: 0, active: false },
		]
	}

	function test_inverterChargerActive(data) {
		model.systemState = data.state
		model.dcLoadsPower = data.power
		compare(model.inverterChargerActive, data.active)
	}

	function test_batteryMode_data() {
		return [
			{ tag: "unknown", power: NaN, charging: false, discharging: false },
			{ tag: "idle", power: 0, charging: false, discharging: false },
			{ tag: "charging below the noise threshold", power: 5, charging: true, discharging: false },
			{ tag: "discharging", power: -780, charging: false, discharging: true },
		]
	}

	// As gui-v2's battery_modeFromPower(): any sign counts, with no noise threshold.
	function test_batteryMode(data) {
		model.batteryPower = data.power
		compare(model.batteryCharging, data.charging)
		compare(model.batteryDischarging, data.discharging)
	}

	function test_flows_data() {
		return [
			{
				tag: "shore charging",
				source: 3, state: 3, input: 1850, battery: 560, solar: 320, dc: 210, ac: 1080,
				flows: ["GridToInverterCharger", "InverterChargerToBattery", "SolarToBattery", "BatteryToDc",
					"InverterChargerToAc"],
			},
			{
				tag: "pass-through",
				source: 3, state: 8, input: 1080, battery: 0, dc: 210, ac: 1080,
				flows: ["GridToInverterCharger", "BatteryToDc", "InverterChargerToAc"],
			},
			{
				tag: "shore, battery charged by solar while passing through",
				source: 3, state: 8, input: 1080, battery: 300, solar: 320, ac: 1080,
				flows: ["GridToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "generator charging",
				source: 2, sources: [3, 2], state: 3, input: 2600, generator: 2600, battery: 900, dc: 210, ac: 1400,
				flows: ["GeneratorToInverterCharger", "InverterChargerToBattery", "BatteryToDc", "InverterChargerToAc"],
			},
			{
				tag: "generator, battery charged by solar while passing through",
				source: 2, sources: [3, 2], state: 8, input: 1080, generator: 1080, battery: 300, solar: 320, ac: 1080,
				flows: ["GeneratorToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "generator running, shore connected",
				source: 3, sources: [3, 2], state: 3, input: 1850, generator: 2600, battery: 560, dc: 210, ac: 1080,
				flows: ["GridToInverterCharger", "InverterChargerToBattery", "BatteryToDc", "InverterChargerToAc"],
			},
			{
				tag: "generator running, not connected, while inverting",
				source: 240, sources: [3, 2], state: 9, generator: 2600, battery: 300, solar: 320, ac: 890,
				flows: ["SolarToBattery", "InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "generator charging in storage",
				source: 2, sources: [3, 2], state: 6, input: 2600, generator: 2600, battery: 900, ac: 1400,
				flows: ["GeneratorToInverterCharger", "InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore charging in equalize",
				source: 3, state: 7, input: 1850, battery: 560, ac: 1080,
				flows: ["GridToInverterCharger", "InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "generator under external control, charging",
				source: 2, sources: [3, 2], state: 252, charger: 900, input: 2600, generator: 2600, battery: 900, ac: 1400,
				flows: ["GeneratorToInverterCharger", "InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "generator under external control, passing through",
				source: 2, sources: [3, 2], state: 252, charger: 0, input: 1080, generator: 1080, battery: 300, solar: 320, ac: 1080,
				flows: ["GeneratorToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore input limited, battery assists",
				source: 3, state: 10, input: 1000, charger: -1100, battery: -1100, ac: 2000,
				flows: ["GridToInverterCharger", "InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "generator selected, reading 0 W, PV on the input feeds the inverter/charger",
				source: 2, sources: [3, 2], state: 3, generator: 0, inverterChargerInput: 900, charger: 560, battery: 560, ac: 300,
				flows: ["InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "grid exporting while PV before the inverter/charger feeds it",
				source: 1, state: 3, input: -500, inverterChargerInput: 1000, charger: 560, battery: 560, ac: 400,
				flows: ["InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "grid exporting, charger power unknown",
				source: 1, state: 3, input: -500, inverterChargerInput: 1000, battery: 560, ac: 400,
				flows: ["InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore assisting, charger power unknown, solar charging",
				source: 3, state: 10, input: 1080, battery: 300, solar: 320, ac: 1500,
				flows: ["GridToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore, fault, solar charging",
				source: 3, state: 2, input: 1080, battery: 300, solar: 320, ac: 1080,
				flows: ["GridToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore charging in battery safe",
				source: 3, state: 0xF8, input: 1850, battery: 560, ac: 1080,
				flows: ["GridToInverterCharger", "InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore passing through, DC loads from the battery",
				source: 3, state: 8, input: 1080, charger: 0, battery: -200, dc: 200, ac: 1080,
				flows: ["GridToInverterCharger", "BatteryToDc", "InverterChargerToAc"],
			},
			{
				tag: "charger power known, charging",
				source: 3, state: 8, input: 1850, charger: 560, battery: 560, ac: 1080,
				flows: ["GridToInverterCharger", "InverterChargerToBattery", "InverterChargerToAc"],
			},
			{
				tag: "shore, charger state unknown, solar charging",
				source: 3, state: -1, input: 1080, battery: 300, solar: 320, ac: 1080,
				flows: ["GridToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "external control, charger power unknown",
				source: 3, state: 252, input: 1080, battery: 300, solar: 320, ac: 1080,
				flows: ["GridToInverterCharger", "SolarToBattery", "InverterChargerToAc"],
			},
			{
				tag: "grid meter counts loads before the inverter/charger",
				source: 1, state: 8, input: 2000, inverterChargerInput: 10, battery: 0, ac: 2000, acOut: 0,
				flows: [],
			},
			{
				tag: "inverter/charger off, input-side loads still powered",
				source: 3, state: 0, input: 800, inverterChargerInput: 0, ac: 800, acOut: 0,
				flows: [],
			},
			{
				tag: "inverter/charger off, its input and output unknown",
				source: 3, state: 0, input: 800, charger: 300, battery: 300, ac: 800,
				flows: [],
			},
			{
				tag: "inverter/charger off on generator, its input and output unknown",
				source: 2, sources: [3, 2], state: 0, input: 800, generator: 800, battery: -400, ac: 800,
				flows: [],
			},
			{
				tag: "inverter/charger input and output known",
				source: 2, sources: [3, 2], state: 8, input: 2600, generator: 2600, inverterChargerInput: 900, ac: 2600, acOut: 900,
				flows: ["GeneratorToInverterCharger", "InverterChargerToAc"],
			},
			{
				tag: "generator meter also counts loads before the inverter/charger",
				source: 2, sources: [3, 2], state: 8, input: 10, generator: 2600, battery: 0, ac: 100,
				flows: ["InverterChargerToAc"],
			},
			{
				tag: "shore connected, loads met by AC-coupled PV, battery idle",
				source: 3, state: 8, input: 10, battery: 0, ac: 100,
				flows: ["InverterChargerToAc"],
			},
			{
				tag: "grid connected, battery feeds the loads",
				source: 1, state: 9, input: 5, battery: -400, ac: 400,
				flows: ["InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "solar power without a solar device",
				source: 240, state: 0, solarDevices: 0, battery: 300, solar: 320,
				flows: [],
			},
			{
				tag: "driving",
				source: 240, state: 0, alternator: 620, battery: 480, solar: 320, dc: 210,
				flows: ["AlternatorToBattery", "SolarToBattery", "BatteryToDc"],
			},
			{
				tag: "off-grid, inverting",
				source: 240, state: 9, battery: -780, solar: 320, dc: 210, ac: 890,
				flows: ["BatteryToDc", "InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "solar does not reach a discharging battery",
				source: 240, state: 9, battery: -100, solar: 320, ac: 890,
				flows: ["InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "AC output cut",
				source: 240, state: 2, veBusAlarm: 2, battery: -320, dc: 320, ac: 100,
				flows: ["BatteryToDc"],
			},
			{
				tag: "noise draws nothing",
				source: 3, state: 3, input: 29, battery: 29, solar: 29, alternator: 29, dc: 29, ac: 29,
				flows: [],
			},
			{
				tag: "input unknown, loads powered, battery unknown",
				source: -1, state: 9, ac: 100, acOut: 100,
				flows: ["InverterChargerToAc"],
			},
			{
				tag: "input unknown, battery feeds the loads",
				source: -1, state: 9, battery: -400, ac: 400, acOut: 400,
				flows: ["InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "input unknown, inverter/charger takes DC power",
				source: -1, state: 9, charger: -400, ac: 400, acOut: 400,
				flows: ["InverterChargerToAc", "BatteryToInverterCharger"],
			},
			{
				tag: "nothing known",
				source: -1, flows: [],
			},
		]
	}

	function test_flows(data) {
		const allFlows = ["GridToInverterCharger", "GeneratorToInverterCharger", "SolarToBattery",
				"AlternatorToBattery", "BatteryToDc", "InverterChargerToAc", "BatteryToInverterCharger",
				"InverterChargerToBattery"]
		model.activeInputSource = data.source
		model.acInputSources = data.sources ?? []
		model.systemState = data.state ?? -1
		model.veBusLowBatteryAlarm = data.veBusAlarm ?? 0
		model.inverterChargerPower = data.charger ?? NaN
		model.activeInputPower = data.input ?? NaN
		model.generatorPower = data.generator ?? NaN
		model.solarPower = data.solar ?? NaN
		model.solarDeviceCount = data.solarDevices ?? (data.solar === undefined ? 0 : 1)
		model.alternatorPower = data.alternator ?? NaN
		model.batteryPower = data.battery ?? NaN
		model.dcLoadsPower = data.dc ?? NaN
		model.acLoadsPower = data.ac ?? NaN
		model.inverterChargerInputPower = data.inverterChargerInput ?? NaN
		model.acOutputPower = data.acOut ?? NaN
		for (const flow of allFlows) {
			compare(model["flow" + flow], data.flows.indexOf(flow) >= 0, flow)
		}
	}

	// The RV battery shows the same percentage as the rest of gui-v2 (src/units.cpp).
	function test_batteryPercent_data() {
		return [
			{ tag: "unknown", value: NaN, text: "--%" },
			{ tag: "50.4", value: 50.4, text: "50%" },
			{ tag: "98.6", value: 98.6, text: "99%" },
			{ tag: "99.7", value: 99.7, text: "99%" },
			{ tag: "99.9", value: 99.9, text: "100%" },
			{ tag: "100", value: 100, text: "100%" },
		]
	}

	function test_batteryPercent(data) {
		compare(battery.percentText(data.value), data.text)
	}

	// The standalone app's power text matches gui-v2's Units (src/units.cpp).
	function test_powerFormatter_data() {
		const values = [0, 0.4, 0.6, -0.6, 1, -1, 1.5, 2.5, -1.5, -2.5, 29.5, -30.5, 999.5, -999.5,
				9998.6, 9999, 9999.4, 9999.5, -9999.5, 9999.96, 10000, -10000, 10049, 10499, -10499,
				10500, 12345, 99994, 99995, -99995, 123456, 999499, 999500, 999999, 1000000,
				1234567, 9999999, 10000000, 12345678, 1e9, 1.5e12, 1.234e13]
		return values.map((value) => ({ tag: String(value), value: value }))
	}

	function test_powerFormatter(data) {
		const expected = Units.getDisplayText(VenusOS.Units_Watt, data.value)
		const actual = view.powerFormatter(data.value)
		compare(actual.number + " " + actual.unit, expected.number + " " + expected.unit)
	}

	// The same over a spread of values, with halves and of every magnitude.
	function test_powerFormatterSweep() {
		let seed = 1
		for (let i = 0; i < 20000; ++i) {
			seed = (Math.imul(seed, 1103515245) + 12345) & 0x7fffffff
			const halves = (seed % 200001) - 100000
			const value = halves / 2 * Math.pow(10, i % 9) / 1000
			const expected = Units.getDisplayText(VenusOS.Units_Watt, value)
			const actual = view.powerFormatter(value)
			compare(actual.number + " " + actual.unit, expected.number + " " + expected.unit, String(value))
		}
	}

	// The battery percentage matches Units too, from 0% to 100% in steps of 0.05%.
	function test_batteryPercentSweep() {
		for (let i = 0; i <= 2000; ++i) {
			const value = i / 20
			const expected = Units.getDisplayText(VenusOS.Units_Percentage, value)
			compare(battery.percentText(value), expected.number + expected.unit, String(value))
		}
	}

	// The device logo takes the colour made for each fill.
	function test_deviceLogoColor_data() {
		return [
			{ tag: "active", active: true, alarm: false, color: "#0000ff" },
			{ tag: "inactive", active: false, alarm: false, color: "#00ff00" },
			{ tag: "alarm", active: true, alarm: true, color: "#ff0000" },
			{ tag: "inactive alarm", active: false, alarm: true, color: "#ff0000" },
		]
	}

	function test_deviceLogoColor(data) {
		device.active = data.active
		device.alarm = data.alarm
		compare(device.logoColor, Qt.color(data.color))
	}

	// A flow arrow's corners never cut more than the line between them, which would draw it
	// backwards. A segment with a corner at one end only keeps its larger curve.
	function test_flowArrowCorners_data() {
		return [
			{ tag: "short middle segment", end: [40, 4], turnX: 20, radius: 6, radii: [2, 2] },
			{ tag: "inverter/charger to battery at 800x480", end: [15.5, 21.34], turnY: 10.67, radius: 12.4, radii: [7.75, 7.75] },
			{ tag: "short end segments", end: [8.66, 52], turnX: 4.33, radius: 12.4, radii: [3.2475, 3.2475] },
			{ tag: "long segments", end: [100, 60], turnX: 50, radius: 6, radii: [6, 6] },
			{ tag: "one corner", end: [20, 40], radius: 6, radii: [6] },
		]
	}

	function test_flowArrowCorners(data) {
		arrow.cornerRadius = data.radius
		arrow.startX = 0
		arrow.startY = 0
		arrow.endX = data.end[0]
		arrow.endY = data.end[1]
		arrow.turnX = data.turnX ?? NaN
		arrow.turnY = data.turnY ?? NaN
		arrow.horizontalFirst = data.turnY === undefined
		const points = arrow._points
		const radii = arrow._cornerRadii(points)
		compare(radii.length, data.radii.length)
		for (let i = 0; i < radii.length; ++i) {
			fuzzyCompare(radii[i], data.radii[i], 0.0001, "corner " + i)
		}
		for (let j = 1; j < radii.length; ++j) {
			const length = Math.hypot(points[j + 1].x - points[j].x, points[j + 1].y - points[j].y)
			verify(radii[j - 1] + radii[j] <= length, "segment " + j)
		}
	}
}
