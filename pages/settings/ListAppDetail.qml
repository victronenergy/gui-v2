/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Layouts
import Victron.VenusOS

/*
	A list item for the Apps pages, with a title, a value and a caption.

	All three are shown as plain text, because they may come from an app's files: markup in an
	app's text is shown as it is written, and is not drawn.
*/
ListSetting {
	id: root

	property string secondaryText
	property string caption

	textFormat: Text.PlainText

	contentItem: ColumnLayout {
		spacing: Theme.geometry_listItem_content_verticalSpacing

		ListItemLabelLayout {
			primaryText: root.text
			primaryLabel.font: root.font
			primaryLabel.textFormat: root.textFormat
			secondaryText: root.secondaryText
			secondaryLabel.textFormat: Text.PlainText
			Layout.fillWidth: true
		}

		CaptionLabel {
			text: root.caption
			textFormat: Text.PlainText
			visible: text.length > 0
			Layout.fillWidth: true
		}
	}
}
