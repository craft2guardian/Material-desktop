pragma Singleton

// Which wallpaper to show, and how to change it.
// The chosen path is saved in ~/.config/material-desktop/wallpaper.
// With nothing saved, the default in shell/assets/ is used.
//
// Change wallpaper (and colours) from a terminal:
//   qs -c material-desktop ipc call wallpaper set /path/to/image.jpg
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string defaultPath: Qt.resolvedUrl("assets/wallpaper.png").toString().replace("file://", "")
    property string savedPath: ""
    readonly property string path: savedPath !== "" ? savedPath : defaultPath

    readonly property string configDir: `${Quickshell.env("HOME")}/.config/material-desktop`

    function set(newPath: string) {
        file.setText(newPath + "\n");
        savedPath = newPath;
        // Make a new colour scheme from the image.
        colours.command = ["sh", `${configDir}/scripts/set-colours.sh`, newPath];
        colours.startDetached();
    }

    function reset() {
        set(defaultPath);
    }

    FileView {
        id: file
        path: `${root.configDir}/wallpaper`
        blockLoading: true // read it before the first frame, so there's no flash
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.savedPath = text().trim()
        onLoadFailed: root.savedPath = ""
    }

    Process {
        id: colours
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): void {
            root.set(path);
        }

        function reset(): void {
            root.reset();
        }

        function get(): string {
            return root.path;
        }
    }
}
