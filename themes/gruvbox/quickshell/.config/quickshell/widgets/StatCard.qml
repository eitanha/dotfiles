// A card with a big headline number, a history graph and detail lines.
// `value` (0-100) picks the color; `text` defaults to it as a percent.

import QtQuick
import QtQuick.Layouts
import qs

Card {
    id: card

    property real value                 // -1 means unknown
    property string text: value < 0 ? "--" : Math.round(value) + "%"
    property list<real> history
    property real graphMax: 100
    property list<string> details

    Layout.preferredWidth: 1            // equal widths when side by side

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        StyledText {
            Layout.minimumWidth: 96
            text: card.text
            color: Theme.usageColor(card.value)
            font.pixelSize: Theme.fontSizeLarge
        }

        Graph {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            values: card.history
            max: card.graphMax
            color: Theme.usageColor(card.value)
        }
    }

    Repeater {
        model: card.details

        SmallText {
            required property string modelData
            Layout.fillWidth: true
            text: modelData
        }
    }
}
