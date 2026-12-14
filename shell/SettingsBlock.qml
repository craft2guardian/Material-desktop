// A settings card with a title (and optional subtitle) on top and a
// control underneath: for wide controls like sliders and segmented
// buttons. Same grouping corners as SettingsRow.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: block

    property string title: ""
    property string subtitle: ""
    property bool first: true
    property bool last: true
    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 32
    topLeftRadius: first ? 24 : 6
    topRightRadius: first ? 24 : 6
    bottomLeftRadius: last ? 24 : 6
    bottomRightRadius: last ? 24 : 6
    color: Theme.m3surfaceContainer

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: block.title
                elide: Text.ElideRight
                color: Theme.m3onSurface
                font.family: Theme.font
                font.pixelSize: Theme.bodyLarge
            }
            Text {
                visible: block.subtitle !== ""
                Layout.fillWidth: true
                text: block.subtitle
                wrapMode: Text.Wrap
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 8
        }
    }
}
