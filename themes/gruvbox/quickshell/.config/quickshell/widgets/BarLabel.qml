// A clickable piece of bar text that brightens on hover, with an
// optional nerd font `icon` in front that keeps its own `iconColor`.
// The building block for every interactive bar widget.

import QtQuick
import qs

MouseArea {
    id: root

    property alias text: label.text
    property string icon
    property color iconColor: color
    property color color: Theme.fg
    property color hoverColor: Theme.fg0
    property int padding: 14
    // if set, the text always takes up at least this string's width, so a
    // changing value (3% -> 100%) doesn't resize the bar
    property string widthText

    implicitWidth: content.implicitWidth + 2 * padding
    implicitHeight: Theme.barHeight
    hoverEnabled: true

    TextMetrics {
        id: widest
        font: label.font
        text: root.widthText
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        StyledText {
            visible: root.icon !== ""
            text: root.icon
            color: root.iconColor
        }

        StyledText {
            id: label
            visible: text !== ""
            width: Math.max(implicitWidth, widest.advanceWidth)
            color: root.containsMouse ? root.hoverColor : root.color
        }
    }
}
