// The clock button, "h:mm AM". Hover for the date, click for Date/Time Properties.

import Quickshell
import QtQuick
import qs
import qs.services

WinButton {
    id: root

    implicitWidth: label.implicitWidth + 2 * (inset + padding) + 2 * Theme.u
    checked: popup.visible
    onClicked: popup.visible = !popup.visible

    Connections {
        target: TaskbarIpc
        function onPopupToggled(name: string): void {
            if (name === "calendar" && TaskbarIpc.onFocusedMonitor(root))
                popup.visible = !popup.visible;
        }
    }

    SystemClock {
        id: time
        precision: SystemClock.Minutes
    }

    WinText {
        id: label
        anchors.centerIn: parent
        text: Qt.formatDateTime(time.date, "h:mm AP")
    }

    Tooltip {
        anchor.item: root
        hovered: root.containsMouse && !popup.visible
        text: Qt.formatDateTime(time.date, "dddd, MMMM d, yyyy")
    }

    CalendarPopup {
        id: popup
        anchorItem: root
        now: time.date
    }
}
