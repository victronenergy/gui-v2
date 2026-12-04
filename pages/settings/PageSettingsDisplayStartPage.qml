/*
** Copyright (C) 2024 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	function _timeoutOptions() {
		//% "Never"
		let options = [ { display: qsTrId("settings_startpage_timeout_never"), value: 0 } ]
		const timeouts = [ 1, 5, 10, 30, 60 ]
		for (let i = 0; i < timeouts.length; ++i) {
			const minutes = timeouts[i]
			//% "After %n minute(s)"
			options.push({
				display: qsTrId("settings_startpage_timeout_minutes", minutes),
				value: minutes * 60
			})
		}
		return options
	}

	VeQuickItem {
		id: startPageName
		uid: Services.settings.serviceUid + "/Settings/Gui2/StartPageName"
	}

	GradientListView {
		model: ListItemComponentModel {
			ListItemComponent {
				ListNavigation {
					id: startPageNavigation

					//% "Start page"
					text: qsTrId("settings_startpage_name")
					secondaryText: {
						const options = Services.settings.startPageConfiguration.options
						let optionText = ""
						for (let i = 0; i < options.length; ++i) {
							if (options[i].value === startPageName.value) {
								optionText = options[i].display
								break
							}
						}
						if (optionText.length) {
							return optionText
						} else if (Services.settings.startPageConfiguration.autoSelect) {
							return CommonWords.auto
						} else {
							//% "None"
							return qsTrId("settings_startpage_none")
						}
					}

					contentItem: ListNavigationCaptionedLayout {
						primaryText: startPageNavigation.text
						primaryLabel.font: startPageNavigation.font
						secondaryText: startPageNavigation.secondaryText
						//% "Go to this page when the application starts."
						caption: qsTrId("settings_startpage_description")
					}

					onClicked: {
						Global.pageManager.pushPage(startPageOptionsComponent, { title: text })
					}
				}
			}

			ListItemComponent {
				ListRadioButtonGroup {
					id: startPageTimeout
					//% "Timeout"
					text: qsTrId("settings_startpage_timeout")
					optionModel: root._timeoutOptions()
					dataItem.uid: Services.settings.serviceUid + "/Settings/Gui2/StartPageTimeout"
					writeAccessLevel: VenusOS.User_AccessType_User
					//% "Revert to the start page when the application is inactive."
					caption: qsTrId("settings_startpage_timeout_description")
				}
			}
		}
	}

	Timer {
		id: popTimer
		interval: Theme.animation_settings_radioButtonPage_autoClose_duration
		onTriggered: Global.pageManager.popPage()
	}

	Component {
		id: startPageOptionsComponent

		Page {
			GradientListView {
				model: ListItemComponentModel {
					ListItemComponent {
						id: startPageMode
						dataItem: VeQuickItem { uid: Services.settings.serviceUid + "/Settings/Gui2/StartPage" }

						ListSwitch {
							text: CommonWords.auto
							dataItem: listItemComponent.dataItem
							writeAccessLevel: VenusOS.User_AccessType_User
							checked: dataItem.value === VenusOS.StartPage_Mode_AutoSelect
							updateDataOnClick: false
							//% "After one minute of inactivity, select the current page as the start page, if it is in this list."
							caption: qsTrId("settings_startpage_auto_description")
							onClicked: {
								popTimer.stop()
								if (dataItem.value === VenusOS.StartPage_Mode_AutoSelect) {
									dataItem.setValue(VenusOS.StartPage_Mode_UserSelect)
								} else {
									// Clear the selected start page to indicate that it should now be
									// auto-selected instead.
									startPageName.setValue("")
									dataItem.setValue(VenusOS.StartPage_Mode_AutoSelect)
								}
							}
						}
					}

					ListItemComponent {
						SettingsColumn {
							width: parent ? parent.width : 0

							Repeater {
								model: Services.settings.startPageConfiguration.options
								delegate: ListRadioButton {
									checked: modelData.value === startPageName.value
									text: modelData.display
									writeAccessLevel: VenusOS.User_AccessType_User
									onClicked: {
										popTimer.stop()
										startPageName.setValue(modelData.value)
										startPageMode.dataItem.setValue(VenusOS.StartPage_Mode_UserSelect)  // disable auto-select switch
										popTimer.start()
									}
								}
							}
						}
					}
				}
			}
		}
	}
}
