// Notification centre: opens from the bell or the clock on the taskbar.
// Do not disturb switch, notification history grouped by app (clear one,
// an app's, or all), and a month calendar underneath.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Popout {
    id: nc

    shown: Popouts.notifications
    alignRight: true
    cardWidth: 400
    cardHeight: Math.min(780, height - 24)
    WlrLayershell.namespace: "material-desktop-notification-centre"

    onShownChanged: {
        if (shown) {
            NotificationService.markRead();
            calendar.reset();
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(clock.date, "dddd")
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.labelMedium
                }
                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(clock.date, "d MMMM")
                    color: Theme.m3onSurface
                    font.family: Theme.font
                    font.pixelSize: Theme.px(22)
                }
            }

            M3Button {
                visible: NotificationService.count > 0
                text: "Clear all"
                kind: "tonal"
                onClicked: NotificationService.clearAll()
            }
        }

        // Do not disturb
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 56
            radius: 20
            color: NotificationService.dnd ? Theme.m3secondaryContainer : Theme.m3surfaceContainerHighest
            Behavior on color { ColorAnimation { duration: Theme.durationShort } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                spacing: 12

                MaterialIcon {
                    icon: NotificationService.dnd ? "do_not_disturb_on" : "do_not_disturb_off"
                    filled: NotificationService.dnd
                    color: NotificationService.dnd ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: "Do not disturb"
                        color: NotificationService.dnd ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                        font.weight: Font.Medium
                    }
                    Text {
                        Layout.fillWidth: true
                        text: NotificationService.dnd ? "Pop-ups are silenced" : "Off"
                        color: NotificationService.dnd ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.labelMedium
                    }
                }
                M3Switch {
                    checked: NotificationService.dnd
                    onToggled: NotificationService.setDnd(!NotificationService.dnd)
                }
            }
        }

        // History
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds

            model: ScriptModel {
                values: NotificationService.history
            }

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(250) }
                    NumberAnimation { property: "x"; from: 40; to: 0; duration: Theme.ms(350); easing.type: Easing.OutQuint }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(180) }
                    NumberAnimation { property: "x"; to: list.width * 0.5; duration: Theme.ms(200); easing.type: Easing.InCubic }
                }
            }
            displaced: Transition {
                NumberAnimation { property: "y"; duration: Theme.ms(300); easing.type: Easing.OutQuint }
            }

            delegate: ColumnLayout {
                id: entry

                required property var modelData
                required property int index
                readonly property string app: NotificationService.appName(modelData)
                // First of its app's group? Then show the group header.
                readonly property bool firstOfGroup: index === 0
                    || NotificationService.appName(NotificationService.history[index - 1] ?? null) !== app

                width: list.width
                spacing: 6

                RowLayout {
                    visible: entry.firstOfGroup
                    Layout.fillWidth: true
                    Layout.topMargin: entry.index === 0 ? 0 : 8
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        text: entry.app
                        elide: Text.ElideRight
                        color: Theme.m3primary
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                        font.weight: Font.Medium
                    }
                    M3Button {
                        implicitHeight: 32
                        text: "Clear"
                        kind: "text"
                        onClicked: NotificationService.clearApp(entry.app)
                    }
                }

                NotificationCard {
                    Layout.fillWidth: true
                    notification: entry.modelData
                    showApp: false
                    onCloseClicked: NotificationService.dismiss(entry.modelData)
                }
            }

            // Empty state
            ColumnLayout {
                anchors.centerIn: parent
                visible: list.count === 0
                spacing: 8
                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    icon: "notifications_none"
                    size: 40
                    color: Theme.m3onSurfaceVariant
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No notifications"
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.m3outlineVariant
        }

        CalendarView {
            id: calendar
            Layout.fillWidth: true
            today: clock.date
        }
    }
}
