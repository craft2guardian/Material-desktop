// Header for a quick settings page: back button, title, then any extra
// controls you put inside it (e.g. a switch).
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: header

    property string title: ""
    signal back
    default property alias extras: extraRow.data

    spacing: 4

    IconButton {
        icon: "arrow_back"
        onClicked: header.back()
    }

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        text: header.title
        elide: Text.ElideRight
        color: Theme.m3onSurface
        font.family: Theme.font
        font.pixelSize: 22
    }

    RowLayout {
        id: extraRow
        spacing: 4
    }
}
