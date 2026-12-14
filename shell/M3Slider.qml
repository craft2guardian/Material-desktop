// Pill slider, in the style of Android's quick settings: one thick
// rounded track whose filled part carries an icon at its start and a
// small handle mark at its end, with the value shown on the right.
// Drag, click or scroll. Clicking the icon emits iconClicked (e.g. mute).
//
// `value` stays bound to your data; react to `moved(value)`.
import QtQuick

Item {
    id: slider

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0.05
    property string icon: ""
    property bool showValue: true
    signal moved(real value)
    signal iconClicked

    readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))
    readonly property bool dragging: drag.pressed

    implicitWidth: 240
    implicitHeight: 44

    function valueAt(x) {
        const f = Math.max(0, Math.min(1, (x - height / 2) / (width - height)));
        return from + f * (to - from);
    }

    // Track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.m3secondaryContainer
    }

    // Filled part: never narrower than a circle, so the icon always sits
    // inside it.
    Rectangle {
        id: fill
        height: parent.height
        width: slider.height + slider.frac * (slider.width - slider.height)
        radius: height / 2
        color: Theme.m3primary
        Behavior on width {
            enabled: !slider.dragging
            NumberAnimation { duration: Theme.durationShort; easing.type: Easing.OutCubic }
        }

        // Handle mark at the end of the fill
        Rectangle {
            visible: fill.width > slider.height + 8
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width - 14
            width: 4
            height: slider.dragging ? 22 : 16
            radius: 2
            color: Theme.m3onPrimary
            opacity: 0.7
            Behavior on height { NumberAnimation { duration: Theme.durationShort } }
        }
    }

    // Value: on the right of the track, or, once the fill reaches it,
    // inside the fill just before the handle mark.
    Text {
        id: valueText
        readonly property bool inside: fill.width > slider.width - width - 36
        visible: slider.showValue
        anchors.verticalCenter: parent.verticalCenter
        x: inside ? fill.width - 24 - width : slider.width - 16 - width
        text: `${Math.round(slider.frac * 100)}%`
        color: inside ? Theme.m3onPrimary : Theme.m3onSecondaryContainer
        font.family: Theme.font
        font.pixelSize: Theme.labelMedium
        font.weight: Font.Medium
    }

    // Dragging / clicking / scrolling
    MouseArea {
        id: drag
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: e => slider.moved(slider.valueAt(e.x))
        onPositionChanged: e => {
            if (pressed)
                slider.moved(slider.valueAt(e.x));
        }
        onWheel: e => {
            const dir = e.angleDelta.y > 0 ? 1 : -1;
            slider.moved(Math.max(slider.from, Math.min(slider.to, slider.value + dir * slider.step)));
        }
    }

    // Icon (on top of the drag area, so it can be clicked separately)
    Item {
        visible: slider.icon !== ""
        width: slider.height
        height: slider.height

        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 8
            height: width
            radius: width / 2
            color: Theme.m3onPrimary
            opacity: iconMouse.pressed ? 0.16 : iconMouse.containsMouse ? 0.10 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
        }

        MaterialIcon {
            anchors.centerIn: parent
            icon: slider.icon
            size: 20
            filled: true
            color: Theme.m3onPrimary
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: slider.iconClicked()
            onWheel: e => {
                const dir = e.angleDelta.y > 0 ? 1 : -1;
                slider.moved(Math.max(slider.from, Math.min(slider.to, slider.value + dir * slider.step)));
            }
        }
    }
}
