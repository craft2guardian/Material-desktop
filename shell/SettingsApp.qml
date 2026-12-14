pragma Singleton

// Open/closed state and current page of the Settings app.
//
// IPC:  qs -c material-desktop ipc call settings open
//       qs -c material-desktop ipc call settings openPage wifi
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool open: false
    property string page: "network"

    function show(name) {
        if (name)
            page = name;
        open = true;
        Popouts.close();
    }

    IpcHandler {
        target: "settings"

        function open(): void {
            root.show("");
        }

        function openPage(name: string): void {
            root.show(name);
        }

        function close(): void {
            root.open = false;
        }

        function toggle(): void {
            if (root.open)
                root.open = false;
            else
                root.show("");
        }
    }
}
