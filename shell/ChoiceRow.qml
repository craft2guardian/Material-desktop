// A list row with an icon, title, optional subtitle and a check when
// selected. Used for sound devices.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: row

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool selected: false
    signal clicked

    readonly property color fg: selected ? Theme.m3onSecondaryContainer : Theme.m3onSurface

    implicitHeight: subtitle !== "" ? 56 : 48
    radius: 16
    color: selected ? Theme.m3secondaryContainer
        : mouse.containsMouse ? Theme.m3surfaceContainerHighest
        : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.durationShort } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 16

        MaterialIcon {
            icon: row.icon
            filled: row.selected
            color: row.fg
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: row.title
                elide: Text.ElideRight
                color: row.fg
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
            Text {
                visible: row.subtitle !== ""
                Layout.fillWidth: true
                text: row.subtitle
                elide: Text.ElideRight
                color: row.selected ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.labelMedium
            }
        }

        MaterialIcon {
            visible: row.selected
            icon: "check"
            size: 20
            color: row.fg
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
