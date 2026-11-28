// 24-hour HH:MM clock. Minute precision, so it only wakes once a minute.

import Quickshell
import QtQuick

StyledText {
    text: Qt.formatDateTime(clock.date, "HH:mm")

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
