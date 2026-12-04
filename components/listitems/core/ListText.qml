/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

/*
	A list setting item with additional secondary text.
*/
ListSetting {
	id: root

	property VeQuickItem dataItem: VeQuickItem {}
	property string secondaryText: dataItem?.value ?? ""
	property color secondaryTextColor: Theme.color_font_secondary

	contentItem: ListItemLabelLayout {
		primaryText: root.text
		primaryLabel.font: root.font
		primaryLabel.textFormat: root.textFormat
		secondaryText: root.secondaryText
		secondaryLabel.color: root.secondaryTextColor
	}
}
