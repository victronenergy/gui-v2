/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS
import Victron.Camper

/*
	Shows the RV illustration. This page is available when /Settings/Gui/CustomIllustration is 1.
*/
SwipeViewPage {
	id: root

	readonly property var _inputs: [Services.acInputs.input1, Services.acInputs.input2]
	// The active input by its source, else by its service type, as Services.acInputs.highlightedInput
	// finds it, but preferring a connected input: highlightedInput takes input 1 when both match.
	readonly property AcInput _activeInput: Services.acInputs.activeInSourceValid
			? _inputWith("source", Services.acInputs.activeInSource)
			: Services.acInputs.activeInServiceType
			? _inputWith("serviceType", Services.acInputs.activeInServiceType)
			: Services.acInputs.highlightedInput
	readonly property AcInput _generatorInput: _inputWith("source", VenusOS.AcInputs_InputSource_Generator)
	// The inverter/charger whose input systemcalc uses: its VE.Bus system, else a Multi RS system.
	readonly property string _veBusUid: Services.system.veBus.serviceUid
	readonly property Device _acSystem: acSystemModel.firstObject

	// The /State of every alternator, or -1 where it is not known.
	property list<int> _alternatorStates
	property bool _alternatorPowerKnown

	//% "RV"
	title: qsTrId("nav_rv")
	iconSource: "qrc:/images/camper/rv.svg"
	url: "qrc:/qt/qml/Victron/VenusOS/pages/CamperPage.qml"

	// The input whose property has the given value, preferring a connected one.
	function _inputWith(property, value) {
		const index = camperView.camperState.inputIndex(value, _inputs.map((input) => input?.[property]),
				_inputs.map((input) => !!input?.connected))
		return index >= 0 ? _inputs[index] : null
	}

	function _updateAlternators() {
		const states = []
		for (let i = 0; i < alternatorStateItems.count; ++i) {
			const item = alternatorStateItems.objectAt(i) as VeQuickItem
			states.push(item?.valid ? item.value : -1)
		}
		_alternatorStates = states

		let powerKnown = false
		for (let j = 0; j < alternatorPowerItems.count; ++j) {
			powerKnown = powerKnown || !!(alternatorPowerItems.objectAt(j) as VeQuickItem)?.valid
		}
		_alternatorPowerKnown = powerKnown
	}

	CamperView {
		id: camperView

		anchors.fill: parent

		// Theme colours, as on the overview page, so that custom branding applies.
		theme.colors: CamperColors {
			dark: Theme.colorScheme !== Theme.Light
			background: Theme.color_page_background
			flow: Theme.color_overviewPage_widget_border
			widgetBackground: Theme.color_background_secondary
			widgetActiveBackground: Theme.color_overviewPage_widget_background
			widgetAlarmBackground: Theme.color_darkCritical
			widgetActiveBorder: Theme.color_overviewPage_widget_border
			widgetAlarmBorder: Theme.color_critical
			primaryText: Theme.color_font_primary
			secondaryText: Theme.color_font_secondary
			batteryBackground: Theme.color_background_secondary
			batteryIdleFill: Theme.color_darkInfo
			batteryChargingFill: Theme.color_darkSuccess
			batteryDischargingFill: Theme.color_darkWarning
			batteryAlarmFill: Theme.color_darkCritical
			batteryIdleBorder: Theme.color_info
			batteryChargingBorder: Theme.color_success
			batteryDischargingBorder: Theme.color_warning
			batteryAlarmBorder: Theme.color_critical
			batteryIcon: Theme.color_font_primary
			batteryText: Theme.color_font_primary
			deviceInactive: Theme.color_gray4
			deviceActive: Theme.color_brand
			deviceAlarm: Theme.color_critical
			deviceLogo: Theme.color_button_down_text
			deviceAlarmLogo: Theme.color_camperPage_logo_alarm
			deviceInactiveLogo: Theme.color_camperPage_logo_inactive
		}
		theme.fontFamily: Global.fontFamily
		theme.quantityFontFamily: Global.quantityFontFamily
		powerFormatter: (watts) => Units.getDisplayText(VenusOS.Units_Watt, watts)

		activeInputSource: Services.acInputs.activeInSourceValid ? Services.acInputs.activeInSource : -1
		acInputSources: [Services.acInputs.input1?.source ?? -1, Services.acInputs.input2?.source ?? -1]
		systemState: systemStateItem.valid ? systemStateItem.value : -1
		inverterChargerPower: inverterChargerPowerItem.valid ? inverterChargerPowerItem.value : NaN
		alternatorStates: root._alternatorStates
		lowSocAlarm: lowSocAlarmItem.valid ? lowSocAlarmItem.value : -1
		veBusLowBatteryAlarm: veBusLowBatteryAlarmItem.valid ? veBusLowBatteryAlarmItem.value : -1
		solarDeviceCount: Services.solar.inputCount

		activeInputPower: root._activeInput?.power ?? NaN
		generatorPower: root._generatorInput?.power ?? NaN
		solarPower: Services.system.solar.power
		// The model's total counts a missing reading as 0 W, so show unknown when none is valid.
		alternatorPower: root._alternatorPowerKnown ? alternatorModel.totalPower : NaN
		batteryPower: Services.system.battery.power
		batterySoc: Services.system.battery.stateOfCharge
		// Services.system.dc.power counts a missing reading as 0 W.
		dcLoadsPower: Services.system.dc.hasPower && dcSystemPowerItem.valid ? dcSystemPowerItem.value : NaN
		acLoadsPower: Services.system.load.ac.power
		inverterChargerInputPower: inverterChargerInput.power
		acOutputPower: Services.system.load.acOut.power

		// gui-v2's own words where it has them; the other titles are the view's translated defaults.
		shoreTitle: Services.acInputs.sourceToText(VenusOS.AcInputs_InputSource_Shore)
		gridTitle: CommonWords.grid
		generatorTitle: CommonWords.generator
		dcLoadsTitle: CommonWords.dc
		acLoadsTitle: CommonWords.ac
	}

	DcMeterDeviceModel {
		id: alternatorModel
		serviceTypes: ["alternator"]
	}

	VeQuickItem {
		id: dcSystemPowerItem
		uid: Services.system.serviceUid + "/Dc/System/Power"
	}

	FilteredDeviceModel {
		id: acSystemModel
		serviceTypes: ["acsystem"]
		sorting: FilteredDeviceModel.DeviceInstance
	}

	VeQuickItem {
		id: acSystemActiveInputItem
		uid: !root._veBusUid && root._acSystem ? root._acSystem.serviceUid + "/Ac/ActiveIn/ActiveInput" : ""
	}

	ObjectAcConnection {
		id: inverterChargerInput
		bindPrefix: root._veBusUid
				? camperView.camperState.inverterChargerInputPrefix(root._veBusUid, "vebus", -1)
				: camperView.camperState.inverterChargerInputPrefix(root._acSystem?.serviceUid ?? "", "acsystem",
						acSystemActiveInputItem.valid ? acSystemActiveInputItem.value : -1)
		powerKey: "P"
	}

	// One /Dc/0/Power item per alternator, to tell a 0 W total from no reading at all.
	Instantiator {
		id: alternatorPowerItems

		model: alternatorModel
		delegate: VeQuickItem {
			required property Device device
			uid: device.serviceUid + "/Dc/0/Power"
			onValidChanged: Qt.callLater(root._updateAlternators)
		}
		onObjectAdded: Qt.callLater(root._updateAlternators)
		onObjectRemoved: Qt.callLater(root._updateAlternators)
	}

	VeQuickItem {
		id: systemStateItem
		uid: Services.system.serviceUid + "/SystemState/State"
	}

	VeQuickItem {
		id: inverterChargerPowerItem
		uid: Services.system.serviceUid + "/Dc/InverterCharger/Power"
	}

	VeQuickItem {
		id: veBusLowBatteryAlarmItem
		uid: Services.system.veBus.serviceUid ? Services.system.veBus.serviceUid + "/Alarms/LowBattery" : ""
	}

	// One /State item per alternator, so that any running alternator counts as driving.
	Instantiator {
		id: alternatorStateItems

		model: alternatorModel
		delegate: VeQuickItem {
			required property Device device
			uid: device.serviceUid + "/State"
			onValueChanged: Qt.callLater(root._updateAlternators)
		}
		onObjectAdded: Qt.callLater(root._updateAlternators)
		onObjectRemoved: Qt.callLater(root._updateAlternators)
	}

	VeQuickItem {
		id: activeBatteryServiceItem
		uid: Services.system.serviceUid + "/ActiveBatteryService"
	}

	VeQuickItem {
		id: lowSocAlarmItem
		uid: {
			if (!activeBatteryServiceItem.valid || AllDevicesModel.count === 0) {
				return ""
			}
			const info = BackendConnection.portableIdInfo(activeBatteryServiceItem.value)
			const device = AllDevicesModel.findDeviceWithTypeAndInstance(info.type, parseInt(info.instance))
			return device ? device.serviceUid + "/Alarms/LowSoc" : ""
		}
	}
}
