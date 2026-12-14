// "Keep these display settings?" shown on every screen after a risky
// change. Reverts automatically when the countdown ends, so a resolution
// your screen can't show never leaves you stuck. Enter keeps, Esc reverts.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    visible: DisplayService.confirming
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "#66000000"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "material-desktop-display-confirm"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 420
        height: col.implicitHeight + 48
        radius: 28
        color: Theme.m3surfaceContainerHigh
        focus: true

        scale: win.visible ? 1 : 0.9
        opacity: win.visible ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }

        Keys.onReturnPressed: DisplayService.keep()
        Keys.onEscapePressed: DisplayService.revert()

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 24
            spacing: 16

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: "desktop_windows"
                size: 32
                color: Theme.m3primary
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "Keep these display settings?"
                color: Theme.m3onSurface
                font.family: Theme.font
                font.pixelSize: Theme.px(22)
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: `Going back to the previous settings in ${DisplayService.secondsLeft} seconds.`
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }

            // Countdown bar
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.m3secondaryContainer

                Rectangle {
                    width: parent.width * DisplayService.secondsLeft / 15
                    height: parent.height
                    radius: 2
                    color: Theme.m3primary
                    Behavior on width { NumberAnimation { duration: Theme.ms(1000) } }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8

                M3Button {
                    text: "Revert"
                    kind: "text"
                    onClicked: DisplayService.revert()
                }
                M3Button {
                    text: "Keep changes"
                    onClicked: DisplayService.keep()
                }
            }
        }
    }
}
