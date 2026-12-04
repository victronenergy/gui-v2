/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property bool _valid: systemType.value === "ESS" || systemType.value === "Hub-4"

	//% "Self-consumption"
	readonly property string _selfConsumptionText: qsTrId("settings_ess_battery_life_self_consumption")

	Component {
		id: noEssHeader

		PrimaryListLabel {
			//% "No ESS Assistant found"
			text: qsTrId("settings_ess_no_ess_assistant")
		}
	}

	Component {
		id: hasAcSystem

		PrimaryListLabel {
			//% "For Multi-RS and HS19 devices, ESS settings are available on the RS system product page."
			text: qsTrId("settings_ess_rs_information")
		}
	}

	ListItemComponentModel {
		id: essSettings

		ListItemComponent {
			ListRadioButtonGroup {
				text: CommonWords.mode
				optionModel: Services.settings.ess.stateModel
				currentIndex: {
					for (let i = 0; i < optionModel.length; ++i) {
						if (optionModel[i].value === Services.settings.ess.state) {
							return i
						}
					}
					return -1
				}
				onOptionClicked: function(index) {
					Services.settings.ess.setState(optionModel[index].value)
				}
			}
		}

		ListItemComponent {
			id: withoutGridMeter

			dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/RunWithoutGridMeter" }
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled

			ListRadioButtonGroup {
				//% "Grid metering"
				text: qsTrId("settings_ess_grid_metering")
				dataItem: listItemComponent.dataItem
				optionModel: [
					//% "External meter"
					{ display: qsTrId("settings_ess_external_meter"), value: 0 },
					//% "Inverter/charger"
					{ display: qsTrId("settings_ess_inverter_charger"), value: 1 },
				]
			}
		}

		ListItemComponent {
			preferredVisible: withoutGridMeter.dataItem.value === 0
					&& essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled

			ListRadioButtonGroup {
				//% "Grid meter required"
				text: qsTrId("settings_ess_grid_meter_required")
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/GridMeterRequired" }
				optionModel: [
					{
						display: CommonWords.yes,
						value: 1,
						//% "A grid meter must be present for ESS operation. If not available, the system will switch to pass-through."
						caption: qsTrId("settings_ess_grid_meter_required_caption")
					},
					{
						display: CommonWords.no,
						value: 0,
						//% "The system will use a grid meter when present, but fall back to internal measurements if the connection to the grid meter is lost."
						caption: qsTrId("settings_ess_grid_meter_optional_caption")
					},
				]
			}
		}

		ListItemComponent {
			ListRadioButtonGroup {
				//% "Self-consumption from battery"
				text: qsTrId("settings_ess_self_consumption_battery")
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/BatteryUse" }
				optionModel: [
					//% "All system loads"
					{ display: qsTrId("settings_ess_all_system_loads"), value: 0 },
					//% "Only critical loads"
					{ display: qsTrId("settings_ess_only_critical_loads"), value: 1 },
				]

				// Set preferredVisible here, not in the ListItemComponent, otherwise an option
				// selection may cause the ListRadioButtonGroup itself to be destroyed if
				// preferredVisible becomes false.
				preferredVisible: withoutGridMeter.dataItem.value === 0 && (hasAcOutSystemItem.value === 1 || dataItem.value === 1)
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
				 && batteryLifeState.dataItem.value !== VenusOS.Ess_BatteryLifeState_KeepCharged

			ListRadioButtonGroup {
				//% "Multiphase regulation"
				text: qsTrId("settings_ess_multiphase_regulation")
				dataItem: essMode
				defaultSecondaryText: ""
				optionModel: [
					//% "Total of all phases"
					{ display: qsTrId("settings_ess_phase_compensation"), value: VenusOS.Ess_Hub4ModeState_PhaseCompensation },
					//% "Individual phase"
					{ display: qsTrId("settings_ess_individual_phase"), value: VenusOS.Ess_Hub4ModeState_PhaseSplit },
				]
				onOptionClicked: function(index) {
					const newValue = optionModel[index].value
					if (newValue === VenusOS.Ess_Hub4ModeState_PhaseSplit) {
						//% "Each phase is regulated to individually achieve the grid setpoint (system efficiency is decreased).\n\nCAUTION: use only if required by the utility provider."
						Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_ess_multiphase_split_notif"))
					} else if (newValue === VenusOS.Ess_Hub4ModeState_PhaseCompensation ) {
						//% "The total of all phases is intelligently regulated to achieve the grid setpoint (system efficiency is optimised).\n\nUse unless prohibited by the utility provider."
						Global.showToastNotification(VenusOS.Notification_Info, qsTrId("settings_ess_multiphase_total_notif"))
					}
				}
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& batteryLifeState.dataItem.value !== VenusOS.Ess_BatteryLifeState_KeepCharged

			ListButton {
				//% "Minimum SOC (unless grid fails)"
				text: qsTrId("settings_ess_min_soc")
				secondaryText: Services.settings.ess.minimumStateOfCharge + "%"
				onClicked: Global.dialogLayer.open(minSocDialogComponent)

				Component {
					id: minSocDialogComponent

					ESSMinimumSOCDialog {
						minimumStateOfCharge: Services.settings.ess.minimumStateOfCharge
						onAccepted: Services.settings.ess.setMinimumStateOfCharge(minimumStateOfCharge)
					}
				}
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& Services.settings.ess.isBatteryLifeActive(batteryLifeState.dataItem.value)

			ListQuantity {
				//% "Active SOC limit"
				text: qsTrId("settings_ess_active_soc_limit")
				value: Math.max(Services.settings.ess.minimumStateOfCharge || 0, socLimit.value || 0)
				unit: VenusOS.Units_Percentage
			}
		}

		ListItemComponent {
			id: batteryLifeState

			dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/BatteryLife/State" }
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& Services.settings.ess.isBatteryLifeActive(batteryLifeState.dataItem.value)

			ListRadioButtonGroup {
				//% "BatteryLife state"
				text: qsTrId("settings_ess_batteryLife_state")
				dataItem: listItemComponent.dataItem
				interactive: false
				optionModel: [
					// Values below taken from MaintenanceState enum in dbus-cgwacs
					{ display: root._selfConsumptionText, value: 2 },
					{ display: root._selfConsumptionText, value: 3 },
					{ display: root._selfConsumptionText, value: 4 },
					//% "Discharge disabled"
					{ display: qsTrId("settings_ess_battery_life_discharge_disabled"), value: 5 },
					//% "Slow charge"
					{ display: qsTrId("settings_ess_battery_life_slow_charge"), value: 6 },
					//% "Sustain"
					{ display: qsTrId("settings_ess_battery_life_sustain"), value: 7 },
					//% "Recharge"
					{ display: qsTrId("settings_ess_battery_life_recharge"), value: 8 },
				]
			}
		}

		ListItemComponent {
			id: maxChargePowerSwitch

			readonly property bool checked: maxChargePower.dataItem.value >= 0

			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& !(maxChargeCurrentControl.valid && maxChargeCurrentControl.value)

			ListSwitch {
				//% "Limit charge power"
				text: qsTrId("settings_ess_limit_charge_power")
				checked: maxChargePowerSwitch.checked
				onClicked: {
					if (maxChargePower.dataItem.value < 0) {
						maxChargePower.dataItem.setValue(1000)
					} else if (maxChargePower.dataItem.value >= 0) {
						maxChargePower.dataItem.setValue(-1)
					}
				}
			}
		}

		ListItemComponent {
			id: maxChargePower

			dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/MaxChargePower" }
			preferredVisible: maxChargePowerSwitch.effectiveVisible && maxChargePowerSwitch.checked

			ListSpinBox {
				//% "Maximum charge power"
				text: qsTrId("settings_ess_max_charge_power")
				dataItem: listItemComponent.dataItem
				suffix: Units.defaultUnitString(VenusOS.Units_Watt)
				from: 0
				to: 200000
				stepSize: 50
			}
		}

		ListItemComponent {
			id: maxInverterPowerSwitch

			readonly property bool checked: maxDischargePower.dataItem.value >= 0

			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& batteryLifeState.dataItem.value !== VenusOS.Ess_BatteryLifeState_KeepCharged

			ListSwitch {
				//% "Limit inverter power"
				text: qsTrId("settings_ess_limit_inverter_power")
				checked: maxInverterPowerSwitch.checked

				onClicked: {
					if (maxDischargePower.dataItem.value < 0) {
						maxDischargePower.dataItem.setValue(1000)
					} else if (maxDischargePower.dataItem.value >= 0) {
						maxDischargePower.dataItem.setValue(-1)
					}
				}
			}
		}

		ListItemComponent {
			id: maxDischargePower

			dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/MaxDischargePower" }
			preferredVisible: maxInverterPowerSwitch.effectiveVisible && maxInverterPowerSwitch.checked

			ListSpinBox {
				//% "Maximum inverter power"
				text: qsTrId("settings_ess_max_inverter_power")
				dataItem: listItemComponent.dataItem
				suffix: Units.defaultUnitString(VenusOS.Units_Watt)
				from: 0
				to: 300000
				stepSize: 50
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled

			ListSpinBox {
				//% "Grid setpoint"
				text: qsTrId("settings_ess_grid_setpoint")
				dataItem.uid: Services.settings.serviceUid + "/Settings/CGwacs/AcPowerSetPoint"
				suffix: Units.defaultUnitString(VenusOS.Units_Watt)
				stepSize: 10
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled

			ListNavigation {
				//% "Grid feed-in"
				text: qsTrId("settings_ess_grid_feed_in")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/PageSettingsHub4Feedin.qml",
						{ title: text, hub4Mode: Qt.binding(function() { return essMode.value }) })
				}
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled

			ListNavigation {
				//% "Peak shaving"
				text: qsTrId("settings_ess_peak_shaving")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/PageSettingsHub4Peakshaving.qml", { title: text })
				}
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& batteryLifeState.dataItem.value !== VenusOS.Ess_BatteryLifeState_KeepCharged

			ListNavigation {
				//% "Scheduled charge levels"
				text: qsTrId("settings_ess_scheduled_charge_levels")
				secondaryText: scheduleSoc.valid
						  //% "Active (%1)"
						? qsTrId("settings_ess_active").arg(scheduleSoc.text)
						  //% "Inactive"
						: qsTrId("settings_ess_inactive")
				onClicked: {
					Global.pageManager.pushPage(scheduledChargeComponent, { title: text })
				}

				VeQuickItem {
					id: scheduleSoc
					uid: Services.system.serviceUid + "/Control/ScheduledSoc"
				}

				Component {
					id: scheduledChargeComponent

					Page {
						GradientListView {
							model: 5
							delegate: ListChargeSchedule {
								scheduleNumber: modelData
							}
						}
					}
				}
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& batteryLifeState.dataItem.value !== VenusOS.Ess_BatteryLifeState_KeepCharged

			ListNavigation {
				//% "Dynamic ESS"
				text: qsTrId("settings_ess_dynamic")
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/PageSettingsDynamicEss.qml", { title: text })
				}
			}
		}

		ListItemComponent {
			preferredVisible: essMode.value !== VenusOS.Ess_Hub4ModeState_Disabled
					&& Services.settings.canAccess(VenusOS.User_AccessType_Service)

			ListNavigation {
				text: CommonWords.debug
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/PageHub4Debug.qml")
				}
			}
		}

		ListItemComponent {
			preferredVisible: maxChargePowerPercentage.preferredVisible || maxDischargePowerPercentage.preferredVisible

			SettingsListHeader {
				//% "Deprecated settings"
				text: qsTrId("settings_ess_deprecated")
			}
		}

		ListItemComponent {
			id: maxChargePowerPercentage

			dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/MaxChargePercentage" }
			preferredVisible: dataItem.value < 100.0

			ListSpinBox {
				//% "Battery charge limit (% of CCL)"
				text: qsTrId("settings_ess_max_charge_percentage")
				dataItem: listItemComponent.dataItem
				suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
				from: 0
				to: 100
			}
		}

		ListItemComponent {
			id: maxDischargePowerPercentage

			dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/CGwacs/MaxDischargePercentage" }
			preferredVisible: dataItem.value < 100.0

			ListSpinBox {
				//% "Battery discharge limit (% of DCL)"
				text: qsTrId("settings_ess_max_discharge_percentage")
				dataItem: listItemComponent.dataItem
				suffix: Units.defaultUnitString(VenusOS.Units_Percentage)
				from: 0
				to: 100
			}
		}
	}

	FilteredDeviceModel {
		id: acSystemDevices
		serviceTypes: ["acsystem"]
	}

	GradientListView {
		header: root._valid ? null : (acSystemDevices.count > 0 ? hasAcSystem : noEssHeader)
		model: root._valid ? essSettings : null
	}

	VeQuickItem {
		id: systemType
		uid: Services.system.serviceUid + "/SystemType"
	}

	VeQuickItem {
		id: essMode
		uid: Services.settings.serviceUid + "/Settings/CGwacs/Hub4Mode"
	}

	VeQuickItem {
		id: socLimit
		uid: Services.settings.serviceUid + "/Settings/CGwacs/BatteryLife/SocLimit"
	}

	VeQuickItem {
		id: maxChargeCurrentControl
		uid: Services.system.serviceUid + "/Control/MaxChargeCurrent"
	}

	VeQuickItem {
		id: hasAcOutSystemItem
		uid: Services.settings.serviceUid + "/Settings/SystemSetup/HasAcOutSystem"
	}
}
