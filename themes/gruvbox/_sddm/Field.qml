// A pill-shaped text field: an icon on the left, the text centered,
// outlined when focused.

import QtQuick

FocusScope {
    id: field
    property real s: 1
    property QtObject pal
    property string family
    property string icon
    property string placeholder
    property alias text: input.text
    property alias echoMode: input.echoMode
    signal accepted()

    implicitHeight: 36 * s
    activeFocusOnTab: true

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: field.pal.field
        border.width: field.activeFocus ? 2 * field.s : 0
        border.color: field.pal.fg1
    }

    Icon {
        x: 16 * field.s
        width: 18 * field.s
        height: width
        anchors.verticalCenter: parent.verticalCenter
        name: field.icon
        color: field.pal.fg1
        stroke: 2
    }

    Text {
        anchors.centerIn: parent
        visible: input.text === ""
        text: field.placeholder
        font.family: field.family
        font.pixelSize: 15 * field.s
        font.capitalization: Font.AllUppercase
        color: field.pal.dim
    }

    TextInput {
        id: input
        focus: true
        anchors.fill: parent
        anchors.leftMargin: 48 * field.s
        anchors.rightMargin: 48 * field.s
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font.family: field.family
        font.pixelSize: 15 * field.s
        font.letterSpacing: echoMode === TextInput.Password ? 2 * field.s : 0
        color: field.pal.fg
        selectionColor: field.pal.fg1
        selectedTextColor: field.pal.bg
        passwordCharacter: "•"
        selectByMouse: true
        onAccepted: field.accepted()
        cursorDelegate: Rectangle {
            width: 2 * field.s
            color: field.pal.red
            visible: input.activeFocus && input.cursorVisible
        }
    }

    function clear() { input.clear() }
}
