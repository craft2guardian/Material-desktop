pragma Singleton

// User settings. Edit these for now; a settings app comes later.
import QtQuick
import Quickshell

Singleton {
    // "full" = edge-to-edge bar, "floating" = rounded bar with a gap.
    readonly property string taskbarStyle: "full"

    // Pinned apps, by desktop-file ID (the .desktop file name without
    // ".desktop"). IDs that aren't installed are skipped.
    readonly property var pinnedApps: [
        "org.gnome.Nautilus",
        "thunar",
        "firefox",
        "chromium",
        "foot",
        "kitty",
        "org.gnome.TextEditor",
        "code"
    ]

    // Commands for the launcher's power menu.
    readonly property var lockCommand: ["swaylock", "-f"]
    readonly property var logoutCommand: ["labwc", "--exit"]
    readonly property var suspendCommand: ["systemctl", "suspend"]
    readonly property var rebootCommand: ["systemctl", "reboot"]
    readonly property var poweroffCommand: ["systemctl", "poweroff"]
}
