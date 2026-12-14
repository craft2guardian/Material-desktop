// M3 icon button: standard (transparent) or tonal.
import QtQuick

Rectangle {
    id: btn

    property string icon: ""
    property bool tonal: false
    property color iconColor: tonal ? Theme.m3onSecondaryContainer : Theme.m3onSurface
    signal clicked

    implicitWidth: 44
    implicitHeight: 44
    radius: height / 2
    color: tonal ? Theme.m3secondaryContainer : "transparent"

    // State layer (hover / press), as in M3.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: btn.iconColor
        opacity: mouse.pressed ? 0.12 : mouse.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    MaterialIcon {
        anchors.centerIn: parent
        icon: btn.icon
        color: btn.iconColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
