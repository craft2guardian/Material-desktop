// Polkit agent: the "Authentication required" password prompt that
// appears when something needs admin rights (installing updates,
// changing system settings, `pkexec`).
//
// Loaded from shell.qml with a LazyLoader, so a Quickshell built without
// polkit support just goes without this dialog instead of failing.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

Scope {
    id: root

    PolkitAgent {
        id: agent
    }

    readonly property var flow: agent.flow

    PanelWindow {
        id: win

        screen: Quickshell.screens[0]
        visible: agent.isActive && root.flow !== null
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "#80000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "material-desktop-polkit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        onVisibleChanged: {
            if (visible) {
                password.text = "";
                password.forceActiveFocus();
            }
        }

        Connections {
            target: root.flow
            function onAuthenticationFailed() {
                password.text = "";
                shake.restart();
            }
            function onIsResponseRequiredChanged() {
                if (root.flow?.isResponseRequired)
                    password.forceActiveFocus();
            }
        }

        function submit() {
            if (root.flow && root.flow.isResponseRequired && password.text !== "") {
                root.flow.submit(password.text);
                password.text = "";
            }
        }

        function cancel() {
            root.flow?.cancelAuthenticationRequest();
        }

        Rectangle {
            id: card

            anchors.centerIn: parent
            width: 440
            height: col.implicitHeight + 48
            radius: 28
            color: Theme.m3surfaceContainerHigh

            scale: win.visible ? 1 : 0.92
            opacity: win.visible ? 1 : 0
            Behavior on scale { NumberAnimation { duration: Theme.ms(400); easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }

            // Wrong password: a quick side-to-side shake.
            transform: Translate { id: shakeOffset; x: 0 }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeOffset; property: "x"; to: -14; duration: Theme.ms(50) }
                NumberAnimation { target: shakeOffset; property: "x"; to: 12; duration: Theme.ms(70) }
                NumberAnimation { target: shakeOffset; property: "x"; to: -8; duration: Theme.ms(60) }
                NumberAnimation { target: shakeOffset; property: "x"; to: 5; duration: Theme.ms(50) }
                NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: Theme.ms(40) }
            }

            ColumnLayout {
                id: col
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 24
                spacing: 16

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 56
                    implicitHeight: 56
                    radius: 18
                    color: Theme.m3primaryContainer
                    MaterialIcon {
                        anchors.centerIn: parent
                        icon: "admin_panel_settings"
                        size: 30
                        filled: true
                        color: Theme.m3onPrimaryContainer
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Authentication required"
                    color: Theme.m3onSurface
                    font.family: Theme.font
                    font.pixelSize: Theme.px(22)
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    text: root.flow?.message ?? ""
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                }

                // Who is authenticating (choose, if several admins exist)
                Flow {
                    visible: (root.flow?.identities.length ?? 0) > 1
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 8

                    Repeater {
                        model: root.flow?.identities ?? []
                        delegate: Rectangle {
                            id: who
                            required property var modelData
                            readonly property bool on: root.flow?.selectedIdentity === modelData
                            implicitHeight: 32
                            implicitWidth: whoText.implicitWidth + 24
                            radius: 8
                            color: on ? Theme.m3secondaryContainer : "transparent"
                            border.width: on ? 0 : 1
                            border.color: Theme.m3outline
                            Text {
                                id: whoText
                                anchors.centerIn: parent
                                text: who.modelData.displayName || who.modelData.string
                                color: who.on ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                                font.family: Theme.font
                                font.pixelSize: Theme.bodyMedium
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.flow.selectedIdentity = who.modelData
                            }
                        }
                    }
                }

                // Password field
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 56
                    radius: 16
                    color: Theme.m3surfaceContainerHighest
                    border.width: password.activeFocus ? 2 : 0
                    border.color: (root.flow?.supplementaryIsError ?? false) ? Theme.m3error : Theme.m3primary

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 12

                        MaterialIcon {
                            icon: "key"
                            color: Theme.m3onSurfaceVariant
                        }

                        TextInput {
                            id: password
                            Layout.fillWidth: true
                            enabled: root.flow?.isResponseRequired ?? false
                            echoMode: (root.flow?.responseVisible ?? false) ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "•"
                            color: Theme.m3onSurface
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyLarge
                            clip: true
                            onAccepted: win.submit()
                            Keys.onEscapePressed: win.cancel()

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: password.text === ""
                                text: {
                                    const p = (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "");
                                    return p !== "" ? p : "Password";
                                }
                                color: Theme.m3onSurfaceVariant
                                font: password.font
                            }
                        }
                    }
                }

                // Messages from the system ("Sorry, try again", etc.)
                Text {
                    visible: text !== ""
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    text: root.flow?.supplementaryMessage ?? ""
                    color: (root.flow?.supplementaryIsError ?? false) ? Theme.m3error : Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 8

                    M3Button {
                        text: "Cancel"
                        kind: "text"
                        onClicked: win.cancel()
                    }
                    M3Button {
                        text: "Authenticate"
                        enabled: (root.flow?.isResponseRequired ?? false) && password.text !== ""
                        onClicked: win.submit()
                    }
                }
            }
        }
    }
}
