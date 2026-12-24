/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

// A ThemedText with the secondary list text style, like SecondaryListLabel.
ThemedText {
	color: Theme.color_font_secondary
	font.pixelSize: Theme.font_listItem_secondary_size
	verticalAlignment: Text.AlignVCenter
}
