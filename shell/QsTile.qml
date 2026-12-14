// Quick settings tile. The left part toggles; with `hasDetails`, a
// chevron on the right opens the tile's own page.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: tile

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool available: true
    property bool hasDetails: false
    signal toggled
    signal opened

    readonly property color fg: active ? Theme.m3onPrimary : Theme.m3onSurface

    implicitHeight: 72
    radius: 20
    color: active ? Theme.m3primary : Theme.m3surfaceContainerHighest
    opacity: available ? 1 : 0.5
    Behavior on color { ColorAnimation { duration: Theme.durationMedium } }

    // State layer for the toggle area
    Rectangle {
        anchors.fill: parent
        anchors.rightMargin: tile.hasDetails ? 44 : 0
        radius: tile.radius
        color: tile.fg
        opacity: toggleArea.pressed ? 0.12 : toggleArea.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: tile.hasDetails ? 0 : 16
        spacing: 12

        MaterialIcon {
            icon: tile.icon
            size: 24
            filled: tile.active
            color: tile.fg
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: tile.title
                elide: Text.ElideRight
                color: tile.fg
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                text: tile.subtitle
                elide: Text.ElideRight
                color: tile.fg
                opacity: 0.8
                font.family: Theme.font
                font.pixelSize: Theme.labelMedium
            }
        }

        // Details chevron
        Item {
            visible: tile.hasDetails
            Layout.fillHeight: true
            implicitWidth: 44

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 32
                color: tile.fg
                opacity: 0.2
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 16
                color: tile.fg
                opacity: detailsArea.pressed ? 0.12 : detailsArea.containsMouse ? 0.08 : 0
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: "chevron_right"
                color: tile.fg
            }

            MouseArea {
                id: detailsArea
                anchors.fill: parent
                enabled: tile.available
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.opened()
            }
        }
    }

    MouseArea {
        id: toggleArea
        anchors.fill: parent
        anchors.rightMargin: tile.hasDetails ? 44 : 0
        enabled: tile.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.toggled()
    }
}
