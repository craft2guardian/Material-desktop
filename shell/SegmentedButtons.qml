// M3 segmented buttons: a row of connected options, one selected.
// model: [{ id, label, icon }]
import QtQuick
import QtQuick.Layouts

Row {
    id: seg

    property var model: []
    property var current
    property int segmentWidth: 120
    signal selected(var id)

    spacing: 2

    Repeater {
        model: seg.model
        delegate: Rectangle {
            id: btn

            required property var modelData
            required property int index
            readonly property bool on: seg.current === modelData.id
            readonly property bool firstSeg: index === 0
            readonly property bool lastSeg: index === seg.model.length - 1

            width: seg.segmentWidth
            height: 40
            topLeftRadius: firstSeg ? 20 : 6
            bottomLeftRadius: firstSeg ? 20 : 6
            topRightRadius: lastSeg ? 20 : 6
            bottomRightRadius: lastSeg ? 20 : 6
            color: on ? Theme.m3secondaryContainer : Theme.m3surfaceContainerHighest
            Behavior on color { ColorAnimation { duration: Theme.durationShort } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 6
                MaterialIcon {
                    visible: btn.on || (btn.modelData.icon ?? "") !== ""
                    icon: btn.on ? "check" : (btn.modelData.icon ?? "")
                    size: 18
                    color: btn.on ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                }
                Text {
                    text: btn.modelData.label
                    color: btn.on ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: seg.selected(btn.modelData.id)
            }
        }
    }
}
