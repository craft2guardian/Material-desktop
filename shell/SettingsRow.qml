// A row in a settings card group. Rows stack with 2px gaps; the first and
// last rows of a group get large outer corners, as in Android settings.
// Put a switch, button or other control inside it to show on the right.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

Rectangle {
    id: row

    property string icon: ""
    property string iconSource: ""   // an app icon image, shown instead of `icon`
    property color iconBg: "transparent"
    property color iconFg: Theme.m3onSurface
    property string title: ""
    property string subtitle: ""
    property bool first: true
    property bool last: true
    property bool selected: false
    property bool clickable: false
    property bool chevron: false
    default property alias trailing: trailingRow.data
    signal clicked

    readonly property int bigRadius: 24
    readonly property int smallRadius: 6

    Layout.fillWidth: true
    implicitHeight: Math.max(subtitle !== "" ? 72 : 60, content.implicitHeight + 24)
    topLeftRadius: first ? bigRadius : smallRadius
    topRightRadius: first ? bigRadius : smallRadius
    bottomLeftRadius: last ? bigRadius : smallRadius
    bottomRightRadius: last ? bigRadius : smallRadius
    color: selected ? Theme.m3secondaryContainer : Theme.m3surfaceContainer
    Behavior on color { ColorAnimation { duration: Theme.durationShort } }

    // Hover / press layer
    Rectangle {
        visible: row.clickable
        anchors.fill: parent
        topLeftRadius: row.topLeftRadius
        topRightRadius: row.topRightRadius
        bottomLeftRadius: row.bottomLeftRadius
        bottomRightRadius: row.bottomRightRadius
        color: Theme.m3onSurface
        opacity: mouse.pressed ? 0.10 : mouse.containsMouse ? 0.05 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: row.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 16

        // App icon image
        IconImage {
            visible: row.iconSource !== ""
            implicitSize: 36
            Layout.preferredWidth: 40
            source: row.iconSource
        }

        // Icon in a coloured circle (or plain, if no background colour)
        Rectangle {
            visible: row.icon !== "" && row.iconSource === ""
            implicitWidth: 40
            implicitHeight: 40
            radius: 20
            color: row.iconBg

            MaterialIcon {
                anchors.centerIn: parent
                icon: row.icon
                size: 22
                filled: true
                color: row.iconFg
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: row.title
                elide: Text.ElideRight
                color: row.selected ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                font.family: Theme.font
                font.pixelSize: Theme.bodyLarge
            }
            Text {
                visible: row.subtitle !== ""
                Layout.fillWidth: true
                text: row.subtitle
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                color: row.selected ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
        }

        RowLayout {
            id: trailingRow
            spacing: 8
        }

        MaterialIcon {
            visible: row.chevron
            icon: "chevron_right"
            color: Theme.m3onSurfaceVariant
        }
    }
}
