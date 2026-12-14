// An app in the launcher grid: icon over a one-line name.
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: tile

    property var entry: null
    property bool highlighted: false
    signal activated

    implicitWidth: 96
    implicitHeight: 92

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Theme.radiusMedium
        color: Theme.m3onSurface
        opacity: mouse.pressed ? 0.12 : (mouse.containsMouse || tile.highlighted) ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 8
        spacing: 8

        IconImage {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitSize: 44
            source: Quickshell.iconPath(tile.entry?.icon ?? "", "application-x-executable")
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: tile.entry?.name ?? ""
            color: Theme.m3onSurfaceVariant
            font.family: Theme.font
            font.pixelSize: Theme.labelMedium
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.activated()
    }
}
