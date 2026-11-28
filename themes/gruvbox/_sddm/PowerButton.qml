// A power action: a line icon over its label; red on hover / focus.

import QtQuick

FocusScope {
    id: button
    property real s: 1
    property QtObject pal
    property string family
    property string icon
    property string text
    signal clicked()

    width: 84 * s
    height: 66 * s
    activeFocusOnTab: true

    readonly property color tint: mouse.containsMouse || activeFocus ? pal.red : pal.fg1

    Icon {
        id: glyph
        width: 36 * button.s
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        name: button.icon
        color: button.tint
        stroke: 1.3
        scale: mouse.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 80 } }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        text: button.text
        font.family: button.family
        font.pixelSize: 13 * button.s
        font.capitalization: Font.AllUppercase
        color: button.tint
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }

    Keys.onSpacePressed: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
}
