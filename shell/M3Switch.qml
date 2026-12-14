// M3 switch. The handle grows and slides when turned on.
import QtQuick

Rectangle {
    id: sw

    property bool checked: false
    signal toggled

    implicitWidth: 52
    implicitHeight: 32
    radius: 16
    color: checked ? Theme.m3primary : Theme.m3surfaceContainerHighest
    border.width: checked ? 0 : 2
    border.color: Theme.m3outline
    Behavior on color { ColorAnimation { duration: Theme.durationShort } }

    Rectangle {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        width: mouse.pressed ? 28 : sw.checked ? 24 : 16
        height: width
        radius: width / 2
        x: sw.checked ? sw.width - width - 4 : (mouse.pressed ? 2 : 8)
        color: sw.checked ? Theme.m3onPrimary : Theme.m3outline
        Behavior on x { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        Behavior on width { NumberAnimation { duration: Theme.durationShort } }

        MaterialIcon {
            anchors.centerIn: parent
            visible: sw.checked
            icon: "check"
            size: 16
            color: Theme.m3primary
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
}
