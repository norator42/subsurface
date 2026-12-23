// SPDX-License-Identifier: GPL-2.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// this reuses our themed combo box, but makes it editable and behave consistently
// for the dive edit page - this reduces redundant code on that page
TemplateComboBox {
	id: ecb
	editable: true
	inputMethodHints: Qt.ImhNoPredictiveText
	onActivated: {
		focus = false
	}
	onAccepted: {
		focus = false
	}

	// AI-generated
	property bool multiple: false // comma separated list of values
	SuggestionPopup {
		field: ecb.contentItem
		values: ecb.model || []
		multiple: ecb.multiple
		onPicked: function(text) {
			ecb.editText = text
			if (!multiple)
				ecb.accepted()
		}
	}
}
