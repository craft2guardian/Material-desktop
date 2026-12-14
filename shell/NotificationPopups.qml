// Pop-up notifications, stacked above the taskbar at the bottom right.
// New ones slide in from the right at the bottom and push older ones up.
// Each hides after a few seconds (paused while the pointer is on it);
// it stays in the notification centre.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    readonly property int cardWidth: 380
    readonly property int maxShown: 4

    anchors {
        right: true
        bottom: true
    }
    margins.right: 12
    margins.bottom: 12
    exclusionMode: ExclusionMode.Normal
    implicitWidth: cardWidth
    implicitHeight: Math.max(1, list.contentHeight)
    color: "transparent"
    visible: NotificationService.popups.length > 0 && !Popouts.notifications
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "material-desktop-notifications"
    // Keyboard only when needed (typing an inline reply).
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    ListView {
        id: list

        anchors.fill: parent
        interactive: false
        spacing: 8
        verticalLayoutDirection: ListView.BottomToTop

        // Newest first = at the bottom, next to the taskbar.
        model: ScriptModel {
            values: NotificationService.popups.slice(-win.maxShown).reverse()
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: win.cardWidth; to: 0; duration: Theme.ms(450); easing.type: Easing.OutQuint }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(250) }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; to: win.cardWidth * 0.6; duration: Theme.ms(200); easing.type: Easing.InCubic }
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(200) }
            }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: Theme.ms(350); easing.type: Easing.OutQuint }
        }

        delegate: Item {
            id: slot

            required property var modelData
            property bool hovered: false
            // 0 = stays until dismissed (critical notifications).
            readonly property int timeout: NotificationService.popupTimeout(modelData)

            width: win.cardWidth
            height: card.implicitHeight

            // Soft shadow
            Rectangle {
                anchors.fill: card
                anchors.topMargin: 3
                radius: card.radius
                color: "#000000"
                opacity: 0.25
            }

            NotificationCard {
                id: card
                width: parent.width
                height: implicitHeight
                notification: slot.modelData
                popup: true
                onCloseClicked: NotificationService.dismiss(slot.modelData)
                onHovered: inside => slot.hovered = inside
            }

            // Time left, as a thin bar along the bottom edge. When it runs
            // out, the pop-up hides (pausing while hovered).
            Rectangle {
                visible: slot.timeout > 0
                anchors.bottom: card.bottom
                anchors.left: card.left
                anchors.leftMargin: card.radius
                anchors.bottomMargin: 2
                height: 3
                radius: 1.5
                color: Theme.m3primary
                opacity: 0.5
                width: 0

                NumberAnimation on width {
                    from: slot.width - card.radius * 2
                    to: 0
                    duration: slot.timeout // a timer, not decoration: never shortened
                    running: slot.timeout > 0
                    paused: running && slot.hovered
                    onFinished: NotificationService.hidePopup(slot.modelData)
                }
            }
        }
    }
}
