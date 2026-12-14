// M3 slider (2024 style): a thick active track, a thin bar handle with
// gaps either side, and the inactive track. Drag, click or scroll.
// `value` stays bound to your data; react to `moved(value)`.
import QtQuick

Item {
    id: slider

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0.05
    signal moved(real value)

    readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))
    readonly property real handleX: frac * (width - handle.width)
    readonly property int gap: 6

    implicitWidth: 200
    implicitHeight: 44

    function valueAt(x) {
        const f = Math.max(0, Math.min(1, x / width));
        return from + f * (to - from);
    }

    // Active track
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: Math.max(0, slider.handleX - slider.gap)
        height: 16
        radius: 8
        color: Theme.m3primary
    }

    // Inactive track
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: slider.handleX + handle.width + slider.gap
        width: Math.max(0, slider.width - x)
        height: 16
        radius: 8
        color: Theme.m3secondaryContainer
    }

    // Handle
    Rectangle {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        x: slider.handleX
        width: 4
        height: mouse.pressed ? 40 : 44
        radius: 2
        color: Theme.m3primary
        Behavior on height { NumberAnimation { duration: Theme.durationShort } }
    }

    MouseArea {
        id: mouse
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
}
