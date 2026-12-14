// Content that opens and closes smoothly: the height grows with M3
// emphasized easing while the content fades and slides down into place.
// Put it in a ColumnLayout; children go inside it.
import QtQuick
import QtQuick.Layouts

Item {
    id: ex

    property bool expanded: false
    default property alias content: inner.data

    Layout.fillWidth: true
    // Cancel the parent layout's spacing while closed, so a closed
    // expander leaves no gap.
    Layout.topMargin: height < 1 ? -2 : 0
    implicitHeight: expanded ? inner.implicitHeight : 0
    visible: implicitHeight > 0.5
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.ms(ex.expanded ? 400 : 250)
            easing.type: ex.expanded ? Easing.OutQuint : Easing.InOutCubic
        }
    }

    ColumnLayout {
        id: inner

        width: parent.width
        spacing: 2
        opacity: ex.expanded ? 1 : 0
        transform: Translate {
            y: ex.expanded ? 0 : -12
            Behavior on y { NumberAnimation { duration: Theme.ms(400); easing.type: Easing.OutQuint } }
        }
        Behavior on opacity { NumberAnimation { duration: Theme.ms(ex.expanded ? 300 : 150) } }
    }
}
