/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property Device device
	readonly property string bindPrefix: device?.serviceUid || ""

	title: device?.name || ""

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListText {
					//% "Genset status"
					text: qsTrId("page-dc-genset-genset_status")
					secondaryText: Services.acInputs.gensetStatusCodeToText(gensetStatus.value)

					VeQuickItem {
						id: gensetStatus
						uid: root.bindPrefix + "/StatusCode"
					}
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: root.bindPrefix + "/ErrorCode" }
				preferredVisible: dataItem.valid

				ListGeneratorError {
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListText {
					//% "Remote start mode"
					text: qsTrId("page-dc-genset-remote_start_mode")
					dataItem.uid: root.bindPrefix + "/RemoteStartModeEnabled"
					secondaryText: CommonWords.enabledOrDisabled(dataItem.value)
				}
			}

			ListItemComponent {
				ListDcOutputQuantityGroup {
					bindPrefix: root.bindPrefix
				}
			}

			ListItemComponent {
				ListNavigation {
					text: CommonWords.engine
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageEngine.qml",
													{
														title: text,
														bindPrefix: root.bindPrefix
													})
					}
				}
			}

			ListItemComponent {
				ListNavigation {
					text: CommonWords.device_info_title
					onClicked: {
						Global.pageManager.pushPage("/pages/settings/PageDeviceInfo.qml", {
							serviceUid: root.bindPrefix
						})
					}
				}
			}
		}
	}
}
