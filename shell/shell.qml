// Material Desktop — Quickshell entry point.
// Run with:  qs -c material-desktop
import QtQuick
import Quickshell

ShellRoot {
    // One taskbar per monitor.
    Variants {
        model: Quickshell.screens

        delegate: Component {
            Taskbar {
                required property var modelData
                screen: modelData
            }
        }
    }

    // The launcher opens on the first monitor.
    // TODO: open it on the monitor that has the pointer.
    Launcher {
        screen: Quickshell.screens[0]
    }
}
