// A Win95 dialog title bar: solid navy, white bold caption, the "?" and "×"
// caption buttons. Dragging it moves `dragTarget`.

import QtQuick

Item {
    id: bar
    property int u: 1
    property string family
    property int fontSize: 9 * u
    property string text
    property Item dragTarget
    signal close()

    x: 3 * u
    y: 3 * u
    width: parent.width - 6 * u
    height: 18 * u

    Rectangle { anchors.fill: parent; color: "#000080" }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 3 * bar.u
        text: bar.text
        font.family: bar.family
        font.pixelSize: bar.fontSize
        font.bold: true
        color: "#ffffff"
        renderType: Text.NativeRendering
    }

    DragHandler {
        target: bar.dragTarget
        cursorShape: Qt.ArrowCursor
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 2 * bar.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2 * bar.u
        CaptionButton { glyph: "?" }
        CaptionButton { glyph: "×"; onClicked: bar.close() }
    }

    component CaptionButton: Item {
        id: cap
        property string glyph
        signal clicked()
        width: 16 * bar.u
        height: 14 * bar.u
        Rectangle { anchors.fill: parent; color: "#c0c0c0" }
        Bevel { u: bar.u; anchors.fill: parent; style: capMouse.pressed ? "pressed" : "raised" }
        Text {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: capMouse.pressed ? bar.u : 0
            anchors.verticalCenterOffset: capMouse.pressed ? bar.u : 0
            text: cap.glyph
            font.family: bar.family
            font.pixelSize: bar.fontSize
            font.bold: true
            color: "#000000"
            renderType: Text.NativeRendering
        }
        MouseArea { id: capMouse; anchors.fill: parent; onClicked: cap.clicked() }
    }
}
