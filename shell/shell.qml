// Material Desktop — Quickshell entry point.
// Run with:  qs -c material-desktop
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    // Services that must start with the shell, not when first opened:
    // saved screen settings are applied at login, and update checks run
    // in the background.
    readonly property bool servicesStarted: DisplayService.available && UpdateService.manager !== null

    // Start your startup apps (Settings > Startup apps). The script runs
    // them once per login, so restarting the shell doesn't repeat it.
    Process {
        running: true
        command: ["python3", `${Quickshell.env("HOME")}/.config/material-desktop/scripts/autostart.py`, "run"]
    }

    // One wallpaper and one taskbar per monitor.
    Variants {
        model: Quickshell.screens

        delegate: Component {
            Scope {
                id: perScreen
                required property var modelData

                Wallpaper {
                    screen: perScreen.modelData
                }

                Taskbar {
                    screen: perScreen.modelData
                }
            }
        }
    }

    // Popups open on the first monitor.
    // TODO: open them on the monitor that has the pointer.
    Launcher {
        screen: Quickshell.screens[0]
    }

    SearchPanel {
        screen: Quickshell.screens[0]
    }

    QuickSettings {
        screen: Quickshell.screens[0]
    }

    NotificationCenter {
        screen: Quickshell.screens[0]
    }

    NotificationPopups {
        screen: Quickshell.screens[0]
    }

    // "Keep these display settings?" on every screen.
    Variants {
        model: Quickshell.screens
        delegate: Component {
            DisplayConfirm {
                required property var modelData
                screen: modelData
            }
        }
    }

    // Password prompt for admin actions (polkit agent). Loaded from its
    // file so a Quickshell without polkit support still starts.
    LazyLoader {
        active: true
        source: Qt.resolvedUrl("PolkitDialog.qml")
    }

    // The Settings app window exists only while it's open.
    LazyLoader {
        active: SettingsApp.open
        SettingsWindow {}
    }
}
