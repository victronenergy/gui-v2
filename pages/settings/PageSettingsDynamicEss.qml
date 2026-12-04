/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

Page {
	id: root

	readonly property bool _dessActive: dEssMode.dataItem.valid
		&& dEssMode.dataItem.value !== VenusOS.DynamicEss_Mode_Off
		&& dEssMode.dataItem.value !== VenusOS.DynamicEss_Mode_Buy
		&& dEssMode.dataItem.value !== VenusOS.DynamicEss_Mode_Sell
	readonly property bool _targetSocInUse: targetSoc.valid && targetSoc.value > 0

	VeQuickItem {
		id: targetSoc
		uid: Services.system.serviceUid + "/DynamicEss/TargetSoc"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				id: dEssMode

				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/DynamicEss/Mode" }

				ListRadioButtonGroup {

					readonly property bool vrmPortalNotFull: vrmPortal.valid && vrmPortal.value !== VenusOS.Vrm_PortalMode_Full
						&& dataItem.value !== VenusOS.DynamicEss_Mode_NodeRed

					text: CommonWords.mode
					dataItem: listItemComponent.dataItem
					interactive: opportunityLoads.value !== 1
					//% "Dynamic ESS cannot be enabled while Opportunity Loads is enabled. Disable Opportunity Loads first."
					caption: !interactive ? qsTrId("settings_ess_disable_ol_first")
							//% "Dynamic ESS receives its schedule from VRM, which needs VRM Portal access set to Full. Change it in Settings > VRM."
							: vrmPortalNotFull ? qsTrId("settings_ess_dess_vrm_portal_not_full")
							//% "Dynamic ESS has not been set up yet. Set it up on the VRM Portal first."
							: !(batteryCapacity.value > 0) ? qsTrId("settings_ess_dess_setup_in_vrm")
							: ""
					optionModel: {
						let options = [
							{ display: CommonWords.off, value: VenusOS.DynamicEss_Mode_Off },
							{ display: CommonWords.auto, value: VenusOS.DynamicEss_Mode_Auto }
						]
						if (nodeRedMode.value > 0 || dataItem.value === VenusOS.DynamicEss_Mode_NodeRed) {
							options.push({ display: qsTrId("settings_large_node_red"), value: VenusOS.DynamicEss_Mode_NodeRed })
						}
						return options
					}
					currentIndex: {
						const value = dataItem.value === VenusOS.DynamicEss_Mode_Buy || dataItem.value === VenusOS.DynamicEss_Mode_Sell
							? VenusOS.DynamicEss_Mode_Off
							: dataItem.value
						return optionModel.findIndex(option => option.value === value)
					}

					VeQuickItem {
						id: opportunityLoads
						uid: BackendConnection.serviceUidForType("platform") + "/Services/OpportunityLoads/Mode"
					}

					VeQuickItem {
						id: batteryCapacity
						uid: Services.settings.serviceUid + "/Settings/DynamicEss/BatteryCapacity"
					}

					VeQuickItem {
						id: vrmPortal
						uid: Services.settings.serviceUid + "/Settings/Network/VrmPortal"
					}

					VeQuickItem {
						id: nodeRedMode
						uid: Services.platform.serviceUid + "/Services/NodeRed/Mode"
					}
				}
			}

			ListItemComponent {
				preferredVisible: root._dessActive

				ListTextStatus {
					id: dessStatus
					readonly property real scheduleAge: windowSlot.valid && windowSlot.value >= 0
							&& lastScheduledStart.valid && lastScheduledEnd.valid
						? windowSlot.value * (lastScheduledEnd.value - lastScheduledStart.value)
						: 0
					readonly property bool scheduleOutdated: dEssMode.dataItem.value === VenusOS.DynamicEss_Mode_Auto
						&& scheduleAge >= 90 * 60

					text: CommonWords.status
					dataItem.uid: Services.system.serviceUid + "/DynamicEss/ReactiveStrategy"
					secondaryText: dataItem.valid ? VenusOS.dynamicEss_reactiveStrategyToText(dataItem.value) : CommonWords.inactive_status
					alarmStatus: scheduleOutdated ? VenusOS.Alarm_Level_Warning : -1
					contentItem: GridLayout {
						columnSpacing: dessStatus.spacing
						rowSpacing: 0
						columns: 2

						ListItemLabelLayout {
							primaryText: dessStatus.text
							primaryLabel.font: dessStatus.font
							secondaryText: dessStatus.secondaryText
						}

						AlarmIcon {
							alarmStatus: dessStatus.alarmStatus
						}

						CaptionLabel {
							text: dessStatus.scheduleOutdated
									//: %1 = how long ago, e.g. "2h 0m"
									//% "The schedule from VRM has not been updated for at least %1. Dynamic ESS keeps following the last schedule it received."
									? qsTrId("settings_ess_dess_schedule_not_updated").arg(Utils.secondsToString(dessStatus.scheduleAge, false))
									: ""
							Layout.fillWidth: true
							Layout.columnSpan: parent.columns
						}
					}

					VeQuickItem {
						id: windowSlot
						uid: Services.system.serviceUid + "/DynamicEss/WindowSlot"
					}

					VeQuickItem {
						id: lastScheduledStart
						uid: Services.system.serviceUid + "/DynamicEss/LastScheduledStart"
					}

					VeQuickItem {
						id: lastScheduledEnd
						uid: Services.system.serviceUid + "/DynamicEss/LastScheduledEnd"
					}
				}
			}

			ListItemComponent {
				readonly property bool hasError: dataItem.valid && dataItem.value !== VenusOS.DynamicEss_ErrorCode_NoError

				dataItem: VeQuickItem { uid: Services.system.serviceUid + "/DynamicEss/ErrorCode" }
				preferredVisible: root._dessActive && hasError
						&& dataItem.value !== VenusOS.DynamicEss_ErrorCode_BatteryCapacityUnset

				ListDynamicEssError {
					dataItem: listItemComponent.dataItem
					dessMode: dEssMode.dataItem.value ?? VenusOS.DynamicEss_Mode_Auto
				}
			}

			ListItemComponent {
				preferredVisible: root._dessActive

				ListQuantity {
					text: CommonWords.state_of_charge
					value: Services.system.battery.stateOfCharge
					unit: VenusOS.Units_Percentage
				}
			}

			ListItemComponent {
				preferredVisible: root._dessActive && root._targetSocInUse

				ListQuantity {
					//% "Target SOC"
					text: qsTrId("settings_ess_target_soc")
					value: targetSoc.value
					unit: VenusOS.Units_Percentage
				}
			}

			ListItemComponent {
				SettingsListHeader {
					text: CommonWords.settings
				}
			}

			ListItemComponent {
				PrimaryListLabel {
					//% "Most of the Dynamic ESS configuration, such as the price formulas, is done on the VRM Portal. This needs a VRM user with Full control or Technician access to the installation."
					text: qsTrId("settings_ess_dess_configured_in_vrm")
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/DynamicEss/BatteryCapacity" }
				preferredVisible: dataItem.valid

				ListSpinBox {
					//% "Battery capacity"
					text: qsTrId("settings_ess_dess_battery_capacity")
					dataItem: listItemComponent.dataItem
					suffix: Units.defaultUnitString(VenusOS.Units_Energy_KiloWattHour)
					decimals: 1
					stepSize: 0.1
				}
			}
		}
	}
}
