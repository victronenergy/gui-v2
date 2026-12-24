/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

/*
	A list setting item with a button on the right.

	When interactive=false, the primary text and button are dimmed.

	When readOnly=true, the button text is shown without a background, i.e. as if it was plain text,
	without the look of a button.
*/
ListSetting {
	id: root

	property string secondaryText
	property int secondaryFontSize: Theme.font_listItem_secondary_size

	// If these are not set, the default values are used.
	property color buttonBorderColor: FastUtils.invalidColor()
	property color buttonBackgroundColor: FastUtils.invalidColor()
	property color buttonColor: FastUtils.invalidColor()

	signal clicked

	function click() {
		if (readOnly || !root.checkWriteAccessLevel() || !root.clickable) {
			return
		}
		root.clicked()
	}

	// If true, displays a text label instead of a button.
	property bool readOnly: false

	// The custom button colors should be used whenever the button should look enabled. Don't bind
	// to `clickable` here, because it is briefly false during page slide animations.
	readonly property bool _useCustomButtonColors: interactive && userHasWriteAccess && !readOnly

	interactive: true

	contentItem: Item {
		implicitWidth: Theme.geometry_listItem_width
		implicitHeight: contentLayout.isMultiLine ? contentLayout.implicitHeight : 0

		ListItemLoaderLayout {
			id: contentLayout

			anchors.verticalCenter: parent.verticalCenter
			width: parent.width
			text: root.text
			label.font: root.font
			label.textFormat: root.textFormat
			label.color: root.interactive ? Theme.color_font_primary : Theme.color_font_disabled
			loader.sourceComponent: ListItemButton {
				text: root.secondaryText
				font.pixelSize: root.secondaryFontSize
				down: root.clickable && (pressed || checked)
				enabled: root.clickable && !root.readOnly
				flat: root.readOnly
				focusPolicy: Qt.NoFocus
				onClicked: root.click()

				// An invalid color makes the button use its default color.
				borderColor: root._useCustomButtonColors ? root.buttonBorderColor : FastUtils.invalidColor()
				backgroundColor: root._useCustomButtonColors ? root.buttonBackgroundColor : FastUtils.invalidColor()
				color: root._useCustomButtonColors ? root.buttonColor : FastUtils.invalidColor()
			}
		}
	}

	background: ListSettingAccessCheckBackground {
		listItem: root
		enabled: !root.clickable && !root.readOnly && !root.userHasWriteAccess
	}

	Keys.onSpacePressed: click()
}
