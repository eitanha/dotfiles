// "SESSION (HYPRLAND)": click (or Space/Enter) opens the session list above
// it; Up/Down change the session directly.

import QtQuick

FocusScope {
    id: picker
    property real s: 1
    property QtObject pal
    property string family
    property var model
    property int currentIndex: 0
    property bool open: false
    // session names, filled in by the list's rows (sessionModel has no display role)
    property var names: []

    width: label.implicitWidth + 24 * s
    height: 24 * s
    activeFocusOnTab: true
    z: open ? 10 : 0

    readonly property bool lit: mouse.containsMouse || activeFocus

    Text {
        id: label
        anchors.centerIn: parent
        text: "Session (" + (picker.names[picker.currentIndex] ?? "") + ")"
        font.family: picker.family
        font.pixelSize: 13 * picker.s
        font.capitalization: Font.AllUppercase
        color: picker.lit ? picker.pal.red : picker.pal.fg1
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: picker.toggle()
    }

    // the open list: a dark card above the label
    Rectangle {
        id: list
        visible: picker.open
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top
        anchors.bottomMargin: 8 * picker.s
        width: Math.max(220 * picker.s, rows.implicitWidth + 16 * picker.s)
        height: rows.height + 16 * picker.s
        radius: 18 * picker.s
        color: picker.pal.fg1

        Column {
            id: rows
            x: 8 * picker.s
            y: 8 * picker.s
            width: list.width - 16 * picker.s
            Repeater {
                model: picker.model
                Rectangle {
                    id: row
                    required property int index
                    required property string name
                    readonly property bool lit: hover.containsMouse || index === picker.currentIndex
                    width: rows.width
                    height: 30 * picker.s
                    radius: height / 2
                    color: hover.containsMouse ? picker.pal.red : "transparent"
                    Component.onCompleted: {
                        const names = picker.names.slice()
                        names[index] = name
                        picker.names = names
                    }
                    Text {
                        anchors.centerIn: parent
                        text: row.name
                        font.family: picker.family
                        font.pixelSize: 13 * picker.s
                        font.capitalization: Font.AllUppercase
                        color: row.lit ? picker.pal.bg : picker.pal.dim
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { picker.currentIndex = row.index; picker.open = false }
                    }
                }
            }
        }
    }

    function toggle() { open = !open; forceActiveFocus() }
    function step(by) {
        if (names.length > 0)
            currentIndex = (currentIndex + by + names.length) % names.length
    }

    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onSpacePressed: toggle()
    Keys.onReturnPressed: toggle()
    Keys.onEnterPressed: toggle()
    Keys.onEscapePressed: event => { event.accepted = open; open = false }
    onActiveFocusChanged: if (!activeFocus) open = false
}
