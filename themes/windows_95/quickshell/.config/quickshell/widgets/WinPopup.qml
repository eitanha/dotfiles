// A small Win95 window hanging above a taskbar item (set `anchorItem`):
// raised frame, navy title bar with an icon, title and close button, and
// a column of children. A click outside (except on the taskbar) closes it,
// and so does opening another popup.
//
// A layer-shell panel, not a PopupWindow: Hyprland's focus grab doesn't
// whitelist popup surfaces, so it ate the first click inside one.

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

PanelWindow {
    id: root

    property string title
    property string icon
    property int contentWidth: 200 * Theme.u
    default property alias content: body.data
    required property Item anchorItem
    readonly property var barWindow: anchorItem.QsWindow.window

    // above the item, right edges aligned, growing up and to the left;
    // placed when shown (item positions aren't bindable across windows)
    screen: barWindow?.screen ?? null
    anchors {
        bottom: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "taskbar-popup"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: false
    color: "transparent"

    implicitWidth: contentWidth
    implicitHeight: 2 * frame.inset + titleBar.height + body.implicitHeight + 8 * Theme.u

    onVisibleChanged: {
        if (!visible)
            return;
        const pos = anchorItem.mapToItem(null, 0, 0);
        margins.right = barWindow.width - (pos.x + anchorItem.width);
        margins.bottom = barWindow.height - pos.y + 6 * Theme.u;
        Popups.opened(root, barWindow);
    }

    Connections {
        target: Popups
        function onCurrentChanged(): void {
            if (Popups.current !== root)
                root.visible = false;
        }
    }


    Bevel {
        id: frame
        anchors.fill: parent

        style: "window"
        padding: Theme.u

        Rectangle {
            id: titleBar
            width: parent.width
            height: 14 * Theme.u
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.titleActive }
                GradientStop { position: 1; color: Theme.titleActiveEnd }
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: Theme.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2 * Theme.u

                AppIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.icon !== ""
                    size: 8 * Theme.u
                    name: root.icon
                }

                WinText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.title
                    color: Theme.white
                    font.bold: true
                }
            }

            WinButton {
                anchors.right: parent.right
                anchors.rightMargin: Theme.u
                anchors.verticalCenter: parent.verticalCenter
                width: 8 * Theme.u + 4 * Theme.u
                height: 7 * Theme.u + 4 * Theme.u
                padding: 0
                onClicked: root.visible = false

                CloseGlyph {
                    anchors.centerIn: parent
                }
            }
        }

        ColumnLayout {
            id: body
            anchors {
                top: titleBar.bottom
                left: parent.left
                right: parent.right
                margins: 3 * Theme.u
            }
            spacing: 3 * Theme.u
        }
    }
}
