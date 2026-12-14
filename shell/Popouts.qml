pragma Singleton

// Which popup is open. Only one at a time: opening one closes the other.
//
// IPC (for key bindings):
//   qs -c material-desktop ipc call launcher toggle
//   qs -c material-desktop ipc call search toggle
//   qs -c material-desktop ipc call quicksettings toggle
//   qs -c material-desktop ipc call notificationcentre toggle
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // "" | "launcher" | "search" | "quicksettings" | "notifications"
    property string current: ""

    readonly property bool launcher: current === "launcher"
    readonly property bool search: current === "search"
    readonly property bool quickSettings: current === "quicksettings"
    readonly property bool notifications: current === "notifications"

    function toggle(name: string) {
        current = current === name ? "" : name;
    }

    function open(name: string) {
        current = name;
    }

    function close() {
        current = "";
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggle("launcher");
        }

        function show(): void {
            root.open("launcher");
        }

        function hide(): void {
            root.close();
        }
    }

    IpcHandler {
        target: "quicksettings"

        function toggle(): void {
            root.toggle("quicksettings");
        }

        function show(): void {
            root.open("quicksettings");
        }

        function hide(): void {
            root.close();
        }
    }

    IpcHandler {
        target: "notificationcentre"

        function toggle(): void {
            root.toggle("notifications");
        }

        function show(): void {
            root.open("notifications");
        }

        function hide(): void {
            root.close();
        }
    }

    IpcHandler {
        target: "search"

        function toggle(): void {
            root.toggle("search");
        }

        function show(): void {
            root.open("search");
        }

        function hide(): void {
            root.close();
        }
    }
}
