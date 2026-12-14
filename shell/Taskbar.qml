// Windows 11-style taskbar: centred start button, search and apps;
// status chip, clock and notifications on the right.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar

    readonly property bool floating: Config.taskbarStyle === "floating"
    readonly property int gap: floating ? 12 : 0

    anchors {
        left: true
        right: true
        bottom: true
    }
    implicitHeight: 60 + gap
    color: "transparent"
    WlrLayershell.namespace: "material-desktop-taskbar"

    // --- Data -----------------------------------------------------------

    readonly property var allWindows: ToplevelManager.toplevels.values

    function windowsFor(id) {
        return allWindows.filter(w => w.appId === id);
    }

    // Pinned apps that are installed.
    readonly property var pinnedEntries: Config.pinnedApps
        .map(id => DesktopEntries.byId(id))
        .filter(e => e !== null)

    // Running apps that aren't pinned (one button per app).
    readonly property var unpinnedAppIds: {
        const pinned = pinnedEntries.map(e => e.id);
        const ids = [];
        for (const w of allWindows) {
            if (w.appId && !pinned.includes(w.appId) && !ids.includes(w.appId))
                ids.push(w.appId);
        }
        return ids;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // --- Layout -----------------------------------------------------------

    Rectangle {
        anchors.fill: parent
        anchors.margins: bar.gap
        anchors.topMargin: 0
        radius: bar.floating ? 24 : 0
        color: Theme.m3surfaceContainer

        // Centre group
        RowLayout {
            anchors.centerIn: parent
            spacing: 6

            // Start button: tonal when the launcher is open.
            Rectangle {
                implicitWidth: 48
                implicitHeight: 44
                radius: Popouts.launcher ? 14 : 22
                color: Popouts.launcher ? Theme.m3primary : Theme.m3surfaceContainerHighest
                Behavior on radius { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "apps"
                    size: 24
                    filled: true
                    color: Popouts.launcher ? Theme.m3onPrimary : Theme.m3primary
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Popouts.toggle("launcher")
                }
            }

            // Search pill: opens the search window.
            Rectangle {
                Layout.rightMargin: 6
                implicitWidth: 200
                implicitHeight: 44
                radius: 22
                color: Popouts.search ? Theme.m3secondaryContainer : Theme.m3surfaceContainerHighest
                Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    spacing: 10
                    MaterialIcon { icon: "search"; color: Theme.m3onSurfaceVariant }
                    Text {
                        Layout.fillWidth: true
                        text: "Search"
                        color: Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Popouts.toggle("search")
                }
            }

            Repeater {
                model: bar.pinnedEntries
                delegate: TaskButton {
                    required property var modelData
                    entry: modelData
                    windows: bar.windowsFor(modelData.id)
                }
            }

            Repeater {
                model: bar.unpinnedAppIds
                delegate: TaskButton {
                    required property string modelData
                    entry: DesktopEntries.byId(modelData)
                    windows: bar.windowsFor(modelData)
                }
            }
        }

        // Right group
        RowLayout {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // Status chip: Wi-Fi, Bluetooth (when connected), volume and
            // battery. Click for quick settings; scroll to change volume.
            Rectangle {
                id: statusChip
                readonly property color fg: Popouts.quickSettings ? Theme.m3onPrimaryContainer : Theme.m3onSurface
                implicitHeight: 44
                implicitWidth: statusRow.implicitWidth + 32
                radius: 22
                color: Popouts.quickSettings ? Theme.m3primaryContainer : Theme.m3surfaceContainerHighest
                Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: statusChip.fg
                    opacity: chipMouse.pressed ? 0.12 : chipMouse.containsMouse ? 0.08 : 0
                }

                RowLayout {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 12
                    MaterialIcon { icon: Network.icon; size: 18; color: statusChip.fg }
                    MaterialIcon {
                        visible: BluetoothService.connected.length > 0
                        icon: "bluetooth_connected"
                        size: 18
                        color: statusChip.fg
                    }
                    MaterialIcon { icon: AudioService.icon; size: 18; color: statusChip.fg }
                    RowLayout {
                        visible: BatteryService.available
                        spacing: 2
                        MaterialIcon {
                            icon: BatteryService.icon
                            size: 18
                            filled: true
                            color: BatteryService.low ? Theme.m3error : statusChip.fg
                        }
                        Text {
                            text: `${Math.round(BatteryService.percent)}%`
                            color: statusChip.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.labelMedium
                            font.weight: Font.Medium
                        }
                    }
                }

                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Popouts.toggle("quicksettings")
                    onWheel: e => AudioService.changeVolume(e.angleDelta.y > 0 ? 0.05 : -0.05)
                }
            }

            // Clock: opens the notification centre and calendar.
            Rectangle {
                implicitHeight: 44
                implicitWidth: clockCol.implicitWidth + 24
                radius: 22
                color: Popouts.notifications ? Theme.m3surfaceContainerHighest : "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.m3onSurface
                    opacity: clockMouse.pressed ? 0.12 : clockMouse.containsMouse ? 0.08 : 0
                }

                ColumnLayout {
                    id: clockCol
                    anchors.centerIn: parent
                    spacing: 0

                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: Qt.formatDateTime(clock.date, "hh:mm")
                        color: Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                        font.weight: Font.Medium
                    }
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: Qt.formatDateTime(clock.date, "dd/MM/yyyy")
                        color: Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.labelMedium
                    }
                }

                MouseArea {
                    id: clockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Popouts.toggle("notifications")
                }
            }

            // Notifications: bell with an unread badge.
            Item {
                implicitWidth: 44
                implicitHeight: 44

                IconButton {
                    anchors.fill: parent
                    icon: NotificationService.icon
                    tonal: Popouts.notifications
                    onClicked: Popouts.toggle("notifications")
                }

                Rectangle {
                    visible: NotificationService.unread > 0 && !NotificationService.dnd
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 4
                    anchors.rightMargin: 2
                    height: 18
                    width: Math.max(18, badgeText.implicitWidth + 10)
                    radius: 9
                    color: Theme.m3error

                    Text {
                        id: badgeText
                        anchors.centerIn: parent
                        text: NotificationService.unread > 99 ? "99+" : NotificationService.unread
                        color: "#601410"
                        font.family: Theme.font
                        font.pixelSize: Theme.px(11)
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
