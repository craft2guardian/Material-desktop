// Month calendar: today highlighted, arrows to change month, and a
// "Today" button to jump back. Week starts on the locale's first day.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: cal

    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()

    readonly property bool showingToday: year === today.getFullYear() && month === today.getMonth()
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7 // 0 = Sunday

    function reset() {
        year = today.getFullYear();
        month = today.getMonth();
    }

    function shift(delta) {
        const d = new Date(year, month + delta, 1);
        year = d.getFullYear();
        month = d.getMonth();
    }

    // 6 weeks x 7 days, starting on the first day of the week.
    readonly property var cells: {
        const first = new Date(year, month, 1);
        const offset = (first.getDay() - firstDay + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(year, month, 1 - offset + i);
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === month,
                isToday: d.toDateString() === today.toDateString()
            });
        }
        return out;
    }

    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            text: `${Qt.locale().standaloneMonthName(cal.month)} ${cal.year}`
            color: Theme.m3onSurface
            font.family: Theme.font
            font.pixelSize: Theme.titleMedium
            font.weight: Font.Medium
        }
        M3Button {
            visible: !cal.showingToday
            text: "Today"
            kind: "text"
            onClicked: cal.reset()
        }
        IconButton {
            icon: "chevron_left"
            onClicked: cal.shift(-1)
        }
        IconButton {
            icon: "chevron_right"
            onClicked: cal.shift(1)
        }
    }

    Grid {
        Layout.fillWidth: true
        columns: 7

        // Weekday initials
        Repeater {
            model: 7
            delegate: Text {
                required property int index
                width: cal.width / 7
                height: 24
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                // First letter of the short name ("Mon" -> "M"), as in M3 date pickers.
                text: Qt.locale().dayName((cal.firstDay + index) % 7, Locale.ShortFormat).charAt(0).toUpperCase()
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.labelMedium
                font.weight: Font.Medium
            }
        }

        // Days
        Repeater {
            model: cal.cells
            delegate: Item {
                required property var modelData
                width: cal.width / 7
                height: 32

                Rectangle {
                    anchors.centerIn: parent
                    width: 30
                    height: 30
                    radius: 15
                    color: modelData.isToday ? Theme.m3primary : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    text: modelData.day
                    color: modelData.isToday ? Theme.m3onPrimary
                        : modelData.inMonth ? Theme.m3onSurface
                        : Theme.m3outline
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                    font.weight: modelData.isToday ? Font.DemiBold : Font.Normal
                }
            }
        }
    }
}
