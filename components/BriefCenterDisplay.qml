/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import QtQuick.Controls.impl as CP
import Victron.VenusOS
import Victron.Gauges

Column {
	id: root

	property bool showFullDetails

	readonly property bool _useTemperature: BackendConnection.portableIdInfo(centerService.value).type === "temperature"
	readonly property bool _showTemperature: temperature.valid && temperature.value !== null

	VeQuickItem {
		id: centerService
		uid: Services.settings.serviceUid + "/Settings/Gui2/BriefView/CenterService"
	}

	VeQuickItem {
		id: temperature
		uid: {
			if (root._useTemperature) {
				const idInfo = BackendConnection.portableIdInfo(centerService.value)
				const model = Services.environment.model
				// deviceForDeviceInstance() is not bindable, so depend on count to re-evaluate
				// when the device is added to (or removed from) the model. TODO fix with #3380.
				model.count
				const device = model.deviceForDeviceInstance(idInfo.instance)
				if (device) {
					return device.serviceUid + "/Temperature"
				}
			}
			return ""
		}
		sourceUnit: Units.unitToVeUnit(VenusOS.Units_Temperature_Celsius)
		displayUnit: Units.unitToVeUnit(Services.settings.temperatureUnit)
	}

	Row {
		anchors {
			horizontalCenter: parent.horizontalCenter
			horizontalCenterOffset: -(icon.width / 4) // cancel out the icon's internal whitespace
		}
		visible: root.showFullDetails

		CP.ColorImage {
			id: icon

			source: Services.system.battery.icon
			color: Theme.color_font_primary
		}

		Label {
			// Keep the name bounding box inside the circle to avoid truncation
			width: Math.min(implicitWidth, 0.6 * (root.width - icon.width))
			anchors.verticalCenter: icon.verticalCenter
			minimumPixelSize: Theme.font_briefPage_battery_title_minimumPixelSize
			font.pixelSize: Theme.font_briefPage_battery_title_maximumPixelSize
			color: Theme.color_font_primary
			text: CommonWords.battery
			fontSizeMode: Text.HorizontalFit
		}
	}

	FittedQuantityLabel {
		id: centerLabel
		anchors.horizontalCenter: parent.horizontalCenter
		width: parent.width - (2 * Theme.geometry_briefPage_centerGauge_centerText_horizontalSpacing)
		unit: !root.showFullDetails && root._showTemperature ? Services.settings.temperatureUnit : VenusOS.Units_Percentage
		value: !root.showFullDetails && root._showTemperature ? temperature.value : Services.system.battery.stateOfCharge
		minimumPixelSize: Theme.font_briefPage_battery_percentage_minimumPixelSize
		maximumPixelSize: Theme.font_briefPage_battery_percentage_maximumPixelSize
	}

	Loader {
		width: parent.width
		height: active ? implicitHeight : 0
		active: root.showFullDetails

		sourceComponent: root._showTemperature ? temperatureInformation : chargeInformation
	}

	Component {
		id: chargeInformation

		Column {
			Row {
				anchors.horizontalCenter: parent.horizontalCenter
				spacing: Theme.geometry_briefPage_centerGauge_centerText_horizontalSpacing

				QuantityLabel {
					valueColor: Theme.color_font_secondary
					unitColor: Theme.color_font_secondary
					font.pixelSize: Theme.font_briefPage_battery_voltage_pixelSize
					unit: VenusOS.Units_Volt_DC
					value: Services.system.battery.voltage
				}

				ElectricalQuantityLabel {
					sourceType: VenusOS.ElectricalQuantity_Source_Dc
					dataObject: Services.system.battery
					valueColor: Theme.color_font_secondary
					unitColor: Theme.color_font_secondary
					font.pixelSize: Theme.font_briefPage_battery_voltage_pixelSize
				}
			}

			Label {
				anchors.horizontalCenter: parent.horizontalCenter
				font.pixelSize: Theme.font_briefPage_battery_timeToGo_pixelSize
				color: Theme.color_font_secondary
				text: Utils.formatBatteryTimeToGo(Services.system.battery.timeToGo, VenusOS.Battery_TimeToGo_LongFormat)
				visible: text.length > 0
			}
		}
	}

	Component {
		id: temperatureInformation

		Column {
			spacing: Theme.geometry_briefPage_centerGauge_footer_spacing

			SeparatorBar {
				anchors.horizontalCenter: parent.horizontalCenter
				width: centerLabelMetrics.width
				height: Theme.geometry_briefPage_centerGauge_separator_height

				TextMetrics {
					id: centerLabelMetrics
					font.family: centerLabel.font.family
					font.pixelSize: centerLabel.font.pixelSize
					text: "100%" // fixed to widest SOC text
				}
			}

			Row {
				anchors.horizontalCenter: parent.horizontalCenter
				spacing: Theme.geometry_briefPage_centerGauge_centerText_horizontalSpacing

				CP.ColorImage {
					anchors.verticalCenter: parent.verticalCenter
					source: "qrc:/images/icon_temp_32.svg"
					color: Theme.color_font_primary
				}

				QuantityLabel {
					valueColor: Theme.color_font_primary
					unitColor: Theme.color_font_secondary
					font.pixelSize: Theme.font_briefPage_temperature_pixelSize
					unit: Services.settings.temperatureUnit
					value: temperature.value
				}
			}
		}
	}
}
