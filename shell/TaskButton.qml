// One app on the taskbar: icon, plus a pill underneath when it has
// open windows (short = open, long = focused).
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    property var entry: null          // DesktopEntry, or null
    property var windows: []          // Toplevel objects for this app
    property string fallbackIcon: "application-x-executable"

    readonly property bool running: windows.length > 0
    readonly property var focusedWindow: windows.find(w => w.activated) ?? null

    implicitWidth: 48
    implicitHeight: 52

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.m3onSurface
        opacity: root.focusedWindow ? 0.10 : mouse.containsMouse ? 0.06 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    IconImage {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 8
        implicitSize: 32
        source: Quickshell.iconPath(root.entry?.icon ?? "", root.fallbackIcon)
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 3
        height: 4
        radius: 2
        width: root.focusedWindow ? 18 : root.running ? 6 : 0
        color: root.focusedWindow ? Theme.m3primary : Theme.m3outline
        Behavior on width { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!root.running) {
                root.entry?.execute();
            } else if (root.focusedWindow) {
                root.focusedWindow.minimized = true;
            } else {
                // Bring the app's most recent window forward.
                root.windows[root.windows.length - 1].activate();
            }
        }
    }
}
