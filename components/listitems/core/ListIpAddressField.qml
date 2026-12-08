/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListTextField {
	id: root

	text: CommonWords.ip_address
	placeholderText: "000.000.000.000"
	inputMethodHints: Qt.ImhDigitsOnly
	validateInput: function() {
		const trimmed = secondaryText.trim()
		if (!Utils.validIpV4(trimmed)) {
			//% "'%1' is not a valid IP address."
			return Utils.validationResult(VenusOS.InputValidation_Result_Error, qsTrId("ip_address_input_not_valid").arg(trimmed))
		}
		return Utils.validationResult(VenusOS.InputValidation_Result_OK, "", trimmed)
	}
	saveInput: function() {
		if (dataItem.uid) {
			dataItem.setValue(secondaryText.trim())
		}
	}
}
