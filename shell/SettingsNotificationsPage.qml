// Settings > Notifications: Do not disturb, history, and a test button.
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: page

    Process {
        id: testNotification
        command: ["notify-send", "-a", "Material Desktop", "-A", "ok=Nice", "Test notification", "Notifications are working."]
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        PageHeader {
            Layout.fillWidth: true
            title: "Notifications"
            showBack: false
        }

        SettingsRow {
            icon: NotificationService.dnd ? "do_not_disturb_on" : "do_not_disturb_off"
            iconBg: NotificationService.dnd ? Theme.m3primary : Theme.m3surfaceContainerHighest
            iconFg: NotificationService.dnd ? Theme.m3onPrimary : Theme.m3onSurface
            title: "Do not disturb"
            subtitle: "Silence pop-ups. Notifications still collect in the notification centre, and critical alerts still show."
            selected: NotificationService.dnd
            clickable: true
            onClicked: NotificationService.setDnd(!NotificationService.dnd)

            M3Switch {
                checked: NotificationService.dnd
                onToggled: NotificationService.setDnd(!NotificationService.dnd)
            }
        }

        SectionLabel {
            Layout.topMargin: 8
            text: "History"
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            SettingsRow {
                last: false
                title: "Notification history"
                subtitle: NotificationService.count === 0 ? "Empty"
                    : NotificationService.count === 1 ? "1 notification"
                    : `${NotificationService.count} notifications`

                M3Button {
                    text: "Clear all"
                    kind: "tonal"
                    enabled: NotificationService.count > 0
                    onClicked: NotificationService.clearAll()
                }
            }

            SettingsRow {
                first: false
                title: "Open notification centre"
                subtitle: "Also opens from the bell or the clock on the taskbar"
                clickable: true
                chevron: true
                onClicked: Popouts.open("notifications")
            }
        }

        SectionLabel {
            Layout.topMargin: 8
            text: "Test"
        }

        SettingsRow {
            title: "Send a test notification"
            subtitle: "Check that pop-ups appear"

            M3Button {
                text: "Send"
                kind: "tonal"
                onClicked: testNotification.startDetached()
            }
        }

        Item { Layout.fillHeight: true }
    }
}
