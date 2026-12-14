// Quick settings panel: opens from the taskbar's status chip.
//
// Main page (from the design sketch): 2x2 tiles, volume slider, then a
// battery chip with edit / settings buttons. Chevrons open detail pages
// (Wi-Fi, Bluetooth, Sound, Battery), which slide in.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland

Popout {
    id: qs

    shown: Popouts.quickSettings
    alignRight: true
    cardWidth: 400
    cardHeight: {
        switch (page) {
        case "battery":
            return 340;
        case "main":
            return mainCol.implicitHeight + 32;
        default:
            return 520;
        }
    }
    WlrLayershell.namespace: "material-desktop-quicksettings"

    // "main" | "wifi" | "bluetooth" | "sound" | "battery"
    property string page: "main"

    function openPage(name) {
        page = name;
        if (name === "wifi")
            Network.scan();
    }

    // Scan for Bluetooth devices only while that page is showing.
    onPageChanged: BluetoothService.setScanning(shown && page === "bluetooth")

    onShownChanged: {
        if (shown) {
            page = "main";
            Network.refresh();
            DisplayService.readBrightness();
        } else {
            BluetoothService.setScanning(false);
        }
    }

    readonly property int tileWidth: (cardWidth - 40) / 2

    // --- Main page --------------------------------------------------------

    QsPage {
        name: "main"
        current: qs.page
        anchors.fill: parent

        ColumnLayout {
            id: mainCol

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 16
            spacing: 12

            Grid {
                columns: 2
                spacing: 8

                QsTile {
                    width: qs.tileWidth
                    icon: Network.icon
                    title: "Wi-Fi"
                    subtitle: Network.statusText
                    active: Network.enabled
                    available: Network.available
                    hasDetails: true
                    onToggled: Network.setEnabled(!Network.enabled)
                    onOpened: qs.openPage("wifi")
                }

                QsTile {
                    width: qs.tileWidth
                    icon: BluetoothService.icon
                    title: "Bluetooth"
                    subtitle: BluetoothService.statusText
                    active: BluetoothService.enabled
                    available: BluetoothService.available
                    hasDetails: true
                    onToggled: BluetoothService.setEnabled(!BluetoothService.enabled)
                    onOpened: qs.openPage("bluetooth")
                }

                QsTile {
                    width: qs.tileWidth
                    icon: BatteryService.currentProfile.icon
                    title: "Power mode"
                    subtitle: BatteryService.currentProfile.label
                    active: BatteryService.profile !== PowerProfile.Balanced
                    onToggled: BatteryService.nextProfile()
                }

                QsTile {
                    width: qs.tileWidth
                    icon: NotificationService.dnd ? "do_not_disturb_on" : "do_not_disturb_off"
                    title: "Do not disturb"
                    subtitle: NotificationService.dnd ? "On" : "Off"
                    active: NotificationService.dnd
                    onToggled: NotificationService.setDnd(!NotificationService.dnd)
                }

                QsTile {
                    width: qs.tileWidth
                    icon: "nightlight"
                    title: "Night light"
                    subtitle: !DisplayService.nightLightAvailable ? "Needs gammastep"
                        : DisplayService.nightLight ? `On · ${DisplayService.nightLightTemp} K` : "Off"
                    active: DisplayService.nightLight
                    available: DisplayService.nightLightAvailable
                    onToggled: DisplayService.setNightLight(!DisplayService.nightLight)
                }
            }

            // Volume
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                M3Slider {
                    Layout.fillWidth: true
                    icon: AudioService.icon
                    value: AudioService.muted ? 0 : AudioService.volume
                    onMoved: v => AudioService.setVolume(v)
                    onIconClicked: AudioService.toggleMute()
                }
                IconButton {
                    icon: "chevron_right"
                    onClicked: qs.openPage("sound")
                }
            }

            // Brightness (laptops)
            RowLayout {
                visible: DisplayService.hasBacklight
                Layout.fillWidth: true
                spacing: 4

                M3Slider {
                    Layout.fillWidth: true
                    icon: "brightness_6"
                    value: DisplayService.brightness
                    onMoved: v => DisplayService.setBrightness(v)
                }
                IconButton {
                    icon: "chevron_right"
                    onClicked: SettingsApp.show("display")
                }
            }

            // Footer: battery chip, edit, settings
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    id: batteryChip
                    visible: BatteryService.available
                    implicitHeight: 40
                    implicitWidth: batteryRow.implicitWidth + 28
                    radius: 20
                    color: Theme.m3surfaceContainerHighest

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.m3onSurface
                        opacity: batteryMouse.pressed ? 0.12 : batteryMouse.containsMouse ? 0.08 : 0
                    }

                    RowLayout {
                        id: batteryRow
                        anchors.centerIn: parent
                        spacing: 8
                        MaterialIcon {
                            icon: BatteryService.icon
                            size: 18
                            filled: true
                            color: BatteryService.low ? Theme.m3error : Theme.m3onSurface
                        }
                        Text {
                            text: BatteryService.timeText !== "" && !BatteryService.full
                                ? `${Math.round(BatteryService.percent)}% · ${BatteryService.timeText}`
                                : `${Math.round(BatteryService.percent)}%`
                            color: Theme.m3onSurface
                            font.family: Theme.font
                            font.pixelSize: Theme.labelMedium
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: batteryMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: qs.openPage("battery")
                    }
                }

                Item { Layout.fillWidth: true }

                // From the sketch. TODO: edit tiles.
                IconButton {
                    icon: "edit"
                    opacity: 0.5
                }
                IconButton {
                    icon: "settings"
                    onClicked: SettingsApp.show(qs.page === "main" ? "" : (qs.page === "wifi" ? "network" : qs.page === "battery" ? "power" : qs.page))
                }
            }
        }
    }

    // --- Detail pages -----------------------------------------------------

    QsPage {
        name: "wifi"
        current: qs.page
        anchors.fill: parent
        WifiPage {
            anchors.fill: parent
            onBack: qs.page = "main"
        }
    }

    QsPage {
        name: "bluetooth"
        current: qs.page
        anchors.fill: parent
        BluetoothPage {
            anchors.fill: parent
            onBack: qs.page = "main"
        }
    }

    QsPage {
        name: "sound"
        current: qs.page
        anchors.fill: parent
        SoundPage {
            anchors.fill: parent
            onBack: qs.page = "main"
        }
    }

    QsPage {
        name: "battery"
        current: qs.page
        anchors.fill: parent
        BatteryPage {
            anchors.fill: parent
            onBack: qs.page = "main"
        }
    }
}
