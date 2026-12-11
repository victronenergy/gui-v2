/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string outputUid

	readonly property bool _writeable: !(settingsAdjustable.valid && settingsAdjustable.value === 0)

	SwitchableOutput {
		id: switchableOutput
		uid: root.outputUid
	}

	// For Aurelia products, some settings are not visible at the user-access level. For now, hard
	// code this configuration in gui-v2, but later on we will generalise this to configure the
	// setting visibility in the backend data values instead. See #2941.
	VeQuickItem {
		id: productId

		readonly property bool isAurelia: valid && (value === ProductInfo.ProductId_Dcdb_Aurelia)

		uid: switchableOutput.serviceUid + "/ProductId"
	}

	VeQuickItem {
		id: circuit
		uid: switchableOutput.uid + "/Settings/Circuit"
	}

	VeQuickItem {
		id: startupDimLevel
		uid: switchableOutput.uid + "/Settings/StartupDimming"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListIOChannelNameField {
					dataItem.uid: switchableOutput.uid + "/Settings/CustomName"
					interactive: _writeable
				}
			}

			ListItemComponent {
				ListIOChannelGroupField {
					dataItem.uid: switchableOutput.uid + "/Settings/Group"
					interactive: _writeable
				}
			}

			ListItemComponent {
				preferredVisible: circuit.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListNavigation {
					//% "Circuit"
					text: qsTrId("page_switchable_output_circuit")
					secondaryText: (circuit.valid && circuit.value >= 0) ? circuit.value : CommonWords.disabled
					interactive: _writeable
					onClicked: Global.pageManager.pushPage(circuitComponent, { title: text })

					Component {
						id: circuitComponent
						Page {
							GradientListView {
								model: ListItemComponentModel {
									ListItemComponent {
										PrimaryListLabel {
											//% "All outputs in a circuit are controlled by the inputs in that same circuit."
											text: qsTrId("page_switchable_output_enable_circuit_description")
										}
									}

									ListItemComponent {
										preferredVisible: circuit.valid

										ListSwitch {
											//% "Enable circuit"
											text: qsTrId("page_switchable_output_enable_circuit")
											checked: circuit.value >= 0
											interactive: _writeable
											onClicked: {
												circuit.setValue(checked ? -1 : -2)
											}
										}
									}

									ListItemComponent {
										preferredVisible: circuit.valid && circuit.value >= 0

										ListSpinBox {
											//% "Circuit number"
											text: qsTrId("page_switchable_output_circuit_number")
											dataItem: circuit
											from: 0
											to: 100
											decimals: 0
										}
									}
								}
							}
						}
					}
				}
			}

			ListItemComponent {
				id: switchMode
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/SwitchMode" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Switch mode"
					text: qsTrId("page_switchable_output_switch_mode")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					optionModel: [
						//% "Disabled"
						{ display: qsTrId("page_switchable_output_switch_mode_disabled"), value: VenusOS.SwitchableOutput_SwitchMode_Disabled },
						//% "Permanent on"
						{ display: qsTrId("page_switchable_output_switch_mode_linear"), value: VenusOS.SwitchableOutput_SwitchMode_PermanentOn },
						//% "Switching"
						{ display: qsTrId("page_switchable_output_switch_mode_optical"), value: VenusOS.SwitchableOutput_SwitchMode_Switching }
					]
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/DimMode" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Dim mode"
					text: qsTrId("page_switchable_output_dim_mode")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					optionModel: [
						//% "Dimming disabled"
						{ display: qsTrId("page_switchable_output_dim_mode_disabled"), value: 0 },
						//% "Linear"
						{ display: qsTrId("page_switchable_output_dim_mode_linear"), value: 1 },
						//% "Optical curve"
						{ display: qsTrId("page_switchable_output_dim_mode_optical"), value: 2 }
					]
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/FuseDetection" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Fuse detection mode"
					text: qsTrId("page_switchable_output_fuse_detection_mode")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					optionModel: [
						{ display: CommonWords.disabled, value: 0 },
						{ display: CommonWords.enabled, value: 1 },
						{
							//% "Only when the output is off"
							display: qsTrId("page_switchable_output_fuse_detection_mode_only_when_off"),
							value: 2,
							readOnly: switchMode.dataItem.value === VenusOS.SwitchableOutput_SwitchMode_PermanentOn
						}
					]
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/FuseRating" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListSpinBox {
					//% "Fuse rating"
					text:  qsTrId("page_switchable_output_fuse_rating")
					decimals: 0 // backend does not allow for decimal precision
					suffix: Units.defaultUnitString(VenusOS.Units_Amp)
					dataItem: listItemComponent.dataItem
					interactive: _writeable
				}
			}

			ListItemComponent {
				ListIOChannelTypeRadioButtonGroup {
					ioChannel: switchableOutput
					interactive: hasSelectableType && _writeable
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/Function" }
				preferredVisible: dataItem.valid
						&& (switchableOutput.validFunctions !== (1 << VenusOS.SwitchableOutput_Function_Manual))
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Function"
					text: qsTrId("page_switchable_output_function")
					dataItem: listItemComponent.dataItem
					secondaryTextColor: switchableOutput.hasValidFunction ? Theme.color_font_secondary : Theme.color_critical
					optionModel: {
						let options = []
						for (let i = 0; i <= VenusOS.SwitchableOutput_Function_MaxSupportedType; i++) {
							if (switchableOutput.validFunctions & (1 << i)) {
								options.push({ display: VenusOS.switchableOutput_functionToText(i), value: i })
							}
						}
						return options
					}
					interactive: _writeable && (optionModel.length > 1 || !switchableOutput.hasValidFunction)

					// Set the fallback text explicitly, in case the output Function is not supported by its
					// ValidFunctions, which means the current Function is not one of the listed options and
					// thus cannot be displayed by ListRadioButtonGroup.
					defaultSecondaryText: VenusOS.switchableOutput_functionToText(switchableOutput.function)
				}
			}

			ListItemComponent {
				ListIOChannelShowDetails {
					capabilitiesUid: switchableOutput.serviceUid + "/SwitchableOutput/Capabilities"
					showUiUid: switchableOutput.uid + "/Settings/ShowUIControl"
					interactive: _writeable
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Voltage" }
				preferredVisible: dataItem.valid

				ListQuantity {
					text: CommonWords.voltage
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					unit: VenusOS.Units_Volt_DC
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Current" }
				preferredVisible: dataItem.valid

				ListQuantity {
					text: CommonWords.current_amps
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					unit: VenusOS.Units_Amp
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/StartupState" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Startup switch state"
					text: qsTrId("page_switchable_output_startup_state")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					optionModel: [
						{ display: CommonWords.off, value: 0 },
						{ display: CommonWords.on, value: 1 },
						//% "Restore from memory"
						{ display: qsTrId("page_switchable_output_startup_state_restore_from_memory"), value: -1 }
					]
				}
			}

			ListItemComponent {
				preferredVisible: startupDimLevel.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListNavigation {
					//% "Startup dim level"
					text: qsTrId("page_switchable_output_startup_dim_level")
					secondaryText: startupDimLevel.valid ? startupDimLevel.value === -1 ? qsTrId("page_switchable_output_startup_state_restore_from_memory") : startupDimLevel.value + "%" : ""
					interactive: _writeable
					onClicked: Global.pageManager.pushPage(dimStartupStateComponent, { title: text })

					Component {
						id: dimStartupStateComponent
						Page {
							GradientListView {
								model: ListItemComponentModel {
									ListItemComponent {
										ListSwitch {
											//% "Restore dim level from memory"
											text: qsTrId("page_switchable_output_restore_dim_level")
											checked: startupDimLevel.value === -1
											interactive: _writeable
											onClicked: {
												startupDimLevel.setValue(checked ? -2 : -1)
											}
										}
									}

									ListItemComponent {
										preferredVisible: startupDimLevel.valid && startupDimLevel.value >= 0

										ListSpinBox {
											//% "Startup dim level"
											text: qsTrId("settings_dvcc_startup_dim_level")
											dataItem: startupDimLevel
											from: 0
											to: 100
											suffix: "%"
											decimals: 0
										}
									}
								}
							}
						}
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/Polarity" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListRadioButtonGroup {
					//% "Polarity"
					text: qsTrId("page_switchable_output_polarity")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					optionModel: [
						//% "Normal"
						{ display: qsTrId("page_switchable_output_polarity_normal"), value: 0 },
						//% "Inverted"
						{ display: qsTrId("page_switchable_output_polarity_inverted"), value: 1 }
					]
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/OutputLimitMin" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListSpinBox {
					//% "Output limit min"
					text: qsTrId("settings_dvcc_output_limit_min")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					from: 0
					to: 100
					decimals: 2
					suffix: "%"
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: switchableOutput.uid + "/Settings/OutputLimitMax" }
				preferredVisible: dataItem.valid
				showAccessLevel: productId.isAurelia ? VenusOS.User_AccessType_Installer : VenusOS.User_AccessType_User

				ListSpinBox {
					//% "Output limit max"
					text: qsTrId("settings_dvcc_output_limit_max")
					dataItem: listItemComponent.dataItem
					interactive: _writeable
					from: 0
					to: 100
					decimals: 2
					suffix: "%"
				}
			}

			ListItemComponent {
				ListOpportunityLoadsNavigation {
					preferredVisible: dataItem.valid
							&& switchableOutput.function === VenusOS.SwitchableOutput_Function_OpportunityLoad
				}
			}
		}
	}

	VeQuickItem {
		id: settingsAdjustable
		uid: switchableOutput.uid + "/Settings/Adjustable"
	}
}
