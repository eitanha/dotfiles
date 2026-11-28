// "Date/Time Properties", opened from the tray clock: a month calendar
// (arrows or the scroll wheel change month, clicking the month name goes
// back to today) beside an analog clock. Reopening starts on this month.

import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

WinPopup {
    id: popup

    title: "Date/Time Properties"
    icon: "preferences-system-time"
    contentWidth: 240 * Theme.u

    property date now                   // set by the clock
    property int offset: 0              // months away from the current one

    readonly property var locale: Qt.locale()
    readonly property date viewMonth: new Date(now.getFullYear(), now.getMonth() + offset, 1)

    // 6 full weeks from the locale's first weekday: the grid never changes height
    readonly property var days: {
        const lead = (viewMonth.getDay() - locale.firstDayOfWeek + 7) % 7;
        return Array.from({ length: 42 }, (_, i) =>
            new Date(viewMonth.getFullYear(), viewMonth.getMonth(), 1 - lead + i));
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate();
    }

    onVisibleChanged: if (visible) offset = 0

    // the tray clock ticks per minute; this one per second, only while open
    SystemClock {
        id: seconds
        precision: SystemClock.Seconds
        enabled: popup.visible
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 3 * Theme.u

        GroupBox {
            title: "Date"
            Layout.alignment: Qt.AlignTop

            // one month per notch; touchpads send many small deltas
            WheelHandler {
                property real acc: 0
                onWheel: event => {
                    acc += event.angleDelta.y;
                    while (Math.abs(acc) >= 120) {
                        popup.offset += acc > 0 ? -1 : 1;
                        acc -= Math.sign(acc) * 120;
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 2 * Theme.u

                WinButton {
                    implicitWidth: 12 * Theme.u
                    implicitHeight: 12 * Theme.u
                    padding: 0
                    onClicked: popup.offset--
                    WinText { anchors.centerIn: parent; text: "<" }
                }

                // the month name: a sunken field, like the original's dropdown
                Bevel {
                    Layout.fillWidth: true
                    implicitHeight: 12 * Theme.u
                    style: "sunken"
                    face: Theme.fieldBg

                    WinText {
                        anchors.centerIn: parent
                        text: Qt.formatDate(popup.viewMonth, "MMMM yyyy")
                        color: popup.offset === 0 ? Theme.text : Theme.selection
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.offset = 0
                    }
                }

                WinButton {
                    implicitWidth: 12 * Theme.u
                    implicitHeight: 12 * Theme.u
                    padding: 0
                    onClicked: popup.offset++
                    WinText { anchors.centerIn: parent; text: ">" }
                }
            }

            Bevel {
                Layout.fillWidth: true
                implicitHeight: 2 * inset + grid.implicitHeight + 2 * padding
                style: "sunken"
                face: Theme.fieldBg
                padding: Theme.u

                GridLayout {
                    id: grid
                    anchors.fill: parent
                    columns: 7
                    columnSpacing: 0
                    rowSpacing: 0

                    // weekday initials on a face-gray header row
                    Repeater {
                        model: 7

                        Rectangle {
                            required property int index
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1    // equal columns
                            implicitHeight: 11 * Theme.u
                            color: Theme.face

                            WinText {
                                anchors.centerIn: parent
                                font.pixelSize: Theme.fontSizeSmall
                                text: popup.locale.dayName((popup.locale.firstDayOfWeek + parent.index) % 7,
                                                           Locale.ShortFormat).charAt(0)
                            }
                        }
                    }

                    Repeater {
                        model: popup.days

                        Rectangle {
                            id: cell
                            required property date modelData
                            readonly property bool today: popup.sameDay(modelData, popup.now)
                            readonly property bool inMonth: modelData.getMonth() === popup.viewMonth.getMonth()

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 11 * Theme.u
                            color: today ? Theme.selection : "transparent"

                            // the original left other months' days blank
                            WinText {
                                anchors.centerIn: parent
                                visible: cell.inMonth
                                font.pixelSize: Theme.fontSizeSmall
                                text: cell.modelData.getDate()
                                color: cell.today ? Theme.selectionText : Theme.text
                            }
                        }
                    }
                }
            }
        }

        GroupBox {
            title: "Time"
            Layout.fillWidth: false
            Layout.alignment: Qt.AlignTop

            AnalogClock {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 70 * Theme.u
                Layout.preferredHeight: 70 * Theme.u
                time: seconds.date
            }

            Bevel {
                Layout.fillWidth: true
                implicitHeight: 12 * Theme.u
                style: "sunken"
                face: Theme.fieldBg

                WinText {
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(seconds.date, "h:mm:ss AP")
                }
            }

            WinText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Theme.fontSizeSmall
                text: popup.locale.dayName(popup.now.getDay(), Locale.LongFormat)
                    + ", " + Qt.formatDate(popup.now, "MMMM d")
            }
        }
    }
}
