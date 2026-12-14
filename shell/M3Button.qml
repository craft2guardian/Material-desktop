// M3 common button: "filled", "tonal" or "text".
import QtQuick

Rectangle {
    id: btn

    property string text: ""
    property string kind: "filled"
    signal clicked

    readonly property color fg: kind === "filled" ? Theme.m3onPrimary
        : kind === "tonal" ? Theme.m3onSecondaryContainer
        : Theme.m3primary

    implicitHeight: 40
    implicitWidth: label.implicitWidth + (kind === "text" ? 24 : 48)
    radius: height / 2
    color: kind === "filled" ? Theme.m3primary
        : kind === "tonal" ? Theme.m3secondaryContainer
        : "transparent"
    opacity: enabled ? 1 : 0.38

    // State layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: btn.fg
        opacity: mouse.pressed ? 0.12 : mouse.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: btn.text
        color: btn.fg
        font.family: Theme.font
        font.pixelSize: Theme.bodyMedium
        font.weight: Font.Medium
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: btn.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
