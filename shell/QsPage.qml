// One page of the quick settings panel. Shows when `name` matches
// `current`, with a Material shared-axis transition: detail pages slide
// in from the right, the main page slides back from the left.
import QtQuick

Item {
    id: page

    property string name: ""
    property string current: ""
    readonly property bool active: name === current

    opacity: active ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }

    transform: Translate {
        x: page.active ? 0 : (page.name === "main" ? -40 : 40)
        Behavior on x { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutQuint } }
    }
}
