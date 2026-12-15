// The Settings app window, in the style of Android desktop settings:
// search and grouped category cards on the left, the chosen page on the
// right. It's a normal window, so labwc gives it the Material title bar.
import QtQuick
import QtQuick.Layouts
import Quickshell

FloatingWindow {
    id: win

    title: "Settings"
    implicitWidth: 1040
    implicitHeight: 720
    minimumSize: Qt.size(760, 500)
    color: Theme.m3surface

    // Closed from the title bar: tell the rest of the shell.
    onVisibleChanged: if (!visible) SettingsApp.open = false

    // --- Categories -------------------------------------------------------

    // Pastel icon circles, one hue per area (as Android does).
    readonly property var hues: ({
        blue: ["#A8C8FF", "#002F65"],
        indigo: ["#BDC2FF", "#1B2678"],
        teal: ["#80D5D0", "#003735"],
        green: ["#A3D69C", "#0A3912"],
        red: ["#FFB4AB", "#690005"],
        orange: ["#FFB68B", "#522300"],
        purple: ["#D0BCFF", "#381E72"],
        yellow: ["#E9C16C", "#3F2E00"],
        grey: ["#C9C5D0", "#313033"],
        cyan: ["#82D3E0", "#00363D"],
        lime: ["#B5D37C", "#243600"],
        sky: ["#9CCAFF", "#003258"],
        pink: ["#FFB0C9", "#5D1133"],
        amber: ["#FFB951", "#462A00"]
    })

    readonly property var sections: [
        [
            {
                id: "network", title: "Network & internet", icon: "wifi", hue: "blue",
                subtitle: Network.enabled ? `Wi-Fi · ${Network.statusText}` : "Wi-Fi is off",
                keys: "wifi wi-fi wireless internet network password connect"
            },
            {
                id: "bluetooth", title: "Bluetooth", icon: "bluetooth", hue: "indigo",
                subtitle: BluetoothService.statusText,
                keys: "pair pairing devices headphones speaker keyboard mouse"
            }
        ],
        [
            {
                id: "display", title: "Display", icon: "desktop_windows", hue: "yellow",
                subtitle: (() => {
                    const o = DisplayService.enabledOutputs;
                    const n = DisplayService.nightLight ? " · Night light on" : "";
                    if (o.length > 1)
                        return `${o.length} screens${n}`;
                    const m = o.length === 1 ? DisplayService.currentMode(o[0]) : null;
                    return m ? `${m.w} × ${m.h} · ${Math.round(o[0].scale * 100)}%${n}` : (DisplayService.nightLight ? "Night light on" : "Brightness, Night light, resolution");
                })(),
                keys: "screen monitor resolution refresh rate scale scaling rotation brightness night light blue warm hz"
            },
            {
                id: "sound", title: "Sound", icon: "volume_up", hue: "teal",
                subtitle: AudioService.sink
                    ? `${AudioService.muted ? "Muted" : Math.round(AudioService.volume * 100) + "%"} · ${AudioService.name(AudioService.sink)}`
                    : "No output device",
                keys: "volume speaker headphones microphone mic audio output input mute"
            },
            {
                id: "mouse", title: "Mouse & touchpad", icon: "mouse", hue: "lime",
                subtitle: InputService.hasTouchpad ? "Pointer speed, scrolling, tap to click" : "Pointer speed, scrolling, buttons",
                keys: "mouse touchpad trackpad pointer cursor speed scroll natural tap click left-handed acceleration focus"
            },
            {
                id: "keyboard", title: "Keyboard", icon: "keyboard", hue: "sky",
                subtitle: InputService.activeLayouts.map(c => c.toUpperCase()).join(", ") + " · repeat, shortcuts",
                keys: "keyboard layout language input repeat delay num lock shortcuts keys typing"
            },
            {
                id: "power", title: BatteryService.available ? "Battery & power" : "Power", icon: BatteryService.available ? "battery_full" : "bolt", hue: "green",
                subtitle: BatteryService.available
                    ? `${Math.round(BatteryService.percent)}% · ${BatteryService.statusText}`
                    : `Power mode · ${BatteryService.currentProfile.label}`,
                keys: "battery charge power saver performance balanced energy"
            }
        ],
        [
            {
                id: "notifications", title: "Notifications", icon: "notifications", hue: "red",
                subtitle: NotificationService.dnd ? "Do not disturb is on"
                    : NotificationService.count > 0 ? `${NotificationService.count} in history` : "No notifications",
                keys: "do not disturb dnd alerts popups history"
            },
            {
                id: "wallpaper", title: "Wallpaper & style", icon: "palette", hue: "orange",
                subtitle: "Wallpaper, colours",
                keys: "background theme colour color picture image"
            },
            {
                id: "desktop", title: "Desktop & taskbar", icon: "dock_to_bottom", hue: "purple",
                subtitle: `${Config.taskbarStyle === "floating" ? "Floating" : "Full-width"} taskbar · ${Config.pinnedApps.length} pinned apps`,
                keys: "taskbar pinned apps pin launcher layout dock floating"
            },
            {
                id: "startup", title: "Startup apps", icon: "rocket_launch", hue: "amber",
                subtitle: "Apps that start when you log in",
                keys: "startup autostart login boot start automatically background apps run at login"
            }
        ],
        [
            {
                id: "accessibility", title: "Accessibility", icon: "accessibility_new", hue: "pink",
                subtitle: (() => {
                    const on = [];
                    if (Config.textScale > 1.01)
                        on.push("Larger text");
                    if (InputService.flag("magnifier.keys", false))
                        on.push("Magnifier");
                    if (Config.reduceMotion)
                        on.push("Reduce motion");
                    return on.length > 0 ? on.join(" · ") : "Text size, pointer size, magnifier, motion";
                })(),
                keys: "accessibility a11y text size font bigger large cursor pointer magnifier zoom motion animation vision"
            }
        ],
        [
            {
                id: "updates", title: "System updates", icon: "system_update", hue: "cyan",
                subtitle: (() => {
                    switch (UpdateService.state) {
                    case "checking": return "Checking…";
                    case "available": return UpdateService.count === 1 ? "1 update available" : `${UpdateService.count} updates available`;
                    case "installing": return "Installing…";
                    case "done": return UpdateService.restartNeeded ? "Restart to finish updating" : "Up to date";
                    case "none": return "Up to date";
                    case "failed": return "Couldn't update";
                    default: return "OS and app updates";
                    }
                })(),
                keys: "update upgrade dnf pacman flatpak packages software security patch"
            },
            {
                id: "about", title: "About & updates", icon: "info", hue: "grey",
                subtitle: "System info, Material Desktop updates",
                keys: "version update upgrade system information cpu memory ram disk storage kernel"
            }
        ]
    ]

    property string query: ""

    // Every entry in one list. (QML's JavaScript has no Array.flat().)
    readonly property var allEntries: sections.reduce((all, group) => all.concat(group), [])

    readonly property var searchResults: {
        const q = query.trim().toLowerCase();
        if (q === "")
            return [];
        return allEntries.filter(e =>
            e.title.toLowerCase().includes(q) || e.keys.includes(q) || e.subtitle.toLowerCase().includes(q));
    }

    readonly property var currentEntry: allEntries.find(e => e.id === SettingsApp.page) ?? sections[0][0]

    // (Inline components can't see this file's ids, so the palette is
    // passed in.)
    component NavItem: SettingsRow {
        required property var entry
        property var hues: ({})
        title: entry.title
        subtitle: entry.subtitle
        icon: entry.icon
        iconBg: hues[entry.hue]?.[0] ?? Theme.m3secondaryContainer
        iconFg: hues[entry.hue]?.[1] ?? Theme.m3onSecondaryContainer
        selected: SettingsApp.page === entry.id
        clickable: true
        onClicked: SettingsApp.page = entry.id
    }

    // --- Layout -----------------------------------------------------------

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        // Sidebar (nested layouts stretch by default, so pin its width)
        ColumnLayout {
            Layout.fillWidth: false
            Layout.preferredWidth: 340
            Layout.maximumWidth: 340
            Layout.fillHeight: true
            spacing: 12

            // Search
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 56
                radius: 28
                color: Theme.m3surfaceContainerHigh

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 12
                    spacing: 12

                    MaterialIcon { icon: "search"; color: Theme.m3onSurfaceVariant }

                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        color: Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyLarge
                        clip: true
                        onTextChanged: win.query = text
                        Keys.onEscapePressed: text = ""
                        Keys.onReturnPressed: {
                            if (win.searchResults.length > 0) {
                                SettingsApp.page = win.searchResults[0].id;
                                text = "";
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: search.text === ""
                            text: "Search settings"
                            color: Theme.m3onSurfaceVariant
                            font: search.font
                        }
                    }

                    IconButton {
                        visible: search.text !== ""
                        implicitWidth: 36
                        implicitHeight: 36
                        icon: "close"
                        onClicked: search.text = ""
                    }
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentHeight: nav.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: nav
                    width: parent.width
                    spacing: 12

                    // User card
                    SettingsRow {
                        visible: win.query === ""
                        title: Quickshell.env("USER") ?? "User"
                        subtitle: "Local account"
                        icon: "person"
                        iconBg: Theme.m3primary
                        iconFg: Theme.m3onPrimary
                    }

                    // Grouped categories
                    Repeater {
                        model: win.query === "" ? win.sections : []
                        delegate: ColumnLayout {
                            id: group
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 2

                            Repeater {
                                model: group.modelData
                                delegate: NavItem {
                                    required property var modelData
                                    required property int index
                                    entry: modelData
                                    hues: win.hues
                                    first: index === 0
                                    last: index === group.modelData.length - 1
                                }
                            }
                        }
                    }

                    // Search results
                    ColumnLayout {
                        visible: win.query !== ""
                        Layout.fillWidth: true
                        spacing: 2

                        Repeater {
                            model: win.searchResults
                            delegate: NavItem {
                                required property var modelData
                                required property int index
                                entry: modelData
                                hues: win.hues
                                first: index === 0
                                last: index === win.searchResults.length - 1
                            }
                        }

                        Text {
                            visible: win.searchResults.length === 0
                            Layout.leftMargin: 16
                            Layout.topMargin: 8
                            text: "No matching settings"
                            color: Theme.m3onSurfaceVariant
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyMedium
                        }
                    }
                }
            }
        }

        // Page area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 28
            color: Theme.m3surfaceContainerLow
            clip: true

            Item {
                id: pageHost
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width - 16, 760)

                // Page change: fade in and rise slightly.
                opacity: 1
                transform: Translate { id: rise; y: 0 }

                Connections {
                    target: SettingsApp
                    function onPageChanged() {
                        enter.restart();
                    }
                }

                ParallelAnimation {
                    id: enter
                    NumberAnimation { target: pageHost; property: "opacity"; from: 0; to: 1; duration: Theme.ms(250) }
                    NumberAnimation { target: rise; property: "y"; from: 24; to: 0; duration: Theme.ms(400); easing.type: Easing.OutQuint }
                }

                Loader {
                    anchors.fill: parent
                    anchors.topMargin: 8
                    sourceComponent: {
                        switch (SettingsApp.page) {
                        case "bluetooth": return bluetoothPage;
                        case "display": return displayPage;
                        case "mouse": return mousePage;
                        case "keyboard": return keyboardPage;
                        case "accessibility": return accessibilityPage;
                        case "sound": return soundPage;
                        case "power": return powerPage;
                        case "notifications": return notificationsPage;
                        case "wallpaper": return wallpaperPage;
                        case "desktop": return desktopPage;
                        case "startup": return startupPage;
                        case "about": return aboutPage;
                        case "updates": return updatesPage;
                        default: return networkPage;
                        }
                    }
                }
            }
        }
    }

    // --- Pages ------------------------------------------------------------

    Component {
        id: networkPage
        WifiPage {
            showBack: false
            Component.onCompleted: Network.scan()
        }
    }

    Component {
        id: bluetoothPage
        BluetoothPage {
            showBack: false
            Component.onCompleted: BluetoothService.setScanning(true)
            Component.onDestruction: BluetoothService.setScanning(false)
        }
    }

    Component {
        id: displayPage
        SettingsDisplayPage {}
    }

    Component {
        id: mousePage
        SettingsMousePage {}
    }

    Component {
        id: keyboardPage
        SettingsKeyboardPage {}
    }

    Component {
        id: accessibilityPage
        SettingsAccessibilityPage {}
    }

    Component {
        id: soundPage
        SoundPage { showBack: false }
    }

    Component {
        id: powerPage
        BatteryPage { showBack: false }
    }

    Component {
        id: notificationsPage
        SettingsNotificationsPage {}
    }

    Component {
        id: wallpaperPage
        SettingsWallpaperPage {}
    }

    Component {
        id: desktopPage
        SettingsDesktopPage {}
    }

    Component {
        id: updatesPage
        SettingsUpdatesPage {}
    }

    Component {
        id: startupPage
        SettingsStartupPage {}
    }

    Component {
        id: aboutPage
        SettingsAboutPage {}
    }
}
