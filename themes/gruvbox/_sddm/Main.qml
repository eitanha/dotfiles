// gruvbox's login screen: a gruvbox-light poster. A big clock and the login
// form on the left, the wallpaper's hat-man sun (emblem.png, cut out of
// ../cever.png) rising out of a perspective frame on the right. Installed as
// an SDDM theme by `theme set gruvbox` (lib/dotfiles.py install_sddm).

import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: pal.bg

    // the layout is drawn on a 1920x1080 grid, scaled to fit and centered
    readonly property real s: Math.min(width / 1920, height / 1080)
    readonly property real y0: (height - 1080 * s) / 2
    readonly property string family: electro.status === FontLoader.Ready ? electro.name : "Liberation Sans"
    property bool busy: false
    property bool failed: false

    QtObject {
        id: pal
        readonly property color bg: "#fbf1c7"       // gruvbox light bg0
        readonly property color shade: "#ebdbb2"    // bg1
        readonly property color field: "#d5c4a1"    // bg2
        readonly property color fg: "#282828"
        readonly property color fg1: "#3c3836"
        readonly property color dim: "#7c6f64"
        readonly property color red: "#cc241d"
    }

    FontLoader { id: electro; source: "Electroharmonix.otf" }

    function logIn() {
        if (busy || user.text === "")
            return
        busy = true
        failed = false
        sddm.login(user.text, password.text, session.currentIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.failed = true
            password.clear()
            password.forceActiveFocus()
            shake.restart()
        }
        function onLoginSucceeded() { root.busy = false }
    }

    // --- the left column: clock, form, power, session ---------------------------

    Item {
        id: column
        width: 384 * root.s
        height: 1080 * root.s
        x: Math.round(root.width * 0.2 - width / 2)
        y: root.y0

        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: 150 * root.s
            font.family: root.family
            font.pixelSize: 150 * root.s
            color: pal.fg
        }

        Text {
            id: day
            anchors.horizontalCenter: parent.horizontalCenter
            y: 318 * root.s
            font.family: root.family
            font.pixelSize: 30 * root.s
            font.capitalization: Font.AllUppercase
            color: pal.fg
        }

        Item {
            id: form
            y: 572 * root.s
            width: parent.width
            height: 174 * root.s

            Field {
                id: user
                s: root.s; pal: pal; family: root.family
                width: parent.width
                icon: "user"
                placeholder: "Username"
                text: userModel.lastUser
                onAccepted: password.forceActiveFocus()
                KeyNavigation.tab: password
            }

            Field {
                id: password
                s: root.s; pal: pal; family: root.family
                y: 54 * root.s
                width: parent.width
                icon: "lock"
                placeholder: "Password"
                echoMode: TextInput.Password
                onAccepted: root.logIn()
                onTextChanged: if (text !== "") root.failed = false
                KeyNavigation.tab: login
            }

            Text {
                id: statusText
                anchors.horizontalCenter: parent.horizontalCenter
                y: 102 * root.s
                font.family: root.family
                font.pixelSize: 13 * root.s
                font.capitalization: Font.AllUppercase
                color: pal.red
                text: root.failed ? "Login failed" : keyboard.capsLock ? "Caps lock is on" : ""
            }

            FocusScope {
                id: login
                y: 138 * root.s
                width: parent.width
                height: 36 * root.s
                activeFocusOnTab: true
                KeyNavigation.tab: powerRow.children[0]

                readonly property bool lit: loginMouse.containsMouse || activeFocus

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: login.lit ? pal.red : pal.fg1
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                Text {
                    anchors.centerIn: parent
                    text: root.busy ? "Logging in" : "Login"
                    font.family: root.family
                    font.pixelSize: 16 * root.s
                    font.capitalization: Font.AllUppercase
                    color: pal.bg
                }
                MouseArea {
                    id: loginMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.logIn()
                }
                Keys.onSpacePressed: root.logIn()
                Keys.onReturnPressed: root.logIn()
                Keys.onEnterPressed: root.logIn()
            }

            // wrong password: the form shakes its head
            SequentialAnimation {
                id: shake
                loops: 2
                NumberAnimation { target: form; property: "x"; to: -12 * root.s; duration: 45 }
                NumberAnimation { target: form; property: "x"; to: 12 * root.s; duration: 90 }
                NumberAnimation { target: form; property: "x"; to: 0; duration: 45 }
            }
        }

        Row {
            id: powerRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: 878 * root.s
            spacing: 6 * root.s

            PowerButton {
                s: root.s; pal: pal; family: root.family
                icon: "power"; text: "Shutdown"
                visible: sddm.canPowerOff
                onClicked: sddm.powerOff()
            }
            PowerButton {
                s: root.s; pal: pal; family: root.family
                icon: "reboot"; text: "Reboot"
                visible: sddm.canReboot
                onClicked: sddm.reboot()
            }
            PowerButton {
                s: root.s; pal: pal; family: root.family
                icon: "suspend"; text: "Suspend"
                visible: sddm.canSuspend
                onClicked: sddm.suspend()
            }
            PowerButton {
                s: root.s; pal: pal; family: root.family
                icon: "hibernate"; text: "Hibernate"
                visible: sddm.canHibernate
                onClicked: sddm.hibernate()
            }
        }

        SessionPicker {
            id: session
            s: root.s; pal: pal; family: root.family
            anchors.horizontalCenter: parent.horizontalCenter
            y: 998 * root.s
            model: sessionModel
            currentIndex: sessionModel.lastIndex
            KeyNavigation.tab: user
        }
    }

    // --- the right side: the sun in a perspective frame -------------------------

    Item {
        id: art
        readonly property real side: 660 * root.s
        width: side
        height: side
        x: Math.round(root.width * 0.69 - side / 2)
        y: Math.round(root.y0 + 540 * root.s - side / 2)

        // a print's offset shadow
        Rectangle {
            x: 26 * root.s
            y: 26 * root.s
            width: art.side
            height: art.side
            color: pal.shade
        }

        Rectangle { anchors.fill: parent; color: pal.bg }

        // a tunnel of squares receding to a vanishing point above center
        Canvas {
            id: tunnel
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onPaint: {
                const g = getContext("2d")
                const w = width, s = root.s
                const vx = w / 2, vy = w * 0.44
                // depth d in [0, 1): a square shrunk toward (vx, vy)
                const ring = d => [vx * d, vy * d, w - (w - vx) * d - vx * d, w - (w - vy) * d - vy * d]
                const depths = [0, 0.03, 0.2, 0.36, 0.5, 0.61, 0.7, 0.77]
                g.reset()
                g.strokeStyle = pal.fg1
                g.lineJoin = "miter"
                depths.forEach((d, i) => {
                    const [x, y, rw, rh] = ring(d)
                    g.lineWidth = (i === 0 ? 4 : 1.5) * s
                    g.strokeRect(x, y, rw, rh)
                })
                // rays from the frame to the innermost square
                const inner = depths[depths.length - 1], n = 6
                g.lineWidth = 1.5 * s
                g.beginPath()
                for (let i = 0; i <= n; i++) {
                    const t = i / n
                    for (const [px, py] of [[t * w, 0], [t * w, w], [0, t * w], [w, t * w]]) {
                        const ox = px + (vx - px) * depths[1], oy = py + (vy - py) * depths[1]
                        g.moveTo(ox, oy)
                        g.lineTo(px + (vx - px) * inner, py + (vy - py) * inner)
                    }
                }
                g.stroke()
            }
        }

        // the sun and the hat-man, rising from the frame's bottom edge
        Image {
            source: "emblem.png"
            width: art.side * 0.72
            height: width * sourceSize.height / sourceSize.width
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -2 * root.s
            mipmap: true
            smooth: true
        }
    }

    // --- clock ------------------------------------------------------------------

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = new Date()
            clock.text = Qt.formatTime(now, "HH:mm")
            day.text = Qt.formatDate(now, "dddd d")
        }
    }

    Component.onCompleted: (user.text === "" ? user : password).forceActiveFocus()
}
