// A clickable piece of bar text that brightens on hover.
// The building block for every interactive bar widget.

import QtQuick
import qs

MouseArea {
    id: root

    property alias text: label.text
    property color color: Theme.fg
    property color hoverColor: Theme.fg0
    property int padding: 14

    implicitWidth: label.implicitWidth + 2 * padding
    implicitHeight: Theme.barHeight
    hoverEnabled: true

    StyledText {
        id: label
        anchors.centerIn: parent
        color: root.containsMouse ? root.hoverColor : root.color
    }
}
