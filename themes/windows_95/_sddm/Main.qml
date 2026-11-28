// windows_95's login screen: Windows 95's "Welcome to Windows" logon dialog
// on the teal desktop. Installed as an SDDM theme by `theme set windows_95`
// (lib/dotfiles.py install_sddm); colors are the quickshell bar's palette.

import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#008080"

    // one Win95 pixel in real pixels: whole numbers keep the bevels crisp
    readonly property int u: Math.max(1, Math.round(height / 720))
    readonly property string family: w95fa.status === FontLoader.Ready ? w95fa.name : "Liberation Sans"
    readonly property int fontSize: 9 * u
    property bool busy: false

    FontLoader { id: w95fa; source: "W95FA.otf" }

    function logIn() {
        if (busy || user.text === "")
            return
        busy = true
        sddm.login(user.text, password.text, session.currentIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            password.clear()
            error.visible = true
            errorOk.forceActiveFocus()
        }
        function onLoginSucceeded() { root.busy = false }
    }

    // --- Welcome to Windows ---------------------------------------------------

    Item {
        id: dialog
        width: 400 * root.u
        height: 174 * root.u
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        enabled: !error.visible

        Rectangle { anchors.fill: parent; color: "#c0c0c0" }
        Bevel { u: root.u; anchors.fill: parent; style: "window" }

        TitleBar {
            id: title
            u: root.u
            family: root.family
            fontSize: root.fontSize
            text: "Welcome to Windows"
            dragTarget: dialog
            onClose: password.clear()
        }

        Image {
            x: 12 * root.u; y: 34 * root.u
            width: 32 * root.u; height: 32 * root.u
            source: "keys.png"
            smooth: false
        }

        Label95 {
            x: 56 * root.u; y: 34 * root.u
            width: 244 * root.u
            wrapMode: Text.WordWrap
            text: "Type a user name and password to log on to Windows."
        }

        Label95 { x: 56 * root.u; y: 70 * root.u; text: "<u>U</u>ser name:" }
        Field95 {
            id: user
            u: root.u; family: root.family; fontSize: root.fontSize
            x: 130 * root.u; y: 66 * root.u; width: 170 * root.u
            text: userModel.lastUser
            onAccepted: password.forceActiveFocus()
            KeyNavigation.tab: password
        }

        Label95 { x: 56 * root.u; y: 96 * root.u; text: "<u>P</u>assword:" }
        Field95 {
            id: password
            u: root.u; family: root.family; fontSize: root.fontSize
            x: 130 * root.u; y: 92 * root.u; width: 170 * root.u
            echoMode: TextInput.Password
            onAccepted: root.logIn()
            KeyNavigation.tab: session
        }

        Label95 { x: 56 * root.u; y: 122 * root.u; text: "<u>L</u>og on to:" }
        Combo95 {
            id: session
            u: root.u; family: root.family; fontSize: root.fontSize
            x: 130 * root.u; y: 118 * root.u; width: 170 * root.u
            model: sessionModel
            currentIndex: sessionModel.lastIndex
            KeyNavigation.tab: ok
        }

        Column {
            x: dialog.width - width - 11 * root.u
            y: 32 * root.u
            spacing: 6 * root.u
            Button95 {
                id: ok
                u: root.u; family: root.family; fontSize: root.fontSize
                text: "OK"
                isDefault: true
                enabled: !root.busy
                onClicked: root.logIn()
                KeyNavigation.tab: cancel
            }
            Button95 {
                id: cancel
                u: root.u; family: root.family; fontSize: root.fontSize
                text: "Cancel"
                onClicked: { password.clear(); password.forceActiveFocus() }
                KeyNavigation.tab: shutDown
            }
            Item { width: 1; height: 8 * root.u }
            Button95 {
                id: shutDown
                u: root.u; family: root.family; fontSize: root.fontSize
                text: "<u>S</u>hut Down"
                visible: sddm.canPowerOff
                onClicked: sddm.powerOff()
                KeyNavigation.tab: restart
            }
            Button95 {
                id: restart
                u: root.u; family: root.family; fontSize: root.fontSize
                text: "<u>R</u>estart"
                visible: sddm.canReboot
                onClicked: sddm.reboot()
                KeyNavigation.tab: user
            }
        }

        // keep the session list above the buttons when it's open
        Component.onCompleted: session.z = 10
    }

    // --- the wrong-password message box ----------------------------------------

    Item {
        id: error
        visible: false
        width: 320 * root.u
        height: 100 * root.u
        x: Math.round((root.width - width) / 2)
        y: dialog.y + 40 * root.u

        Rectangle { anchors.fill: parent; color: "#c0c0c0" }
        Bevel { u: root.u; anchors.fill: parent; style: "window" }

        TitleBar {
            u: root.u
            family: root.family
            fontSize: root.fontSize
            text: "Error"
            dragTarget: error
            onClose: error.dismiss()
        }

        Image {
            x: 14 * root.u; y: 32 * root.u
            width: 32 * root.u; height: 32 * root.u
            source: "error.png"
            smooth: false
        }

        Label95 {
            x: 60 * root.u; y: 34 * root.u
            width: error.width - 72 * root.u
            wrapMode: Text.WordWrap
            text: "The password is incorrect. Try again."
        }

        Button95 {
            id: errorOk
            u: root.u; family: root.family; fontSize: root.fontSize
            x: Math.round((error.width - width) / 2)
            y: error.height - height - 10 * root.u
            text: "OK"
            isDefault: true
            onClicked: error.dismiss()
            Keys.onEscapePressed: error.dismiss()
        }

        function dismiss() {
            visible = false
            password.forceActiveFocus()
        }
    }

    // Alt+U / Alt+P / Alt+L / Alt+S / Alt+R: the underlined letters
    Shortcut { sequence: "Alt+U"; enabled: !error.visible; onActivated: user.forceActiveFocus() }
    Shortcut { sequence: "Alt+P"; enabled: !error.visible; onActivated: password.forceActiveFocus() }
    Shortcut { sequence: "Alt+L"; enabled: !error.visible; onActivated: session.forceActiveFocus() }
    Shortcut { sequence: "Alt+S"; enabled: !error.visible && sddm.canPowerOff; onActivated: sddm.powerOff() }
    Shortcut { sequence: "Alt+R"; enabled: !error.visible && sddm.canReboot; onActivated: sddm.reboot() }

    Component.onCompleted: (user.text === "" ? user : password).forceActiveFocus()

    component Label95: Text {
        font.family: root.family
        font.pixelSize: root.fontSize
        textFormat: Text.StyledText
        color: "#000000"
        renderType: Text.NativeRendering
    }
}
