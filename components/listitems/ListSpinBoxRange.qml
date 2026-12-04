/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

ListSetting {
	id: root

	// Note: if dataItemFrom/dataItemTo properties are set to custom values, be sure to bind their
	// 'decimals' properties to root.decimals.
	property VeQuickItem dataItemFrom: VeQuickItem { decimals: root.decimals }
	property VeQuickItem dataItemTo: VeQuickItem { decimals: root.decimals }
	property VeQuickItem dataItemModifiedFrom: VeQuickItem {}
	property VeQuickItem dataItemModifiedTo: VeQuickItem {}

	readonly property alias rangeModelFrom: rangeModelFrom
	readonly property alias rangeModelTo: rangeModelTo

	property int unit: VenusOS.Units_None
	property int decimals: 0

	// If true, displays a text label instead of a button.
	property bool readOnly: false

	interactive: true

	contentItem: FocusScope {
		implicitWidth: Theme.geometry_listItem_width
		implicitHeight: contentLayout.isMultiLine ? contentLayout.implicitHeight : 0
		focus: false

		// If focus moves elsewhere, remove the focus on the contentItem so that the user must press
		// space next time to refocus the buttons.
		onActiveFocusChanged: {
			if (!activeFocus) {
				focus = false
			}
		}

		ListItemLoaderLayout {
			id: contentLayout

			anchors.verticalCenter: parent.verticalCenter
			width: parent.width
			text: root.text
			label.font: root.font
			label.textFormat: root.textFormat
			label.color: root.interactive ? Theme.color_font_primary : Theme.color_font_disabled
			loader.focus: true
			loader.sourceComponent: RowLayout {
				spacing: Theme.geometry_listItem_content_spacing

				ListItemButton {
					text: Units.getCombinedDisplayText(root.unit, root.dataItemFrom?.value, root.decimals, Units.NoDecimalAdjustment)
					down: root.clickable && (pressed || checked)
					enabled: root.clickable && !root.readOnly
					flat: root.readOnly
					focus: true

					KeyNavigation.right: maximumValueButton
					Keys.onLeftPressed: (e) => { e.accepted = true }
					Keys.onEscapePressed: root.contentItem.focus = false
					Keys.onEnterPressed: root.contentItem.focus = false
					Keys.onReturnPressed: root.contentItem.focus = false

					onClicked: {
						if (root.dataItemFrom) {
							Global.dialogLayer.open(numberSelectorComponentFrom, { value: root.dataItemFrom.value })
						}
					}

					Binding on borderColor {
						when: root.dataItemModifiedFrom?.value === 1
						value: Theme.color_button_on_border_modified
					}

					Component {
						id: numberSelectorComponentFrom

						NumberSelectorDialog {
							title: root.text
							//% "Minimum value"
							secondaryTitle: qsTrId("list-spin-box-range_minimum_value")
							suffix: Units.defaultUnitString(root.unit)
							stepSize: rangeModelFrom.stepSize
							from: rangeModelFrom.minimumValue
							to: rangeModelFrom.maximumValue
							decimals: root.decimals
							presets: Array.from({ length: 5 }, (_, i) => from + i * (to - from)/4).map(function(v) { return { value: v.toFixed(root.decimals) } })
							onAccepted: root.dataItemFrom.setValue(value)
						}
					}
				}

				SecondaryListLabel {
					//: Used as a delimiter between two values that specify a range (e.g. '-70% to 80%')
					//% "to"
					text: qsTrId("list-spin-box-range_minimum_maximum_delimiter")
					color: root.interactive ? Theme.color_font_secondary : Theme.color_font_disabled
				}

				ListItemButton {
					id: maximumValueButton

					text: Units.getCombinedDisplayText(root.unit, root.dataItemTo?.value, root.decimals, Units.NoDecimalAdjustment)
					down: root.clickable && (pressed || checked)
					enabled: root.clickable && !root.readOnly
					flat: root.readOnly

					Keys.onRightPressed: (e) => { e.accepted = true }
					Keys.onEscapePressed: root.contentItem.focus = false
					Keys.onEnterPressed: root.contentItem.focus = false
					Keys.onReturnPressed: root.contentItem.focus = false

					onClicked: {
						if (root.dataItemTo) {
							Global.dialogLayer.open(numberSelectorComponentTo, { value: root.dataItemTo.value })
						}
					}

					Binding on borderColor {
						when: root.dataItemModifiedTo?.value === 1
						value: Theme.color_button_on_border_modified
					}

					Component {
						id: numberSelectorComponentTo

						NumberSelectorDialog {
							title: root.text
							//% "Maximum value"
							secondaryTitle: qsTrId("list-spin-box-range_maximum_value")
							suffix: Units.defaultUnitString(root.unit)
							stepSize: rangeModelTo.stepSize
							from: rangeModelTo.minimumValue
							to: rangeModelTo.maximumValue
							decimals: root.decimals
							presets: Array.from({ length: 5 }, (_, i) => from + i * (to - from)/4).map(function(v) { return { value: v.toFixed(root.decimals) } })
							onAccepted: root.dataItemTo.setValue(value)
						}
					}
				}
			}
		}
	}

	background: ListSettingAccessCheckBackground {
		listItem: root
		enabled: !root.clickable && !root.readOnly && !root.userHasWriteAccess
	}

	Keys.onSpacePressed: {
		if (readOnly || !root.checkWriteAccessLevel() || !root.clickable) {
			return
		}
		contentItem.focus = true
	}

	RangeModel {
		id: rangeModelFrom
	}
	RangeModel {
		id: rangeModelTo
	}
}
