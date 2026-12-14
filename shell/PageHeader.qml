// Header for a quick settings page: back button, title, then any extra
// controls you put inside it (e.g. a switch).
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: header

    property string title: ""
    property bool showBack: true
    signal back
    default property alias extras: extraRow.data

    spacing: 4

    IconButton {
        visible: header.showBack
        icon: "arrow_back"
        onClicked: header.back()
    }

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: header.showBack ? 4 : 8
        text: header.title
        elide: Text.ElideRight
        color: Theme.m3onSurface
        font.family: Theme.font
        font.pixelSize: Theme.px(22)
    }

    RowLayout {
        id: extraRow
        spacing: 4
    }
}
