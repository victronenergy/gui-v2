/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	readonly property bool dvccActive: dvccEnabled.value === 1 || dvccEnabled.value === VenusOS.Switch_ForcedOn

	VeQuickItem {
		id: dvccEnabled
		uid: Services.settings.serviceUid + "/Settings/Services/Bol"
	}

	VeQuickItem {
		id: bmsService
		uid: Services.system.serviceUid + "/ActiveBmsService"
	}

	VeQuickItem {
		id: availableBmsServices

		property var optionModel: defaultOptionModel

		readonly property var defaultOptionModel: [
			//% "Automatic selection"
			{ display: qsTrId("settings_dvcc_auto_selection"), value: -1 },
			//% "No BMS control"
			{ display: qsTrId("settings_dvcc_no_bms_control"), value: -255 },
		]

		uid: Services.system.serviceUid + "/AvailableBmsServices"
		onValueChanged: {
			if (value === undefined) {
				return
			}
			let options = optionModel.slice(0, defaultOptionModel.length)
			const bmses = value
			for (let i = 0; i < bmses.length; i++) {
				options.push({
					"display": bmses[i].name,
					"value": bmses[i].instance
				})
			}
			optionModel = options
		}
	}

	VeQuickItem {
		id: nrVebusDevices
		uid: Services.system.serviceUid + "/Devices/NumberOfVebusDevices"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: Services.settings.canAccess(VenusOS.User_AccessType_Installer)

				PrimaryListLabel {
					//% "<b>CAUTION:</b> Read the manual before adjusting."
					text: qsTrId("settings_dvcc_instructions")
				}
			}

			ListItemComponent {
				DvccCommonSettings {
					width: parent ? parent.width : 0
				}
			}

			ListItemComponent {
				showAccessLevel: VenusOS.User_AccessType_Service

				ListNavigation {
					//% "Charge current limits"
					text: qsTrId("settings_dvcc_charge_current_limits")
					onClicked: Global.pageManager.pushPage("/pages/settings/PageChargeCurrentLimits.qml", { title: text })
				}
			}

			ListItemComponent {
				id: limitChargeVoltage

				readonly property bool checked: maxChargeVoltage.dataItem.valid && maxChargeVoltage.dataItem.value > 0
				preferredVisible: root.dvccActive

				ListSwitch {
					//% "Limit managed battery charge voltage"
					text: qsTrId("settings_dvcc_limit_managed_battery_charge_voltage")
					checked: limitChargeVoltage.checked
					onClicked: {
						maxChargeVoltage.dataItem.setValue(maxChargeVoltage.dataItem.value === 0.0 ? 55.0 : 0.0)
					}
				}
			}

			ListItemComponent {
				id: maxChargeVoltage

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/SystemSetup/MaxChargeVoltage" }
				preferredVisible: root.dvccActive && limitChargeVoltage.checked

				ListSpinBox {
					//% "Maximum charge voltage"
					text: qsTrId("settings_dvcc_max_charge_voltage")
					dataItem: listItemComponent.dataItem
					suffix: "V"
					decimals: 1
					stepSize: 0.1
				}
			}

			ListItemComponent {
				preferredVisible: root.dvccActive

				ListSwitchForced {
					//% "SVS - Shared voltage sense"
					text: qsTrId("settings_dvcc_shared_voltage_sense")
					dataItem.uid: Services.settings.serviceUid + "/Settings/SystemSetup/SharedVoltageSense"
				}
			}

			ListItemComponent {
				id: sharedTempSense

				readonly property bool checked: dataItem.value === 1 || dataItem.value === VenusOS.Switch_ForcedOn

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/SystemSetup/SharedTemperatureSense" }
				preferredVisible: root.dvccActive

				ListSwitchForced {
					//% "STS - Shared temperature sense"
					text: qsTrId("settings_dvcc_shared_temp_sense")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: temperatureServiceSetup

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/SystemSetup/TemperatureService" }
				preferredVisible: root.dvccActive && sharedTempSense.checked

				ListRadioButtonGroup {
					id: temperatureServiceRadioButtons

					text: CommonWords.temperature_sensor
					//% "Unavailable sensor, set another"
					defaultSecondaryText: qsTrId("settings_system_unavailable_sensor")
					dataItem: listItemComponent.dataItem

					VeQuickItem {
						uid: Services.system.serviceUid + "/AvailableTemperatureServices"
						onValueChanged: {
							if (value === undefined) {
								return
							}
							const modelArray = Utils.jsonSettingsToModel(value)
							let serviceUids = []
							for (let i = 0; i < modelArray.length; ++i) {
								const serviceId = modelArray[i].value
								if (serviceId.startsWith("com.victronenergy.")) {
									const firstIndexOfSlash = serviceId.indexOf('/')
									const secondIndexOfSlash = serviceId.indexOf('/', firstIndexOfSlash + 1)
									const deviceInstanceSubstring = serviceId.substring(firstIndexOfSlash + 1, secondIndexOfSlash)
									serviceUids.push({
										optionIndex: i,
										serviceUid: BackendConnection.serviceUidFromName(serviceId.substr(0, firstIndexOfSlash), parseInt(deviceInstanceSubstring))
									})
								}
							}
							temperatureServiceRadioButtons.optionModel = modelArray
							temperatureServiceInstantiator.model = serviceUids
						}
					}

					Instantiator {
						id: temperatureServiceInstantiator

						// Start with an empty model. Without this, the model defaults to 1, and a
						// delegate is created with modelData set to the integer 0, which has no
						// 'serviceUid' property.
						model: []

						delegate: Device {
							serviceUid: modelData.serviceUid
							onNameChanged: temperatureServiceRadioButtons.optionModel[modelData.optionIndex].display = name
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: sharedTempSense.checked
						&& root.dvccActive
						&& temperatureServiceSetup.dataItem.value === "default"

				ListText {
					//% "Used sensor"
					text: qsTrId("settings_dvcc_used_sensor")
					dataItem.uid: Services.system.serviceUid + "/AutoSelectedTemperatureService"
				}
			}

			ListItemComponent {
				id: sharedCurrentSense

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/SystemSetup/BatteryCurrentSense" }
				preferredVisible: root.dvccActive

				ListSwitch {
					//% "SCS - Shared current sense"
					text: qsTrId("settings_dvcc_shared_current_sense")
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: root.dvccActive && sharedCurrentSense.dataItem.value === 1

				ListRadioButtonGroup {
					//% "SCS status"
					text: qsTrId("settings_dvcc_scs_status")
					dataItem.uid: Services.system.serviceUid + "/Control/BatteryCurrentSense"
					interactive: false

					optionModel: [
						{ display: CommonWords.disabled, value: 0 },
						//% "Disabled (external control)"
						{ display: qsTrId("settings_dvcc_scs_disabled_external_control"), value: 1 },
						//% "Disabled (no chargers)"
						{ display: qsTrId("settings_dvcc_scs_disabled_no_chargers"), value: 2 },
						//% "Disabled (no battery monitor)"
						{ display: qsTrId("settings_dvcc_scs_disabled_no_battery_monitor"), value: 3 },
						{ display: CommonWords.active_status, value: 4 },
					]
				}
			}

			ListItemComponent {
				id: controllingBmsInstance

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/SystemSetup/BmsInstance" }
				preferredVisible: root.dvccActive
						 // Only show if there are valid services published on /AvailableBmsServices or a valid active BMS service selected
						 && (availableBmsServices.optionModel.length > 2 || bmsService.valid)

				ListRadioButtonGroup {
					//% "Controlling BMS"
					text: qsTrId("settings_dvcc_controlling_bms")
					dataItem: listItemComponent.dataItem
					optionModel: availableBmsServices.optionModel

					//: Shown when BMS instance is invalid
					//% "Unavailable, set another"
					defaultSecondaryText: qsTrId("settings_dvcc_unavailable_bms")
				}
			}

			ListItemComponent {
				preferredVisible: controllingBmsInstance.preferredVisible && controllingBmsInstance.dataItem.value === -1

				ListText {
					id: bmsName

					readonly property string serviceUid: BackendConnection.serviceUidFromName(bmsService.value || "", bmsInstance.value || 0)

					//% "Auto selected"
					text: qsTrId("settings_dvcc_auto_selected")
					secondaryText: bmsService.valid
								   ? bmsCustomName.value || bmsProductName.value || ""
									 //: Indicates no option is selected
									 //% "None"
								   : qsTrId("settings_dvcc_auto_selected_none")

					VeQuickItem {
						id: bmsInstance
						uid: Services.system.serviceUid + "/ActiveBmsInstance"
					}

					VeQuickItem {
						id: bmsProductName
						uid: bmsName.serviceUid ? "%1/ProductName".arg(bmsName.serviceUid) : ""
					}

					VeQuickItem {
						id: bmsCustomName
						uid: bmsName.serviceUid ? "%1/CustomName".arg(bmsName.serviceUid) : ""
					}
				}
			}

			ListItemComponent {
				preferredVisible: root.dvccActive &&
						 nrVebusDevices.valid && nrVebusDevices.value > 1

				ListSwitch {
					//% "Control MK3-USB connected inverter/charger system"
					text: qsTrId("settings_dvcc_control_mk3_usb_inverter_charger_system")
					dataItem.uid: Services.settings.serviceUid + "/Settings/SystemSetup/DvccControlAllMultis"
					//% "Enable this setting when having a secondary MultiPlus or Quattro system powered by the same battery bank as the main inverter/charger system. When this setting is enabled, this secondary system will use the CVL and DCL parameters of the selected BMS."
					caption: qsTrId("settings_dvcc_control_mk3_usb_inverter_charger_system_caption")
				}
			}
		}
	}
}
