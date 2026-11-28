// The Start menu: a raised window above the Start button with the
// vertical banner on the left, a search field, the installed apps and the
// session items. Type to filter, Up/Down to move, Enter to launch, Esc
// (or a click outside) to close.

import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Templates as T
import qs
import qs.services

// a layer-shell panel rather than a popup: a popup may only grab the
// keyboard in answer to a click, and this also opens from a keybind (IPC)
PanelWindow {
    id: root

    required property var barWindow

    property string query: ""
    property int current: 0

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var matches: {
        const q = query.trim().toLowerCase();
        if (q === "")
            return apps;
        return apps.filter(e => [e.name, e.genericName, ...(e.keywords ?? [])]
            .some(s => (s ?? "").toLowerCase().includes(q)));
    }

    readonly property var session: [
        ["Lock...", "system-lock-screen", ["sh", "-c", "pidof hyprlock || hyprlock"]],
        ["Log Off...", "system-log-out", ["uwsm", "stop"]],
        ["Restart...", "system-reboot", ["systemctl", "reboot"]],
        ["Shut Down...", "system-shutdown", ["systemctl", "poweroff"]],
    ]

    readonly property int rowHeight: 18 * Theme.u
    readonly property int visibleRows: 12

    // bottom-left, just above the taskbar
    screen: barWindow?.screen ?? null   // the bar window is attached a moment after creation
    anchors {
        bottom: true
        left: true
    }
    exclusionMode: ExclusionMode.Ignore
    margins.bottom: Theme.barHeight - Theme.u
    margins.left: 2 * Theme.u
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "startmenu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: false
    color: "transparent"


    implicitWidth: 180 * Theme.u
    implicitHeight: frame.inset * 2 + field.height + 4 * Theme.u
        + rowHeight * visibleRows + separator.height + rowHeight * session.length

    Connections {
        target: Popups
        function onCurrentChanged(): void {
            if (Popups.current !== root)
                root.visible = false;
        }
    }

    onVisibleChanged: {
        if (visible) {
            Popups.opened(root, root.barWindow);
            input.text = "";
            query = "";
            current = 0;
            input.forceActiveFocus();
        }
    }
    onQueryChanged: current = 0

    function launch(entry: DesktopEntry): void {
        visible = false;
        entry.execute();
    }

    Bevel {
        id: frame
        anchors.fill: parent
        style: "window"

        // the banner, as in the original: shadow gray, the name in a heavy
        // sans (not the pixel UI font) in face gray, running bottom to top
        Rectangle {
            id: banner
            width: 16 * Theme.u
            height: parent.height
            color: Theme.shadow

            Text {
                // rotated: x runs up the banner
                transformOrigin: Item.TopLeft
                rotation: -90
                x: (banner.width - height) / 2
                y: banner.height - 4 * Theme.u
                text: "Linix"
                color: Theme.face
                font.family: Theme.bannerFontName
                font.weight: Font.Black
                font.pixelSize: 12 * Theme.u
                // tight box, so the cap height centers in the banner
                height: font.pixelSize
                verticalAlignment: Text.AlignVCenter
            }
        }

        Column {
            x: banner.width
            width: parent.width - banner.width

            Item {
                width: parent.width
                height: field.height + 4 * Theme.u

                // sunken white search field
                Bevel {
                    id: field
                    x: 2 * Theme.u
                    y: 2 * Theme.u
                    width: parent.width - 4 * Theme.u
                    height: 18 * Theme.u
                    style: "sunken"
                    face: Theme.fieldBg
                    padding: 2 * Theme.u

                    TextInput {
                        id: input
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontName
                        font.pixelSize: Theme.fontSize
                        color: Theme.text
                        selectionColor: Theme.selection
                        selectedTextColor: Theme.selectionText
                        clip: true
                        text: root.query
                        onTextEdited: root.query = text

                        Keys.onPressed: event => {
                            const n = root.matches.length;
                            if (event.key === Qt.Key_Escape) {
                                root.visible = false;
                            } else if (event.key === Qt.Key_Down && n > 0) {
                                root.current = (root.current + 1) % n;
                            } else if (event.key === Qt.Key_Up && n > 0) {
                                root.current = (root.current - 1 + n) % n;
                            } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && n > 0) {
                                root.launch(root.matches[root.current]);
                            } else {
                                return;
                            }
                            event.accepted = true;
                        }

                        WinText {
                            visible: input.text === ""
                            anchors.fill: parent
                            text: "Type to search programs"
                            color: Theme.textDisabled
                        }
                    }
                }
            }

            // the apps, with a Win95 scroll bar down the right
            Item {
                width: parent.width
                height: root.rowHeight * root.visibleRows

                ListView {
                    id: list
                    width: parent.width - scrollBar.width
                    height: parent.height
                    clip: true
                    model: root.matches
                    currentIndex: root.current
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    T.ScrollBar.vertical: scrollBar

                    delegate: MenuItem {
                        required property var modelData
                        required property int index
                        width: list.width
                        height: root.rowHeight
                        text: modelData.name
                        icon: modelData.icon
                        highlighted: index === root.current
                        onContainsMouseChanged: if (containsMouse) root.current = index
                        onClicked: root.launch(modelData)
                    }

                    WinText {
                        visible: root.matches.length === 0
                        anchors.centerIn: parent
                        text: "No programs found."
                        color: Theme.textDisabled
                    }
                }

                // same as the System Monitor's: a light track with a raised thumb
                T.ScrollBar {
                    id: scrollBar
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 12 * Theme.u
                    padding: 0
                    policy: T.ScrollBar.AlwaysOn
                    minimumSize: 0.1

                    background: Rectangle {
                        color: Theme.light
                    }
                    contentItem: Bevel {
                        style: "raised"
                    }

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                }
            }

            // etched separator: shadow over white
            Item {
                id: separator
                width: parent.width
                height: 6 * Theme.u

                Rectangle {
                    x: Theme.u
                    y: 2 * Theme.u
                    width: parent.width - 2 * Theme.u
                    height: Theme.u
                    color: Theme.shadow
                }
                Rectangle {
                    x: Theme.u
                    y: 3 * Theme.u
                    width: parent.width - 2 * Theme.u
                    height: Theme.u
                    color: Theme.white
                }
            }

            Repeater {
                model: root.session

                MenuItem {
                    required property var modelData
                    width: parent.width
                    height: root.rowHeight
                    text: modelData[0]
                    icon: modelData[1]
                    onClicked: {
                        root.visible = false;
                        Quickshell.execDetached(modelData[2]);
                    }
                }
            }
        }
    }
}
