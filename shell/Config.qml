pragma Singleton

// User settings, saved to ~/.config/material-desktop/settings.json.
// The Settings app changes them with set(); edits to the file by hand are
// picked up live too.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // "full" = edge-to-edge bar, "floating" = rounded bar with a gap.
    readonly property string taskbarStyle: s.taskbarStyle

    // Pinned apps, by desktop-file ID (the .desktop file name without
    // ".desktop"). IDs that aren't installed are skipped.
    readonly property var pinnedApps: s.pinnedApps

    // Night light (gammastep): on/off and colour temperature in kelvin.
    readonly property bool nightLight: s.nightLight
    readonly property int nightLightTemp: s.nightLightTemp

    // Accessibility: shell text size (1.0 = 100%) and fewer animations.
    readonly property real textScale: s.textScale
    readonly property bool reduceMotion: s.reduceMotion
    // How long pop-up notifications stay up, in seconds.
    readonly property int notificationSeconds: s.notificationSeconds

    // Web search from the search window; %s is replaced by the query.
    readonly property string searchUrl: s.searchUrl

    // Check for system updates in the background.
    readonly property bool autoCheckUpdates: s.autoCheckUpdates

    // Commands for the launcher's power menu.
    readonly property var lockCommand: s.lockCommand
    readonly property var logoutCommand: s.logoutCommand
    readonly property var suspendCommand: s.suspendCommand
    readonly property var rebootCommand: s.rebootCommand
    readonly property var poweroffCommand: s.poweroffCommand

    function set(key, value) {
        s[key] = value;
    }

    function pin(id) {
        if (!s.pinnedApps.includes(id))
            s.pinnedApps = s.pinnedApps.concat([id]);
    }

    function unpin(id) {
        s.pinnedApps = s.pinnedApps.filter(x => x !== id);
    }

    function movePinned(id, delta) {
        const list = s.pinnedApps.slice();
        const i = list.indexOf(id);
        const j = i + delta;
        if (i < 0 || j < 0 || j >= list.length)
            return;
        list.splice(i, 1);
        list.splice(j, 0, id);
        s.pinnedApps = list;
    }

    FileView {
        path: `${Quickshell.env("HOME")}/.config/material-desktop/settings.json`
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        // Save whenever a setting changes.
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: s

            property string taskbarStyle: "full"
            property bool nightLight: false
            property int nightLightTemp: 4000
            property bool autoCheckUpdates: true
            property real textScale: 1.0
            property bool reduceMotion: false
            property int notificationSeconds: 6
            property string searchUrl: "https://duckduckgo.com/?q=%s"
            property var pinnedApps: [
                "org.gnome.Nautilus",
                "thunar",
                "firefox",
                "chromium",
                "foot",
                "kitty",
                "org.gnome.TextEditor",
                "code"
            ]
            property var lockCommand: ["swaylock", "-f"]
            property var logoutCommand: ["labwc", "--exit"]
            property var suspendCommand: ["systemctl", "suspend"]
            property var rebootCommand: ["systemctl", "reboot"]
            property var poweroffCommand: ["systemctl", "poweroff"]
        }
    }
}
