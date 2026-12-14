pragma Singleton

// Shared open/closed state for the launcher, plus IPC so a key binding
// can toggle it:  qs -c material-desktop ipc call launcher toggle
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool open: false

    function toggle() {
        open = !open;
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggle();
        }

        function show(): void {
            root.open = true;
        }

        function hide(): void {
            root.open = false;
        }
    }
}
