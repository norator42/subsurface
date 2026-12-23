// SPDX-License-Identifier: GPL-2.0
// AI-generated
import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

// Shows up to three suggestions below a text field while the user is typing.
// All typed words have to be part of a suggestion, in any order.
Popup {
	id: suggestions
	property Item field // the SsrfTextField the user types in
	property var values: []
	property bool multiple: false // the field contains a comma separated list of values
	property var matches: []
	signal picked(string text) // the new text of the field

	// position of the value at the cursor
	function valueStart() {
		return multiple ? field.text.slice(0, field.cursorPosition).lastIndexOf(",") + 1 : 0
	}

	function valueEnd() {
		var end = multiple ? field.text.indexOf(",", field.cursorPosition) : -1
		return end < 0 ? field.text.length : end
	}

	function findMatches() {
		// an automatically completed rest is behind the cursor
		var typed = field.text.slice(valueStart(), field.cursorPosition).trim().toLowerCase()
		var words = typed.split(/[\s,]+/).filter(word => word !== "")
		if (words.length === 0)
			return []
		var present = multiple ? (field.text.slice(0, valueStart()) + field.text.slice(valueEnd())).toLowerCase().split(",").map(value => value.trim()) : []
		// best matches first: same start, then words with the same start, then the others
		var ranked = [[], [], []]
		for (var i = 0; i < values.length; i++) {
			var value = values[i].toLowerCase()
			if (value === typed || present.includes(value) || !words.every(word => value.includes(word)))
				continue
			var starts = value.split(/[\s,]+/)
			ranked[value.startsWith(typed) ? 0 : words.every(word => starts.some(start => start.startsWith(word))) ? 1 : 2].push(values[i])
		}
		return ranked[0].concat(ranked[1], ranked[2]).slice(0, 3)
	}

	function pick(value) {
		var before = field.text.slice(0, valueStart()).trim()
		if (before !== "")
			before += " "
		var after = field.text.slice(valueEnd())
		matches = []
		picked(before + value + after)
		field.cursorPosition = before.length + value.length
	}

	y: parent.height
	margins: Kirigami.Units.smallSpacing // keeps the popup inside of the window
	width: rootItem.width - 2 * margins
	padding: 1
	closePolicy: Popup.NoAutoClose
	visible: matches.length > 0 && field.activeFocus && !(parent.popup && parent.popup.visible)

	Connections {
		target: field
		function onTextEdited() { matches = findMatches() }
		function onActiveFocusChanged() { matches = [] }
	}
	// scroll the field up far enough
	Binding {
		target: field
		property: "spaceBelow"
		value: 9 * Kirigami.Units.gridUnit
	}

	contentItem: Column {
		Repeater {
			model: matches
			delegate: ItemDelegate {
				objectName: "suggestion" + index
				width: suggestions.availableWidth
				focusPolicy: Qt.NoFocus // the field would lose its focus and close the popup
				contentItem: Text {
					text: modelData
					color: subsurfaceTheme.textColor
					font.pointSize: subsurfaceTheme.smallPointSize
					wrapMode: Text.WordWrap
					maximumLineCount: 2
					elide: Text.ElideRight
				}
				onClicked: pick(modelData)
			}
		}
	}

	background: Rectangle {
		border.color: subsurfaceTheme.darkerPrimaryColor
		color: subsurfaceTheme.backgroundColor
		radius: Kirigami.Units.smallSpacing
	}
}
