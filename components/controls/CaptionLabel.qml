/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Label {
	height: {
		// Read implicitHeight even when there is no text. Without this read, a binding loop
		// warning is given when the text changes from empty to non-empty after the label has been
		// created (see test_captionSetAfterCreation in tst_listswitch.qml).
		const textHeight = implicitHeight
		return text.length > 0 ? textHeight : 0
	}
	font.pixelSize: Theme.font_listItem_caption_size
	lineHeight: Theme.font_listItem_caption_lineHeight
	lineHeightMode: Text.FixedHeight
	color: Theme.color_font_secondary
	wrapMode: Text.Wrap
	verticalAlignment: Text.AlignVCenter
}

