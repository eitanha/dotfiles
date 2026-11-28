// A Win95 text box: sunken, white, black text, navy selection.

import QtQuick

FocusScope {
    id: field
    property int u: 1
    property string family
    property int fontSize: 9 * u
    property alias text: input.text
    property alias echoMode: input.echoMode
    signal accepted()

    implicitWidth: 160 * u
    implicitHeight: 20 * u
    activeFocusOnTab: true

    Rectangle { anchors.fill: parent; color: "#ffffff" }
    Bevel { u: field.u; anchors.fill: parent; style: "sunken" }

    TextInput {
        id: input
        focus: true
        anchors.fill: parent
        anchors.leftMargin: 4 * field.u
        anchors.rightMargin: 4 * field.u
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font.family: field.family
        font.pixelSize: field.fontSize
        color: "#000000"
        selectionColor: "#000080"
        selectedTextColor: "#ffffff"
        passwordCharacter: "*"
        renderType: Text.NativeRendering
        selectByMouse: true
        onAccepted: field.accepted()
        // a block caret, like the console-era fields
        cursorDelegate: Rectangle {
            width: field.u
            color: "#000000"
            visible: input.activeFocus && input.cursorVisible
        }
    }

    function selectAll() { input.selectAll() }
    function clear() { input.clear() }
}
