// Wi-Fi page of quick settings: on/off switch, network list, connect
// (with a password field when needed), disconnect and forget.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: page

    signal back
    property bool showBack: true

    // Network whose row is expanded (password / actions).
    property string expandedSsid: ""

    function activate(n) {
        if (n.active || (n.secure && !n.saved)) {
            expandedSsid = expandedSsid === n.ssid ? "" : n.ssid;
        } else {
            expandedSsid = n.ssid;
            Network.connect(n.ssid, "");
        }
    }

    // A successful connection collapses the row.
    Connections {
        target: Network
        function onConnectingSsidChanged() {
            if (Network.connectingSsid === "" && Network.failedSsid === "")
                page.expandedSsid = "";
        }
    }

    Process {
        id: settingsApp
        command: ["nm-connection-editor"]
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            IconButton {
                visible: page.showBack
                icon: "arrow_back"
                onClicked: page.back()
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: page.showBack ? 4 : 8
                text: "Wi-Fi"
                color: Theme.m3onSurface
                font.family: Theme.font
                font.pixelSize: Theme.px(22)
            }

            IconButton {
                id: refresh
                visible: Network.enabled
                icon: "refresh"
                onClicked: Network.scan()

                RotationAnimation on rotation {
                    running: Network.scanning
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) refresh.rotation = 0
                }
            }

            M3Switch {
                Layout.leftMargin: 8
                checked: Network.enabled
                onToggled: Network.setEnabled(!Network.enabled)
            }
        }

        // Network list
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: Network.enabled
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: Network.networks

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durationMedium }
            }

            delegate: Rectangle {
                id: row

                required property var modelData
                readonly property var n: modelData
                readonly property bool expanded: page.expandedSsid === n.ssid
                readonly property bool connecting: Network.connectingSsid === n.ssid
                readonly property bool needsPassword: n.secure && !n.saved && !n.active
                readonly property bool failed: Network.failedSsid === n.ssid && Network.error !== ""

                width: list.width
                height: col.implicitHeight
                radius: 16
                color: n.active ? Theme.m3secondaryContainer
                    : rowMouse.containsMouse ? Theme.m3surfaceContainerHighest
                    : "transparent"
                Behavior on height { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                readonly property color fg: n.active ? Theme.m3onSecondaryContainer : Theme.m3onSurface

                onExpandedChanged: {
                    if (expanded && needsPassword)
                        password.forceActiveFocus();
                    if (!expanded)
                        password.text = "";
                }

                ColumnLayout {
                    id: col
                    width: parent.width
                    spacing: 0

                    // Main row
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 56

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 16

                            MaterialIcon {
                                icon: Network.signalIcon(row.n.signal)
                                filled: true
                                color: row.fg
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: row.n.ssid
                                    elide: Text.ElideRight
                                    color: row.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.bodyLarge
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: row.connecting ? "Connecting…"
                                        : row.n.active ? "Connected"
                                        : row.n.saved ? "Saved"
                                        : row.n.secure ? "Secured" : "Open"
                                    color: row.n.active ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                                    font.family: Theme.font
                                    font.pixelSize: Theme.labelMedium
                                }
                            }

                            MaterialIcon {
                                visible: row.n.secure
                                icon: "lock"
                                size: 16
                                color: row.n.active ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.activate(row.n)
                        }
                    }

                    // Expanded: password, error, actions
                    ColumnLayout {
                        visible: row.expanded
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        Layout.bottomMargin: 12
                        spacing: 8

                        Rectangle {
                            visible: row.needsPassword
                            Layout.fillWidth: true
                            implicitHeight: 48
                            radius: 24
                            color: Theme.m3surfaceContainerHighest
                            border.width: password.activeFocus ? 2 : 0
                            border.color: Theme.m3primary

                            TextInput {
                                id: password
                                anchors.fill: parent
                                anchors.leftMargin: 20
                                anchors.rightMargin: 20
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                passwordCharacter: "•"
                                color: Theme.m3onSurface
                                font.family: Theme.font
                                font.pixelSize: Theme.bodyLarge
                                clip: true
                                onAccepted: if (text !== "") Network.connect(row.n.ssid, text)
                                Keys.onEscapePressed: page.expandedSsid = ""

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: password.text === ""
                                    text: "Password"
                                    color: Theme.m3onSurfaceVariant
                                    font: password.font
                                }
                            }
                        }

                        Text {
                            visible: row.failed
                            Layout.fillWidth: true
                            text: Network.error
                            wrapMode: Text.Wrap
                            color: Theme.m3error
                            font.family: Theme.font
                            font.pixelSize: Theme.labelMedium
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Item { Layout.fillWidth: true }

                            M3Button {
                                visible: row.n.saved
                                text: "Forget"
                                kind: "text"
                                onClicked: {
                                    Network.forget(row.n.ssid);
                                    page.expandedSsid = "";
                                }
                            }
                            M3Button {
                                visible: row.n.active
                                text: "Disconnect"
                                kind: "tonal"
                                onClicked: {
                                    Network.disconnect();
                                    page.expandedSsid = "";
                                }
                            }
                            M3Button {
                                visible: !row.n.active
                                enabled: !row.connecting && (!row.needsPassword || password.text !== "")
                                text: row.connecting ? "Connecting…" : "Connect"
                                onClicked: Network.connect(row.n.ssid, row.needsPassword ? password.text : "")
                            }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: list.count === 0
                text: Network.scanning ? "Looking for networks…" : "No networks found"
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
        }

        // Shown when Wi-Fi is off
        ColumnLayout {
            visible: !Network.enabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Item { Layout.fillHeight: true }
            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: Network.available ? "wifi_off" : "error"
                size: 40
                color: Theme.m3onSurfaceVariant
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Network.available ? "Wi-Fi is off" : "NetworkManager (nmcli) not found"
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
            Item { Layout.fillHeight: true }
        }

        M3Button {
            Layout.alignment: Qt.AlignRight
            text: "Network settings"
            kind: "text"
            onClicked: {
                Popouts.close();
                settingsApp.startDetached();
            }
        }
    }
}
