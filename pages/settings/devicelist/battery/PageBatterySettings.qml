/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	property string bindPrefix

	BatteryBankModel {
		id: batteryBankModel
		bindPrefix: root.bindPrefix
	}
	BatterySettingsAlarmModel {
		id: batterySettingsAlarmModel
		bindPrefix: root.bindPrefix
	}
	BatterySettingsRelayModel {
		id: batterySettingsRelayModel
		bindPrefix: root.bindPrefix
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				preferredVisible: batteryBankModel.count > 0

				ListNavigation {
					//% "Battery bank"
					text: qsTrId("batterysettings_battery_bank")
					onClicked: {
						Global.pageManager.pushPage(emptySettingsComponent,
								{ "title": text, "model": batteryBankModel })
					}
				}
			}

			ListItemComponent {
				preferredVisible: batterySettingsAlarmModel.count > 0

				ListNavigation {
					text: CommonWords.alarms
					onClicked: {
						Global.pageManager.pushPage(emptySettingsComponent,
								{ "title": text, "model": batterySettingsAlarmModel })
					}
				}
			}

			ListItemComponent {
				preferredVisible: batterySettingsRelayModel.count > 0

				ListNavigation {
					//% "Relay (on battery monitor)"
					text: qsTrId("batterysettings_relay_on_battery_monitor")
					onClicked: {
						Global.pageManager.pushPage(emptySettingsComponent,
								{ "title": text, "model": batterySettingsRelayModel })
					}
				}
			}

			ListItemComponent {
				id: restoreFactoryDefaults
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/RestoreDefaults" }
				preferredVisible: dataItem.valid

				ListButton {
					//% "Restore factory defaults"
					text: qsTrId("batterysettings_restore_factory_defaults")
					//% "Restore"
					secondaryText: qsTrId("batterysettings_restore")
					onClicked: Global.dialogLayer.open(confirmationDialogComponent)

					Component {
						id: confirmationDialogComponent

						ModalWarningDialog {
							dialogDoneOptions: VenusOS.ModalDialog_DoneOptions_OkAndCancel
							//% "Restore factory defaults?"
							title: qsTrId("batterysettings_confirm_restore_factory_defaults")
							onAccepted: restoreFactoryDefaults.dataItem.setValue(1)
						}
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/Settings/BluetoothMode" }
				preferredVisible: dataItem.valid

				ListSwitch {
					//% "Bluetooth enabled"
					text: qsTrId("batterysettings_bluetooth_enabled")
					dataItem: listItemComponent.dataItem
				}
			}
		}
	}

	Component {
		id: emptySettingsComponent

		Page {
			property alias model: settingsListView.model

			GradientListView {
				id: settingsListView
			}
		}
	}
}
