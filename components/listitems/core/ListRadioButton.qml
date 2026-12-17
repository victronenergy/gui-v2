/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

ListSetting {
	id: root

	property bool checked
	property string secondaryText
	property string caption
	property Component captionButton
	property bool showCaptionSeparator

	// Set by the contentItem, so that the background does not refer to items inside it.
	property real _pressAreaHeight: background?.height ?? 0

	signal clicked()

	function click() {
		if (interactive && checkWriteAccessLevel()) {
			clicked()
		}
	}

	interactive: true

	contentItem: GridLayout {
		columns: 2
		columnSpacing: root.spacing
		rowSpacing: Theme.geometry_listItem_content_verticalSpacing

		ListItemLabelLayout {
			primaryText: root.text
			primaryLabel.font: root.font
			primaryLabel.textFormat: root.textFormat
			primaryLabel.color: root.interactive || root.checked ? Theme.color_font_primary : Theme.color_font_disabled
			secondaryText: root.secondaryText

			Layout.fillWidth: true
		}

		RadioButton {
			checkable: false
			checked: root.checked
			enabled: root.clickable
			focusPolicy: Qt.NoFocus

			onClicked: root.click()
		}

		SeparatorBar {
			visible: root.showCaptionSeparator && (root.caption.length > 0 || !!root.captionButton)

			Layout.columnSpan: 2
			Layout.fillWidth: true
			Layout.topMargin: Theme.geometry_listItem_content_verticalSpacing
			Layout.bottomMargin: 2 * Theme.geometry_listItem_content_verticalSpacing

			// Only presses above the separator should select the option,
			// to prevent stray taps on the caption, intended for the
			// More info button, from causing selection.
			Component.onCompleted: root._pressAreaHeight = Qt.binding(
					() => visible ? root.contentItem.y + y : root.background?.height ?? 0)
		}

		RowLayout {
			visible: root.caption.length > 0 || !!root.captionButton
			spacing: root.spacing

			Layout.columnSpan: 2
			// With a separator, the caption row is at least as tall as a button, so that a short
			// caption takes the same height with or without a captionButton.
			Layout.minimumHeight: root.showCaptionSeparator ? Theme.geometry_button_height : 0

			CaptionLabel {
				text: root.caption

				Layout.fillWidth: true
			}

			Loader {
				visible: !!root.captionButton
				sourceComponent: root.captionButton
			}
		}
	}

	background: ListSettingBackground {
		color: root.flat ? "transparent" : Theme.color_listItem_background
		indicatorColor: root.backgroundIndicatorColor

		ListPressArea {
			width: parent.width
			height: root._pressAreaHeight
			enabled: root.interactive
			onClicked: root.click()
		}
	}

	Keys.onSpacePressed: root.click()
}
