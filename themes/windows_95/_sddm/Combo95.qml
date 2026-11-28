// A Win95 drop-down list: a sunken box with the current item and a raised
// arrow button; the list opens below it. Up/Down change the item.

import QtQuick

FocusScope {
    id: combo
    property int u: 1
    property string family
    property int fontSize: 9 * u
    property var model
    property int currentIndex: 0
    property string currentText: ""
    property bool open: false
    // item names, filled in by the list's rows (sessionModel has no display role)
    property var names: []
    property int hoverIndex: -1

    implicitWidth: 160 * u
    implicitHeight: 20 * u
    activeFocusOnTab: true
    z: open ? 10 : 0

    Rectangle { anchors.fill: parent; color: "#ffffff" }
    Bevel { u: combo.u; anchors.fill: parent; style: "sunken" }

    Rectangle {
        // the current item: navy when the box has focus
        x: 3 * combo.u; y: 3 * combo.u
        width: arrow.x - 4 * combo.u
        height: combo.height - 6 * combo.u
        color: combo.activeFocus && !combo.open ? "#000080" : "transparent"
        Text {
            anchors.fill: parent
            anchors.leftMargin: 2 * combo.u
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: combo.currentText
            font.family: combo.family
            font.pixelSize: combo.fontSize
            color: combo.activeFocus && !combo.open ? "#ffffff" : "#000000"
            renderType: Text.NativeRendering
        }
    }

    Item {
        id: arrow
        x: combo.width - width - 2 * combo.u
        y: 2 * combo.u
        width: 16 * combo.u
        height: combo.height - 4 * combo.u
        Rectangle { anchors.fill: parent; color: "#c0c0c0" }
        Bevel { u: combo.u; anchors.fill: parent; style: arrowMouse.pressed ? "pressed" : "raised" }
        // the 7-5-3-1 pixel triangle
        Column {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: arrowMouse.pressed ? combo.u : 0
            anchors.verticalCenterOffset: arrowMouse.pressed ? combo.u : 0
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: (7 - 2 * index) * combo.u
                    height: combo.u
                    color: "#000000"
                }
            }
        }
        MouseArea { id: arrowMouse; anchors.fill: parent; onClicked: combo.toggle() }
    }

    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: arrow.width + 2 * combo.u
        onClicked: combo.toggle()
    }

    // the open list: a black-outlined white box under the field
    Rectangle {
        id: list
        visible: combo.open
        y: combo.height
        width: combo.width
        height: rows.height + 2 * combo.u
        color: "#ffffff"
        border.width: combo.u
        border.color: "#000000"
        Column {
            id: rows
            x: combo.u; y: combo.u
            width: list.width - 2 * combo.u
            Repeater {
                model: combo.model
                Rectangle {
                    id: row
                    required property int index
                    required property string name
                    // Win95: the highlight follows the mouse, else sits on the current item
                    readonly property bool lit: index === (combo.hoverIndex >= 0 ? combo.hoverIndex
                                                                                 : combo.currentIndex)
                    width: rows.width
                    height: 16 * combo.u
                    color: lit ? "#000080" : "transparent"
                    Component.onCompleted: {
                        combo.names[index] = name
                        combo.names = combo.names  // notify
                        combo.select(combo.currentIndex)
                    }
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 2 * combo.u
                        verticalAlignment: Text.AlignVCenter
                        text: row.name
                        font.family: combo.family
                        font.pixelSize: combo.fontSize
                        color: row.lit ? "#ffffff" : "#000000"
                        renderType: Text.NativeRendering
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        onContainsMouseChanged: combo.hoverIndex = containsMouse ? row.index : -1
                        onClicked: { combo.select(row.index); combo.open = false }
                    }
                }
            }
        }
    }

    function toggle() { open = !open; hoverIndex = -1; forceActiveFocus() }
    function select(i) {
        if (i < 0 || i >= names.length) return
        currentIndex = i
        currentText = names[i] ?? ""
    }

    Keys.onUpPressed: select(currentIndex - 1)
    Keys.onDownPressed: event => {
        if (event.modifiers & Qt.AltModifier) open = !open
        else select(currentIndex + 1)
    }
    Keys.onEscapePressed: event => { event.accepted = open; open = false }
    Keys.onReturnPressed: event => { event.accepted = open; open = false }
    Keys.onSpacePressed: open = !open
}
