/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	function resetAcInputCurrents() {
		acInput1MinCurrent.setValue(0)
		acInput1MaxCurrent.setValue(0)
		acInput2MinCurrent.setValue(0)
		acInput2MaxCurrent.setValue(0)
	}

	VeQuickItem {
		id: acInput1MinCurrent
		uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/In/0/Current/Min"
	}
	VeQuickItem {
		id: acInput1MaxCurrent
		uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/In/0/Current/Max"
	}
	VeQuickItem {
		id: acInput2MinCurrent
		uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/In/1/Current/Min"
	}
	VeQuickItem {
		id: acInput2MaxCurrent
		uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/In/1/Current/Max"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListSwitch {
					//: Whether to adjust the min/max values in the range dynamically, based on the lowest and highest values observed on the system.
					//% "Auto-ranging"
					text: qsTrId("settings_minmax_autorange")
					dataItem.uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/AutoMax"
					writeAccessLevel: VenusOS.User_AccessType_User
					//% "Adjust the minima and maxima of gauges and graphs automatically, based on past values."
					caption: qsTrId("settings_minmax_autorange_adjust_desc")
				}
			}

			ListItemComponent {
				ListButton {
					//% "Reset all range values to zero"
					text: qsTrId("settings_minmax_reset")
					secondaryText: CommonWords.reset
					writeAccessLevel: VenusOS.User_AccessType_User
					onClicked: Global.dialogLayer.open(confirmResetDialog)

					Component {
						id: confirmResetDialog

						ModalWarningDialog {
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							//% "Reset range values"
							title: qsTrId("settings_minmax_reset_range_values")
							//% "Are you sure that you want to reset all the values to zero?"
							description: qsTrId("settings_minmax_reset_are_you_sure")

							onAccepted: {
								root.resetAcInputCurrents()
								dcInMaxPower.dataItem.setValue(0)
								acIn1MaxOutCurrent.dataItem.setValue(0)
								acIn2MaxOutCurrent.dataItem.setValue(0)
								noAcInMaxOutCurrent.dataItem.setValue(0)
								dcOutMaxPower.dataItem.setValue(0)
								pvMaxPower.dataItem.setValue(0)
								motorDriveMaxPower.dataItem.setValue(0)
								maxSpeed.dataItem.setValue(0)
								motorDriveMaxRpm.dataItem.setValue(0)
							}
						}
					}
				}
			}

			ListItemComponent {
				SettingsColumn {
					width: parent ? parent.width : 0

					Repeater {
						model: 2
						delegate: SettingsColumn {
							required property int index

							width: parent ? parent.width : 0

							SettingsListHeader {
								text: {
									const inputInfo = index === 0 ? Services.acInputs.input1Info : Services.acInputs.input2Info
									if (inputInfo.source === VenusOS.AcInputs_InputSource_NotAvailable) {
										//: %1 = 'AC input 1' or 'AC input 2'
										//% "%1 (not available)"
										return qsTrId("settings_minmax_ac_in_not_available").arg(CommonWords.acInputFromIndex(index))
									}
									//: %1 = 'AC input 1' or 'AC input 2', %2 = name of connected input (e.g. Grid, Shore)
									//% "%1 (%2)"
									return qsTrId("settings_minmax_ac_in_header_with_source")
											.arg(CommonWords.acInputFromIndex(index))
											.arg(Services.acInputs.sourceToText(inputInfo.source))
								}
							}

							ListQuantityField {
								text: CommonWords.minimum_current
								dataItem: index === 0 ? acInput1MinCurrent : acInput2MinCurrent
								writeAccessLevel: VenusOS.User_AccessType_User
								unit: VenusOS.Units_Amp
							}
							ListQuantityField {
								text: CommonWords.maximum_current
								dataItem: index === 0 ? acInput1MaxCurrent : acInput2MaxCurrent
								writeAccessLevel: VenusOS.User_AccessType_User
								unit: VenusOS.Units_Amp
							}
						}
					}
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "DC input"
					text: qsTrId("settings_minmax_dc_input")
				}
			}

			ListItemComponent {
				id: dcInMaxPower
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Dc/Input/Power/Max" }

				ListQuantityField {
					text: CommonWords.maximum_power
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Watt
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "AC output"
					text: qsTrId("settings_minmax_acout_max_power")
				}
			}

			ListItemComponent {
				id: acIn1MaxOutCurrent
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/AcIn1/Consumption/Current/Max" }

				ListQuantityField {
					//% "Maximum current: AC in 1 connected"
					text: qsTrId("settings_minmax_acout_max_acin1")
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Amp
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: acIn2MaxOutCurrent
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/AcIn2/Consumption/Current/Max" }

				ListQuantityField {
					//% "Maximum current: AC in 2 connected"
					text: qsTrId("settings_minmax_acout_max_acin2")
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Amp
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: noAcInMaxOutCurrent
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Ac/NoAcIn/Consumption/Current/Max" }

				ListQuantityField {
					//% "Maximum current: no AC inputs"
					text: qsTrId("settings_minmax_acout_max")
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Amp
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "DC output"
					text: qsTrId("settings_minmax_dc_out")
				}
			}

			ListItemComponent {
				id: dcOutMaxPower
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Dc/System/Power/Max" }

				ListQuantityField {
					text: CommonWords.maximum_power
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Watt
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				SettingsListHeader {
					text: CommonWords.solar
				}
			}

			ListItemComponent {
				id: pvMaxPower
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Pv/Power/Max" }

				ListQuantityField {
					text: CommonWords.maximum_power
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Watt
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				SettingsListHeader {
					//% "Boat page"
					text: qsTrId("settings_minmax_boat_page")
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/ElectricPropulsionUI/CenterGauge/Type" } // TBC
				preferredVisible: dataItem.valid

				ListRadioButtonGroup {
					//% "Gauge display"
					text: qsTrId("settings_minmax_gauge_display")
					writeAccessLevel: VenusOS.User_AccessType_User
					dataItem: listItemComponent.dataItem
					optionModel: [
						//% "Speed"
						{ display: qsTrId("settings_minmax_speed"), value: 0 },
						{ display: CommonWords.time_to_go, value: 1 }
					]
				}
			}

			ListItemComponent {
				id: motorDriveMaxPower
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/MotorDrive/Power/Max" }

				ListQuantityField {
					text: CommonWords.maximum_power
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: VenusOS.Units_Watt
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: maxSpeed
				dataItem: VeQuickItem {
					uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/Speed/Max"
					sourceUnit: Units.unitToVeUnit(VenusOS.Units_Speed_MetresPerSecond)
					displayUnit: Units.unitToVeUnit(Services.settings.speedUnit)
				}

				ListQuantityField {
					//% "Max speed"
					text: qsTrId("settings_minmax_max_speed")
					writeAccessLevel: VenusOS.User_AccessType_User
					unit: Services.settings.speedUnit
					decimals: 0
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				id: motorDriveMaxRpm
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui/Gauges/MotorDrive/RPM/Max" }

				ListQuantityField {
					//% "Max RPM"
					text: qsTrId("settings_minmax_max_rpm")
					unit: VenusOS.Units_RevolutionsPerMinute
					writeAccessLevel: VenusOS.User_AccessType_User
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}
}
