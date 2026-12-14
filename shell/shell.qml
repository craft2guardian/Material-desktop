// Material Desktop — Quickshell entry point.
// Run with:  qs -c material-desktop
import QtQuick
import Quickshell

ShellRoot {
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

    // The Settings app window exists only while it's open.
    LazyLoader {
        active: SettingsApp.open
        SettingsWindow {}
    }
}
