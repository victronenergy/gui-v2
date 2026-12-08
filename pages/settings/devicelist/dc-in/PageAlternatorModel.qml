/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponentModel {
	id: root

	property string bindPrefix
	property Page page

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Mode" }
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
			bindPrefix: root.bindPrefix
		}
	}

	ListItemComponent {
		ListDcOutputQuantityGroup {
			bindPrefix: root.bindPrefix
		}
	}

	ListItemComponent {
		dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Dc/0/Temperature" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Alternator temperature"
			text: qsTrId("alternator_temperature")
			dataItem: listItemComponent.dataItem
			unit: Services.settings.temperatureUnit
		}
	}

	ListItemComponent {
		preferredVisible: dataItem.valid
		dataItem: VeQuickItem { uid: root.bindPrefix + "/State" }

		ListText {
			text: CommonWords.state
			secondaryText: VenusOS.system_stateToText(dataItem.value)
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Link/NetworkStatus" }
		preferredVisible: dataItem.valid

		ListText {
			text: CommonWords.network_status
			secondaryText: Services.settings.networkStatusToText(dataItem.value)
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/ErrorCode" }
		preferredVisible: dataItem.valid

		ListText {
			text: CommonWords.error
			dataItem: listItemComponent.dataItem
			secondaryText: dataItem.valid ? ChargerError.description(dataItem.value) : dataItem.invalidText
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Error/0/Id" }
		preferredVisible: dataItem.valid

		ListText {
			text: CommonWords.error
			dataItem: listItemComponent.dataItem
			secondaryText: dataItem.valid ? AlternatorError.description(dataItem.value) : dataItem.invalidText
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/FieldDrive" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Field drive"
			text: qsTrId("alternator_wakespeed_field_drive")
			unit: VenusOS.Units_Percentage
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Utilization" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Utilisation"
			text: qsTrId("alternator_wakespeed_utilization")
			unit: VenusOS.Units_Percentage
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Speed" }
		preferredVisible: dataItem.valid

		ListQuantity {
			text: CommonWords.speed
			unit: VenusOS.Units_RevolutionsPerMinute
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: root.bindPrefix + "/Engine/Speed" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Engine speed"
			text: qsTrId("alternator_wakespeed_engine_speed")
			unit: VenusOS.Units_RevolutionsPerMinute
			dataItem: listItemComponent.dataItem
		}
	}

	ListItemComponent {
		dataItem: TemperatureDataItem { uid: root.bindPrefix + "/Engine/Temperature" }
		preferredVisible: dataItem.valid

		ListQuantity {
			//% "Engine temperature"
			text: qsTrId("engine_temperature")
			dataItem: listItemComponent.dataItem
			unit: Services.settings.temperatureUnit
		}
	}

	ListItemComponent {
		readonly property DcOverallHistoryModel overallHistoryModel: DcOverallHistoryModel { bindPrefix: root.bindPrefix }
		preferredVisible: overallHistoryModel.count > 0

		ListNavigation {
			text: CommonWords.overall_history
			onClicked: {
				Global.pageManager.pushPage(overallHistoryPage, { title: text, model: listItemComponent.overallHistoryModel })
			}

			Component {
				id: overallHistoryPage

				Page {
					property alias model: settingsListView.model

					GradientListView {
						id: settingsListView
					}
				}
			}
		}
	}

	ListDcCycleHistoryComponent {
		bindPrefix: root.bindPrefix
	}

	ListItemComponent {
		dataItem: VeQuickItem { uid: bindPrefix + "/Settings/OutputBattery" }
		preferredVisible: dataItem.valid

		ListNavigation {
			text: CommonWords.settings
			onClicked: {
				Global.pageManager.pushPage("/pages/settings/devicelist/dc-in/DcBmsSettingsPage.qml", {
					bindPrefix: root.bindPrefix,
					settingsPage: root.page,
				})
			}
		}
	}
}
