/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

VeQuickItem {
	sourceUnit: Units.unitToVeUnit(VenusOS.Units_Temperature_Celsius)
	displayUnit: Units.unitToVeUnit(Services.settings.temperatureUnit)
}
