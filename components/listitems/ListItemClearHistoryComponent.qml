/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

import QtQuick
import Victron.VenusOS

ListItemComponent {
	id: root

	required property string bindPrefix

	readonly property VeQuickItem canBeCleared: VeQuickItem {
		uid: root.bindPrefix + "/History/CanBeCleared"
	}

	readonly property VeQuickItem connected: VeQuickItem {
		id: connected
		uid: root.bindPrefix + "/Connected"
	}

	// Declare this Timer outside of the instantiated ListButton, so that the timer object runs
	// even if the button list item has been deleted.
	readonly property Timer _timer: Timer {
		interval: 2000
	}

	preferredVisible: connected.value === 1 && canBeCleared.value === 1

	ListButton {
		//% "Clear History"
		text: qsTrId("clear_history_button_clear_history")
		secondaryText: enabled
			   ? CommonWords.clear_action
				 //% "Clearing"
			   : qsTrId("clear_history_button_clearing")
		interactive: !root._timer.running

		onClicked: {
			/*
			 * Write some value to the item as the clear command does not need
			 * to have a value. Do make sure to only write the value when the
			 * button is pressed and not when released.
			 */
			clear.setValue(1)
			root._timer.start()
		}

		VeQuickItem {
			id: clear
			uid: root.bindPrefix + "/History/Clear"
		}
	}
}
