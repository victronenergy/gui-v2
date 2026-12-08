/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

/*
	Provides a list of settings for a dcdc device.
*/
DevicePage {
	id: root

	settingsModel: ListItemComponentModel {
		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Mode" }
			preferredVisible: dataItem.valid

			ListSwitch {
				text: CommonWords.switch_mode
				valueTrue: 1
				valueFalse: 4
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListDcInputQuantityGroup {
				bindPrefix: root.serviceUid
			}
		}

		ListItemComponent {
			ListDcOutputQuantityGroup {
				bindPrefix: root.serviceUid
			}
		}

		ListItemComponent {
			dataItem: TemperatureDataItem { uid: root.serviceUid + "/Dc/0/Temperature" }
			preferredVisible: dataItem.valid

			ListQuantity {
				text: CommonWords.battery_temperature
				unit: Services.settings.temperatureUnit
				dataItem: listItemComponent.dataItem
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.state
				secondaryText: VenusOS.system_stateToText(dataItem.value)
				dataItem.uid: root.serviceUid + "/State"
			}
		}

		ListItemComponent {
			ListText {
				text: CommonWords.error
				dataItem.uid: root.serviceUid + "/ErrorCode"
				secondaryText: dataItem.valid ? ChargerError.description(dataItem.value) : dataItem.invalidText
			}
		}

		ListItemComponent {
			readonly property DcOverallHistoryModel overallHistoryModel: DcOverallHistoryModel { bindPrefix: root.serviceUid }
			preferredVisible: overallHistoryModel.count > 0

			ListNavigation {
				text: CommonWords.overall_history
				onClicked: {
					Global.pageManager.pushPage(emptySettingsComponent, { title: text, model: listItemComponent.overallHistoryModel })
				}
			}
		}

		ListDcCycleHistoryComponent {
			bindPrefix: root.serviceUid
		}

		ListItemComponent {
			dataItem: VeQuickItem { uid: root.serviceUid + "/Settings/OutputBattery" }
			preferredVisible: dataItem.valid

			ListNavigation {
				text: CommonWords.settings
				onClicked: {
					Global.pageManager.pushPage("/pages/settings/devicelist/dc-in/DcBmsSettingsPage.qml", {
						bindPrefix: root.serviceUid,
						settingsPage: root,
					})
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
