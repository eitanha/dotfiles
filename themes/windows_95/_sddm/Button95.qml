// A Win95 push button. The default button (or the focused one) gets the
// extra black outline; it presses in while held. Space/Enter click it.

import QtQuick

FocusScope {
    id: button
    property int u: 1
    property string family
    property int fontSize: 9 * u
    property string text            // StyledText: <u>O</u>K for a mnemonic
    property bool isDefault: false
    signal clicked()

    implicitWidth: 75 * u
    implicitHeight: 23 * u
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.6

    readonly property bool down: mouse.pressed && mouse.containsMouse
    readonly property bool outlined: isDefault || activeFocus

    Rectangle {
        anchors.fill: parent
        color: "#c0c0c0"
        border.width: button.outlined ? button.u : 0
        border.color: "#000000"
    }

    Bevel {
        u: button.u
        anchors.fill: parent
        anchors.margins: button.outlined ? button.u : 0
        style: button.down ? "pressed" : "raised"
    }

    Text {
        id: label
        anchors.centerIn: parent
        // pressed: the label moves a pixel down-right, like the real thing
        anchors.horizontalCenterOffset: button.down ? button.u : 0
        anchors.verticalCenterOffset: button.down ? button.u : 0
        text: button.text
        textFormat: Text.StyledText
        font.family: button.family
        font.pixelSize: button.fontSize
        color: "#000000"
        renderType: Text.NativeRendering
    }

    // the dotted focus rectangle around the label
    Rectangle {
        visible: button.activeFocus
        anchors.fill: label
        anchors.margins: -2 * button.u
        color: "transparent"
        border.width: button.u
        border.color: "#000000"
        opacity: 0.5
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        onClicked: button.clicked()
    }

    Keys.onSpacePressed: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
}
