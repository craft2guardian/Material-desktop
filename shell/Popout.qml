// Base for popups that open above the taskbar (launcher, quick settings).
//
// The card grows in from the taskbar: it fades in, scales up from 94%
// and rises 16px, using Material 3's emphasized easing (slow settle on
// open, quick exit on close). Changes in card height animate too.
//
// Children of a Popout go inside the card.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool shown: false
    property bool alignRight: false
    property int cardWidth: 400
    property int cardHeight: 300
    default property alias content: card.data
    readonly property alias cardItem: card

    // 0 = closed, 1 = open. Animated, so the window stays up while it
    // plays the closing animation.
    property real progress: shown ? 1 : 0
    Behavior on progress {
        NumberAnimation {
            duration: Theme.ms(win.shown ? 400 : 180)
            easing.type: win.shown ? Easing.OutQuint : Easing.InCubic
        }
    }

    visible: shown || progress > 0
    color: "transparent"

    // Cover the screen (minus the taskbar) so a click outside closes it.
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        enabled: win.shown
        onClicked: Popouts.close()
    }

    Rectangle {
        id: card

        width: win.cardWidth
        height: win.cardHeight
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        anchors.horizontalCenter: win.alignRight ? undefined : parent.horizontalCenter
        anchors.right: win.alignRight ? parent.right : undefined
        anchors.rightMargin: 12

        radius: Theme.radiusLarge
        color: Theme.m3surfaceContainerHigh
        clip: true
        focus: true

        opacity: win.progress
        scale: 0.94 + 0.06 * win.progress
        transformOrigin: win.alignRight ? Item.BottomRight : Item.Bottom
        transform: Translate { y: 16 * (1 - win.progress) }

        Behavior on height {
            NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint }
        }

        Keys.onEscapePressed: Popouts.close()

        // Swallow clicks so they don't reach the close area behind.
        MouseArea {
            anchors.fill: parent
        }
    }
}
