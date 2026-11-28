// 24-hour HH:MM clock. Minute precision, so it only wakes once a minute.
// Click for the calendar.

import Quickshell
import QtQuick

BarPill {
    id: root

    active: popup.visible
    onClicked: popup.visible = !popup.visible

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    PillLabel {
        text: Qt.formatDateTime(clock.date, "HH:mm")
    }

    CalendarPopup {
        id: popup
        anchor.item: root
        now: clock.date
    }
}
