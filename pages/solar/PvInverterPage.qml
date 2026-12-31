/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

Page {
	id: root

	required property string serviceUid

	title: pvInverter.name

	PvInverter {
		id: pvInverter
		serviceUid: root.serviceUid
	}

	PvInverterTrackerList {
		id: trackerList
		serviceUid: root.serviceUid
		productId: pvInverter.productId
	}

	GradientListView {
		header: ListItem {
			id: tableListItem

			topPadding: 0
			bottomPadding: bottomInset
			leftPadding: leftInset
			rightPadding: rightInset
			contentItem: HorizontalFlickable {
				implicitHeight: trackerTable.y + trackerTable.height
				contentWidth: Math.max(Theme.geometry_quantityTable_maximumWidth_small, tableListItem.availableWidth)

				QuantityTableSummary {
					id: phaseSummary

					width: parent.width
					columnSpacing: Theme.geometry_quantityTable_horizontalSpacing_small
					summaryHeaderText: CommonWords.status
					summaryModel: [
						{ text: CommonWords.voltage, unit: VenusOS.Units_Volt_AC },
						{ text: CommonWords.current_amps, unit: VenusOS.Units_Amp },
						{ text: CommonWords.power_watts, unit: VenusOS.Units_Watt }
					]
					bodyHeaderText: VenusOS.pvInverter_statusCodeToText(pvInverter.statusCode)
					bodyModel: QuantityObjectModel {
						QuantityObject { object: pvInverter; key: "voltage"; unit: VenusOS.Units_Volt_AC }
						QuantityObject { object: pvInverter; key: "current"; unit: VenusOS.Units_Amp }
						QuantityObject { object: pvInverter; key: "power"; unit: VenusOS.Units_Watt }
					}
				}

				QuantityTable {
					id: phaseTable

					anchors.top: phaseSummary.bottom
					width: parent.width
					visible: pvInverter.phases.count > 1
					metricsFontSize: phaseSummary.metricsFontSize
					columnSpacing: phaseSummary.columnSpacing
					model: pvInverter.phases.count > 1 ? pvInverter.phases : 0

					delegate: QuantityTable.TableRow {
						id: tableRow

						required property string name
						required property real energy
						required property real voltage
						required property real current
						required property real power

						headerText: name
						model: QuantityObjectModel {
							QuantityObject { object: tableRow; key: "voltage"; unit: VenusOS.Units_Volt_AC }
							QuantityObject { object: tableRow; key: "current"; unit: VenusOS.Units_Amp }
							QuantityObject { object: tableRow; key: "power"; unit: VenusOS.Units_Watt }
						}
					}
				}

				// Only shown for SMA PV inverters that publish per-tracker values.
				PvInverterTrackerTable {
					id: trackerTable

					anchors.top: phaseTable.bottom
					width: parent.width
					metricsFontSize: phaseSummary.metricsFontSize
					columnSpacing: phaseSummary.columnSpacing
					trackers: trackerList
				}
			}
		}

		model: ListItemComponentModel {
			ListItemComponent {
				// Datapoint will exist in VM-3P75CT energy meters, but usually will not exist.
				// In cases where the data point does not exist, assume position IS adjustable.
				// Value will be zero if the position setting is not adjustable via gui-v2.
				readonly property VeQuickItem positionIsAdjustable: VeQuickItem {
					uid: pvInverter.serviceUid + "/PositionIsAdjustable"
				}

				dataItem: VeQuickItem { uid: pvInverter.serviceUid + "/Position" }
				preferredVisible: (!positionIsAdjustable.valid || positionIsAdjustable.value === 1) ? dataItem.valid : false

				ListPvInverterPositionRadioButtonGroup {
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				dataItem: VeQuickItem { uid: pvInverter.serviceUid + "/Ac/PowerLimit" }
				preferredVisible: dataItem.valid

				ListQuantity {
					text: CommonWords.dynamic_power_limit
					unit: VenusOS.Units_Watt
					dataItem: listItemComponent.dataItem
				}
			}

			ListItemComponent {
				ListAcInError {
					text: CommonWords.error
					bindPrefix: pvInverter.serviceUid
					secondaryTextColor: pvInverter.errorCode > 0 ? Theme.color_critical : Theme.color_font_secondary
				}
			}

			ListItemComponent {
				ListNavigation {
					text: CommonWords.product_page
					onClicked: Global.openDevicePage(pvInverter.serviceUid, { title: text })
				}
			}
		}
	}
}
