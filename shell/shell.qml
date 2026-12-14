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

    // The launcher opens on the first monitor.
    // TODO: open it on the monitor that has the pointer.
    Launcher {
        screen: Quickshell.screens[0]
    }
}
