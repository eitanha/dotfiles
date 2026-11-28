// Calendar popup, opened from the clock: today's date, then a month
// grid. Arrows or the scroll wheel change month; clicking the month
// name jumps back to today. Reopening always starts on the current month.

import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

BarPopup {
    id: popup

    property date now                   // set by the clock
    property int offset: 0              // months away from the current one

    readonly property var locale: Qt.locale()
    readonly property date viewMonth: new Date(now.getFullYear(), now.getMonth() + offset, 1)

    // 6 full weeks starting on the locale's first weekday, so the grid
    // never changes height between months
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

    implicitWidth: 360
    onVisibleChanged: if (visible) offset = 0

    // the bar clock only ticks per minute; this one ticks per second,
    // and only while the popup is open
    SystemClock {
        id: seconds
        precision: SystemClock.Seconds
        enabled: popup.visible
    }

    // today
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        StyledText {
            text: Qt.formatDateTime(seconds.date, "HH:mm:ss")
            font.pixelSize: Theme.fontSizeLarge
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            SmallText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: popup.locale.dayName(popup.now.getDay(), Locale.LongFormat)
            }

            SmallText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: Qt.formatDate(popup.now, "d MMMM yyyy")
                color: Theme.gray
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: month.implicitHeight + 24
        color: Theme.bg1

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

        ColumnLayout {
            id: month
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            RowLayout {
                Layout.fillWidth: true

                BarLabel {
                    padding: 8
                    implicitHeight: 28
                    text: ""          // nerd font chevron left
                    color: Theme.fg2
                    onClicked: popup.offset--
                }

                BarLabel {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    text: Qt.formatDate(popup.viewMonth, "MMMM yyyy")
                    color: popup.offset === 0 ? Theme.fg : Theme.yellow
                    onClicked: popup.offset = 0
                }

                BarLabel {
                    padding: 8
                    implicitHeight: 28
                    text: ""          // nerd font chevron right
                    color: Theme.fg2
                    onClicked: popup.offset++
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 7
                columnSpacing: 0
                rowSpacing: 2

                // weekday headers
                Repeater {
                    model: 7

                    SmallText {
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1    // equal columns
                        horizontalAlignment: Text.AlignHCenter
                        text: popup.locale.dayName((popup.locale.firstDayOfWeek + index) % 7,
                                                   Locale.ShortFormat)
                        color: Theme.gray
                    }
                }

                Repeater {
                    model: popup.days

                    Item {
                        id: cell
                        required property date modelData
                        readonly property bool today: popup.sameDay(modelData, popup.now)
                        readonly property bool inMonth: modelData.getMonth() === popup.viewMonth.getMonth()

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: 32

                        Rectangle {
                            anchors.centerIn: parent
                            width: 30
                            height: 30
                            radius: width / 2
                            color: Theme.green
                            visible: cell.today
                        }

                        SmallText {
                            anchors.centerIn: parent
                            text: cell.modelData.getDate()
                            color: cell.today ? Theme.bg0 : cell.inMonth ? Theme.fg : Theme.bg2
                            font.bold: cell.today
                        }
                    }
                }
            }
        }
    }
}
