// gruvbox's login screen: a getty-style console login in gruvbox dark. On the
// left the wallpaper's hat-man sun as ASCII art (art.js), on the right a big
// tty-clock over a rounded console box:
//
//   ╭─ login ────────────────────────╮
//   │ Username: blahberi             │
//   │ Password: ********█            │
//   │ Session:  ‹ Hyprland ›         │
//   ╰─ F1 shutdown  F2 reboot  ... ──╯
//
// Installed as an SDDM theme by `theme set gruvbox` (lib/dotfiles.py install_sddm).

import QtQuick
import "art.js" as Art

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: pal.bg

    // the layout is drawn on a 1920x1080 grid, scaled to fit and centered
    readonly property real s: Math.min(width / 1920, height / 1080)
    readonly property real y0: (height - 1080 * s) / 2
    readonly property string mono: "JetBrains Mono"
    // JetBrains Mono's coding ligatures off: its `***` lifts the middle star
    readonly property var noLigatures: ({ "liga": 0, "calt": 0 })
    // whole pixel sizes: fractional ones render glyphs unevenly (one * taller than the next)
    readonly property int fontSize: Math.round(20 * s)
    readonly property real cw: cell.advanceWidth          // one character cell
    property bool busy: false
    property bool failed: false

    QtObject {
        id: pal
        readonly property color bg: "#282828"
        readonly property color bg1: "#3c3836"
        readonly property color bg2: "#504945"
        readonly property color fg: "#ebdbb2"
        readonly property color gray: "#928374"
        readonly property color red: "#fb4934"
        readonly property color green: "#b8bb26"
        readonly property color yellow: "#fabd2f"
        readonly property color aqua: "#8ec07c"
        readonly property color orange: "#d65d0e"
    }

    // TextMetrics, not FontMetrics.advanceWidth(): a method call in a binding isn't
    // re-run when the font changes, so it'd stay at the size the greeter started at
    TextMetrics { id: cell; font.family: root.mono; font.pixelSize: root.fontSize; text: "m" }
    // where the values start, so they line up in one column after the labels
    TextMetrics { id: longestLabel; font: cell.font; text: "Username:" }
    readonly property real valueX: longestLabel.advanceWidth + root.cw

    function logIn() {
        if (busy || user.text === "")
            return
        busy = true
        failed = false
        sddm.login(user.text, password.text, session.index)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.failed = true
            password.text = ""
            password.forceActiveFocus()
        }
        function onLoginSucceeded() { root.busy = false }
    }

    // cells twice as tall as wide, the proportions the art was cut for
    component ArtLayer: Text {
        id: layer
        property var lines: []
        text: lines.join("\n")
        font.family: root.mono
        font.pixelSize: Math.round(10 * root.s)
        renderType: Text.NativeRendering
        font.features: root.noLigatures
        lineHeightMode: Text.FixedHeight
        lineHeight: Math.round(2 * artCell.advanceWidth)
        TextMetrics { id: artCell; font: layer.font; text: "m" }
    }

    component Mono: Text {
        font.family: root.mono
        font.pixelSize: root.fontSize
        renderType: Text.NativeRendering
        font.features: root.noLigatures
        color: pal.fg
    }

    // --- the poster: `cever` --------------------------------------------------

    Column {
        id: poster
        x: Math.round(root.width * 0.31 - art.width / 2)
        y: Math.round(root.y0 + 540 * root.s - height / 2)
        spacing: art.lineHeight * 0.6

        Mono {
            font.pixelSize: root.fontSize
            textFormat: Text.StyledText
            text: "<font color='" + pal.aqua + "'>~</font> <font color='" + pal.green
                  + "'>❯</font> cever"
        }

        // two layers on one grid: the sun, and the silhouette hatched in it
        Item {
            width: art.width
            height: art.height
            ArtLayer { id: art; lines: Art.sun; color: pal.red }
            ArtLayer { lines: Art.figure; color: pal.bg2 }
        }
    }

    // --- the console ------------------------------------------------------------

    Item {
        id: console_
        x: Math.round(root.width * 0.62)
        y: root.y0
        width: 46 * root.cw
        height: 1080 * root.s

        BlockClock {
            id: clock
            y: 330 * root.s
            p: Math.round(26 * root.s)
            color: pal.yellow
            shadow: pal.orange
        }

        Mono {
            id: day
            y: clock.y + clock.height + 26 * root.s
            color: pal.gray
        }

        // the box: a rounded frame, its title and keys set into the border
        Item {
            id: box
            y: day.y + day.height + 40 * root.s
            width: parent.width
            height: lines.height + 4.5 * root.cw

            Rectangle {
                anchors.fill: parent
                radius: root.cw
                color: "transparent"
                border.width: Math.max(1, 2 * root.s)
                border.color: pal.gray
            }

            Mono {
                x: 2 * root.cw
                anchors.verticalCenter: parent.top
                leftPadding: root.cw / 2; rightPadding: root.cw / 2
                text: "login"
                color: pal.yellow
                font.bold: true
                Rectangle { anchors.fill: parent; color: pal.bg; z: -1 }
            }

            Rectangle {
                x: 2 * root.cw
                anchors.verticalCenter: parent.bottom
                width: keys.width + root.cw
                height: keys.height
                color: pal.bg
            }
            Row {
                id: keys
                x: 2.5 * root.cw
                anchors.verticalCenter: parent.bottom
                spacing: root.cw
                Key { key: "F1"; label: "shutdown"; shown: sddm.canPowerOff; onActivated: sddm.powerOff() }
                Key { key: "F2"; label: "reboot"; shown: sddm.canReboot; onActivated: sddm.reboot() }
                Key { key: "F3"; label: "suspend"; shown: sddm.canSuspend; onActivated: sddm.suspend() }
                Key { key: "F4"; label: "hibernate"; shown: sddm.canHibernate; onActivated: sddm.hibernate() }
            }

            Column {
                id: lines
                x: 2 * root.cw
                y: 2 * root.cw
                width: parent.width - 4 * root.cw
                spacing: root.fontSize * 0.45

                Prompt {
                    id: user
                    label: "Username:"
                    text: userModel.lastUser
                    onAccepted: password.forceActiveFocus()
                    KeyNavigation.tab: password
                }
                Prompt {
                    id: password
                    label: "Password:"
                    echoMode: TextInput.Password
                    onAccepted: root.logIn()
                    onTextChanged: if (text !== "") root.failed = false
                    KeyNavigation.tab: session
                }
                Mono {
                    color: pal.red
                    text: root.busy ? "" : root.failed ? "Login incorrect"
                                     : keyboard.capsLock ? "Caps Lock is on" : ""
                    // keep the line when empty (a positioner skips a 0-width item), so the box doesn't jump
                    width: lines.width
                    height: root.fontSize * 1.3
                }

                // Session: ‹ Hyprland ›, ←/→ or a click to change it
                FocusScope {
                    id: session
                    property int index: sessionModel.lastIndex
                    property var names: []
                    width: lines.width
                    height: sessionText.height
                    activeFocusOnTab: true
                    KeyNavigation.tab: user

                    // sessionModel has no display role: read the names off a Repeater
                    Repeater {
                        model: sessionModel
                        Item {
                            required property int index
                            required property string name
                            Component.onCompleted: {
                                const names = session.names.slice()
                                names[index] = name
                                session.names = names
                            }
                        }
                    }

                    Mono { text: "Session:"; color: pal.aqua }
                    // ‹    name    ›: the arrows stay put at both ends of the line, the
                    // name is centered between them (cut short with … if too long)
                    Item {
                        id: sessionText
                        x: root.valueX
                        width: session.width - x
                        height: sessionName.height
                        readonly property color arrow: session.activeFocus || sessionMouse.containsMouse
                                                       ? pal.yellow : pal.gray
                        Mono { id: leftArrow; text: "‹"; color: sessionText.arrow }
                        Mono {
                            id: sessionName
                            x: leftArrow.width + root.cw
                            width: parent.width - 2 * x
                            horizontalAlignment: Text.AlignHCenter
                            text: session.names[session.index] ?? ""
                            elide: Text.ElideRight
                        }
                        Mono { anchors.right: parent.right; text: "›"; color: sessionText.arrow }
                    }
                    MouseArea {
                        id: sessionMouse
                        anchors.fill: sessionText
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => session.step(event.button === Qt.RightButton ? -1 : 1)
                    }
                    function step(by) {
                        if (names.length > 0)
                            index = (index + by + names.length) % names.length
                    }
                    Keys.onLeftPressed: step(-1)
                    Keys.onRightPressed: step(1)
                    Keys.onReturnPressed: root.logIn()
                    Keys.onEnterPressed: root.logIn()
                }
            }
        }
    }

    // `label: text█`, the block cursor blinking on the focused line
    component Prompt: FocusScope {
        id: prompt
        property string label
        property alias text: input.text
        property alias echoMode: input.echoMode
        signal accepted()
        width: lines.width
        height: input.height
        activeFocusOnTab: true

        Mono {
            id: labelText
            text: prompt.label
            color: pal.aqua
        }
        TextInput {
            id: input
            focus: true
            x: root.valueX
            width: prompt.width - x
            clip: true
            font.family: root.mono
            font.pixelSize: root.fontSize
            renderType: Text.NativeRendering
            font.features: root.noLigatures
            color: pal.fg
            selectionColor: pal.bg1
            selectedTextColor: pal.fg
            passwordCharacter: "*"
            selectByMouse: true
            onAccepted: prompt.accepted()
            cursorDelegate: Rectangle {
                width: root.cw
                color: pal.fg
                visible: input.activeFocus
                opacity: blink.on ? 1 : 0
            }
            onTextChanged: blink.restart()
            onCursorPositionChanged: blink.restart()
            Timer {
                id: blink
                property bool on: true
                interval: 530
                repeat: true
                running: input.activeFocus
                onRunningChanged: on = true
                onTriggered: on = !on
                function restart() { on = true; if (running) { stop(); start() } }
            }
        }
    }

    // `F1 shutdown`: the key also works from the keyboard
    component Key: Text {
        id: k
        property string key
        property string label
        property bool shown: true
        signal activated()
        visible: shown
        font.family: root.mono
        font.pixelSize: Math.round(root.fontSize * 0.75)
        renderType: Text.NativeRendering
        font.features: root.noLigatures
        textFormat: Text.StyledText
        readonly property bool lit: keyMouse.containsMouse
        text: "<font color='" + (lit ? pal.red : pal.yellow) + "'>" + key + "</font> "
              + "<font color='" + (lit ? pal.red : pal.gray) + "'>" + label + "</font>"
        MouseArea {
            id: keyMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: k.activated()
        }
        Shortcut { sequence: k.key; enabled: k.shown; onActivated: k.activated() }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = new Date()
            clock.text = Qt.formatTime(now, "HH:mm")
            day.text = Qt.formatDate(now, "dddd, d MMMM yyyy")
        }
    }

    Component.onCompleted: (user.text === "" ? user : password).forceActiveFocus()
}
