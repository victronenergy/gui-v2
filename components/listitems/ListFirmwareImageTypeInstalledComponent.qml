/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponent {
	id: root

	property string text: CommonWords.image_type

	dataItem: VeQuickItem { uid: Services.platform.serviceUid + "/Firmware/LargeImageSupport" }
	preferredVisible: dataItem.valid && dataItem.value === 1

	ListText {
		text: root.text
		secondaryText: dataItem.value === "large" ? CommonWords.firmware_type_large : CommonWords.firmware_type_normal
		dataItem: VeQuickItem { uid: Services.platform.serviceUid + "/Firmware/Installed/ImageType" }
	}
}
