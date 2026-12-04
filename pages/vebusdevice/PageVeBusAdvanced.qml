/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQml
import Victron.VenusOS

Page {
	id: root

	required property string bindPrefix
	readonly property bool isMulti: numberOfAcInputs.valid && numberOfAcInputs.value > 0
	property bool startManualEq: false
	readonly property bool isEssOrHub4: systemType.value === "ESS" || systemType.value === 'Hub-4'
	property int forceEqCmd: 1

	VeQuickItem {
		id: numberOfAcInputs
		uid: root.bindPrefix + "/Ac/NumberOfAcInputs"
	}

	VeQuickItem {
		id: systemType
		uid: Services.system.serviceUid + "/SystemType"
	}

	VeQuickItem {
		id: setChargerState
		uid: root.bindPrefix + "/VebusSetChargeState"
	}

	VeQuickItem {
		id: vebusSubState
		uid: root.bindPrefix + "/VebusChargeState"
		onValueChanged: {
			if (value === VenusOS.VeBusDevice_ChargeState_Equalize) {
				startManualEq = false
			}
		}
	}

	VeQuickItem {
		id: redetectSystem
		uid: root.bindPrefix + "/RedetectSystem"
	}

	VeQuickItem {
		id: systemReset
		uid: root.bindPrefix + "/SystemReset"
	}

	VeQuickItem {
		id: firmwareVersion
		uid: root.bindPrefix + "/FirmwareVersion"
	}

	VeQuickItem {
		id: numberOfMultis
		uid: root.bindPrefix + "/Devices/NumberOfMultis"
	}

	VeQuickItem {
		id: masterHasNetworkQuality
		uid: root.bindPrefix + "/Devices/0/ExtendStatus/VeBusNetworkQualityCounter"
	}

	VeQuickItem {
		id: mkConnection
		uid: root.bindPrefix + "/Interfaces/Mk2/Connection"
	}

	Timer {
		id: startTimer
		interval: 250
		repeat: true
		running: vebusSubState.value !== VenusOS.VeBusDevice_ChargeState_Equalize && startManualEq
	}

	Timer {
		id: interruptTimer
		interval: 250
		onRunningChanged: repeat = true
		onTriggered: repeat = vebusSubState.value === VenusOS.VeBusDevice_ChargeState_Equalize
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: root.isMulti

				ListButton {
					property bool interrupt: vebusSubState.value === VenusOS.VeBusDevice_ChargeState_Equalize

					function showEqStartToast()
					{
						let text = ""
						if (isEssOrHub4) {
							//% "Warning: Activating equalisation in an ESS system with solar chargers can cause charging the battery at high voltage with a too high current."
							text = qsTrId("vebus_device_warning")
						}

						//% "The system will automatically switch over to float once the Equalisation charge has been completed."
						text += qsTrId("vebus_device_switch_to_float")

						Global.showToastNotification(VenusOS.Notification_Info, text, 15000)
					}

					text: interrupt
							//% "Interrupt equalisation"
						  ? qsTrId("vebus_device_interrupt_equalization")
							//% "Equalisation"
						  : qsTrId("vebus_device_equalization")
					secondaryText: {
						if (interruptTimer.running)
							//% "Interrupting..."
							return qsTrId("vebus_device_interrupting")
						if (startTimer.running)
							//% "Starting..."
							return qsTrId("vebus_device_starting")
						if (interrupt)
							//: Interrupt the equalization process
							//% "Interrupt"
							return qsTrId("vebus_device_interrupt")
						return CommonWords.start_action
					}
					interactive: !isNaN(setChargerState.value) &&
								 !isNaN(vebusSubState.value) &&
								 !startTimer.running &&
								 !interruptTimer.running

					onClicked: {
						if (firmwareVersion.value < 0x400) {
							//% "This feature requires firmware version 400 or higher. Contact your installer to update your Multi/Quattro."
							Global.showToastNotification(VenusOS.Notification_Info, qsTrId("vebus_device_update_firmware"), 5000)
						}

						switch (vebusSubState.value) {
						case VenusOS.VeBusDevice_ChargeState_InitializingCharger:
							//% "Charger not ready, equalisation cannot be started"
							Global.showToastNotification(VenusOS.Notification_Info, qsTrId("vebus_device_charger_not_ready"), 5000)
							break;
						case VenusOS.VeBusDevice_ChargeState_Bulk:
							//% "Equalisation cannot be triggered during bulk charge state"
							Global.showToastNotification(VenusOS.Notification_Info, qsTrId("vebus_device_no_equalisation_during_bulk"), 5000)
							break;
						case VenusOS.VeBusDevice_ChargeState_Equalize:
							Global.pageManager.pushPage(stopEqOptionsPage)
							break;
						default:
							setChargerState.setValue(forceEqCmd)
							startManualEq = true
							showEqStartToast()
						}
					}
				}
			}

			ListItemComponent {
				ListButton {
					//% "Redetect VE.Bus system"
					text: qsTrId("vebus_device_redectect_vebus_system")
					secondaryText: redetectSystem.value === 1
									//% "Redetecting..."
								 ? qsTrId("vebus_device_redetecting")
								 : CommonWords.redetect
					writeAccessLevel: VenusOS.User_AccessType_User
					onClicked: redetectSystem.setValue(1)
				}
			}

			ListItemComponent {
				ListButton {
					//% "Restart VE.Bus system"
					text: qsTrId("vebus_device_restart_vebus_system")
					secondaryText: systemReset.value === 1
									//% "Restarting..."
								 ? qsTrId("vebus_device_restarting")
									//% "Restart"
								 : qsTrId("vebus_device_restart")
					writeAccessLevel: VenusOS.User_AccessType_User
					onClicked: Global.dialogLayer.open(restartVEBusComponent)

					Component {
						id: restartVEBusComponent

						ModalWarningDialog {
							//% "Are you sure?"
							title: qsTrId("vebus_device_restart_vebus_system_restart_confirmation_title")
							//% "Restarting the VE.Bus system will reset any inverter on the bus, and result in a loss of power to their outputs."
							description: qsTrId("vebus_device_restart_vebus_system_restart_confirmation_description")
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							onAccepted: systemReset.setValue(1)
						}
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Ac/State/IgnoreAcIn1" }
				preferredVisible: dataItem.valid && isMulti

				ListText {
					//% "AC input 1 ignored"
					text: qsTrId("vebus_device_ac_input_1_ignored")
					secondaryText: dataItem.value ? CommonWords.yes : CommonWords.no
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Ac/State/IgnoreAcIn2" }
				preferredVisible: dataItem.valid && isMulti

				ListText {
					//% "AC input 2 ignored"
					text: qsTrId("vebus_device_ac_input_2_ignored")
					secondaryText: dataItem.value ? CommonWords.yes : CommonWords.no
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				preferredVisible: waitingForRelayTest.valid && isEssOrHub4 && isMulti

				ListNavigation {
					//% "ESS Relay test"
					text: qsTrId("vebus_device_ess_relay_test")
					secondaryText: waitingForRelayTest.value === 0
								//% "Completed"
							 ? qsTrId("vebus_device_ess_relay_test_completed")
								//% "Pending"
							 : qsTrId("vebus_device_ess_relay_test_pending")
					onClicked: Global.pageManager.pushPage(essRelayTestPage, {"title": text})

					Component {
						id: essRelayTestPage

						Page {
							GradientListView {
								model: numberOfMultis.valid ? numberOfMultis.value : 0
								delegate: ListText {
									text: CommonWords.vebus_phase_device.arg((index % 3) + 1).arg(Math.floor(index / 3) + 1).arg(index)
									secondaryText: dataItem.value === 1 ? CommonWords.ok : CommonWords.error
									dataItem.uid: root.bindPrefix + "/Devices/" + index + "/ExtendStatus/RelayTestOk"
									preferredVisible: dataItem.valid
								}
							}
						}
					}
				}
			}

			ListItemComponent {
				preferredVisible: mkConnection.valid

				ListNavigation {
					//% "Backup & Restore"
					text: qsTrId("backup_and_restore")
					onClicked: Global.pageManager.pushPage("/pages/vebusdevice/PageVeBusBackupRestore.qml", {
						"title": text,
						"serialVebus": mkConnection.value.split("/").pop()
					})
				}
			}

			ListItemComponent {
				showAccessLevel: VenusOS.User_AccessType_Service
				preferredVisible: masterHasNetworkQuality.valid

				ListNavigation {
					//% "VE.Bus diagnostics"
					text: qsTrId("vebus_diagnostics")
					onClicked: Global.pageManager.pushPage(vebusDiagnosticsPage, {"title": text})

					Component {
						id: vebusDiagnosticsPage

						Page {
							GradientListView {
								model: 18
								delegate: ListText {
									//% "Network quality counter Phase L%1, device %2 (%3)"
									text: qsTrId("vebus_veice_network_quality_counter").arg((index % 3) + 1).arg(Math.floor(index / 3) + 1).arg(index)
									dataItem.uid: root.bindPrefix + "/Devices/" + index + "/ExtendStatus/VeBusNetworkQualityCounter"
									preferredVisible: dataItem.valid
								}
							}
						}
					}
				}
			}
		}
	}

	Component {
		id: stopEqOptionsPage

		RadioButtonListPage {
			//% "Interrupt equalisation"
			title: qsTrId("vebus_device_interrupt_equalization")
			optionModel: [
				{
					//% "Interrupt and restart absorption"
					display: qsTrId("vebus_device_interrupt_and_restart_absorption"),
					value: VenusOS.VeBusDevice_ChargeState_Absorption,
					readOnly: vebusSubState.value !== VenusOS.VeBusDevice_ChargeState_Equalize
				},
				{
					//% "Interrupt and go to float"
					display: qsTrId("vebus_device_interrupt_and_go_to_float"),
					value: VenusOS.VeBusDevice_ChargeState_Float,
					readOnly: vebusSubState.value !== VenusOS.VeBusDevice_ChargeState_Equalize
				},
				{
					//% "Interrupt"
					display: qsTrId("vebus_device_interrupt"),
					value: VenusOS.VeBusDevice_ChargeState_Bulk,
					readOnly: vebusSubState.value === VenusOS.VeBusDevice_ChargeState_Equalize
				},
				{
					//% "Do not interrupt"
					display: qsTrId("vebus_device_do_not_interrupt"),
					value: VenusOS.VeBusDevice_ChargeState_InitializingCharger,
					readOnly: false
				}
			]

			// Do not select an option by default, as an already-selected option cannot be
			// clicked. The option list essentially presents a list of actions, rather than a
			// passive configuration, so the user must be able to explicitly select any of the
			// available options to trigger that action (including the "Do not interrupt" option
			// which is a no-op).
			currentIndex: -1
			onOptionClicked: (index, value) => {
				const localValue = optionModel[index].value
				if (localValue !== VenusOS.VeBusDevice_ChargeState_InitializingCharger) {
					interruptTimer.start()
					if (localValue !== VenusOS.VeBusDevice_ChargeState_Bulk) {
						setChargerState.setValue(localValue)
					}
				}
			}
			onAboutToPop: function() {
				// Return to an unselected option
				currentIndex = -1
			}
		}
	}

	VeQuickItem {
		id: waitingForRelayTest
		uid: root.bindPrefix + "/Devices/0/ExtendStatus/WaitingForRelayTest"
	}
}
