// Draws the wallpaper behind all windows on one monitor, with a short
// cross-fade when it changes.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.m3surface
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "material-desktop-wallpaper"

    // Two images so the new one can fade in over the old one.
    property bool showA: true

    function load(path) {
        const next = showA ? b : a;
        next.source = "file://" + path;
    }

    Component.onCompleted: a.source = "file://" + WallpaperService.path

    Connections {
        target: WallpaperService
        function onPathChanged() {
            win.load(WallpaperService.path);
        }
    }

    Image {
        id: a
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(win.width, win.height)
        opacity: win.showA ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.ms(600); easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && !win.showA && source !== "") win.showA = true
    }

    Image {
        id: b
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(win.width, win.height)
        opacity: win.showA ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.ms(600); easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && win.showA && source !== "") win.showA = false
    }
}
