/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQml.Models
import Victron.GuiPlugins

/*
	A quick access pane with cards, laid out as in a new pane: side by side, scrolling
	sideways, or in portrait layout, one above the other, scrolling up and down.
*/
PluginPage {
	PluginCardListView {
		PluginCard {
			id: batteryCard

			title: PluginWords.battery
			iconSource: PluginIcons.battery
			status: {
				const power = batteryPower.valid ? Number(batteryPower.value) : NaN
				if (isNaN(power)) {
					//% "No battery"
					return qsTrId("quickaccessexample_no_battery")
				}
				// Positive battery power is charging.
				if (power > 0) {
					//% "Charging"
					return qsTrId("quickaccessexample_charging")
				}
				if (power < 0) {
					//% "Discharging"
					return qsTrId("quickaccessexample_discharging")
				}
				//% "Idle"
				return qsTrId("quickaccessexample_idle")
			}

			PluginDataItem {
				id: batteryPower

				serviceType: "system"
				path: "/Dc/Battery/Power"
			}

			PluginListQuantity {
				flat: true
				//% "State of charge"
				text: qsTrId("quickaccessexample_state_of_charge")
				unit: PluginUnit.Percentage
				dataItem.serviceType: "system"
				dataItem.path: "/Dc/Battery/Soc"
			}

			PluginListQuantity {
				flat: true
				text: PluginWords.voltage
				unit: PluginUnit.Volt_DC
				decimals: 2
				dataItem.serviceType: "system"
				dataItem.path: "/Dc/Battery/Voltage"
			}

			PluginListQuantity {
				flat: true
				text: PluginWords.power_watts
				unit: PluginUnit.Watt
				value: batteryPower.valid ? batteryPower.value : NaN
			}
		}

		PluginCard {
			id: solarCard

			//% "Solar"
			title: qsTrId("quickaccessexample_solar")
			// An icon of the plugin's own. Qt.resolvedUrl() makes the name a full url, which
			// points into this plugin.
			iconSource: Qt.resolvedUrl("icon_solar.svg")

			PluginQuantityLabel {
				x: solarCard.contentMargin
				unit: PluginUnit.Watt
				fontSize: PluginPalette.font_size_large
				dataItem.serviceType: "system"
				dataItem.path: "/Dc/Pv/Power"
			}

			PluginLabel {
				x: solarCard.contentMargin
				width: solarCard.width - 2 * solarCard.contentMargin
				//% "DC PV power"
				text: qsTrId("quickaccessexample_dc_pv")
				fontSize: PluginPalette.font_size_small
				color: PluginPalette.color_font_secondary
				wrapMode: Text.Wrap
			}
		}

		PluginCard {
			id: pumpCard

			// A local example: the pump is not real, and is off each time the pane opens.
			property bool pumpOn

			//% "Pump"
			title: qsTrId("quickaccessexample_pump")
			status: pumpOn ? PluginWords.on : PluginWords.off
			// The status bar icons of this plugin.
			iconSource: Qt.resolvedUrl(pumpOn ? "icon_brick_on.svg" : "icon_brick_off.svg")

			// The switch is not checkable, so a click does not change 'checked', and the
			// binding stays.
			PluginListSwitch {
				flat: true
				text: pumpCard.title
				//% "Local example. It does not control a pump."
				caption: qsTrId("quickaccessexample_pump_caption")
				checked: pumpCard.pumpOn
				writeAccessLevel: PluginAccessLevel.User
				onClicked: pumpCard.pumpOn = !pumpCard.pumpOn
			}
		}
	}
}
