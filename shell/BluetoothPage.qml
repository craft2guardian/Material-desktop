// Bluetooth page: on/off, paired devices (tap for connect, disconnect,
// forget), and nearby devices (tap to pair). Scans while the page is open.
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

Item {
    id: page

    signal back
    property bool showBack: true

    // Device whose actions are showing (by address).
    property string expanded: ""

    component DeviceRow: Rectangle {
        id: row

        required property var device
        property string expandedAddress: ""
        signal setExpanded(string address)
        property bool wantsConnect: false

        readonly property bool connected: device.connected
        readonly property bool busy: device.pairing
            || device.state === BluetoothDeviceState.Connecting
            || device.state === BluetoothDeviceState.Disconnecting
        readonly property bool isPaired: device.paired || device.bonded
        readonly property bool open: expandedAddress === device.address
        readonly property color fg: connected ? Theme.m3onSecondaryContainer : Theme.m3onSurface

        Layout.fillWidth: true
        implicitHeight: col.implicitHeight
        radius: 16
        color: connected ? Theme.m3secondaryContainer
            : mouse.containsMouse ? Theme.m3surfaceContainerHighest
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.durationShort } }
        Behavior on implicitHeight { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }

        // A newly paired device connects straight away.
        Connections {
            target: row.device
            function onPairedChanged() {
                if (row.device.paired && row.wantsConnect) {
                    row.wantsConnect = false;
                    row.device.connect();
                }
            }
        }

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 0

            Item {
                Layout.fillWidth: true
                implicitHeight: 56

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 16

                    MaterialIcon {
                        icon: BluetoothService.deviceIcon(row.device)
                        filled: row.connected
                        color: row.fg
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: BluetoothService.name(row.device)
                            elide: Text.ElideRight
                            color: row.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyLarge
                        }
                        Text {
                            Layout.fillWidth: true
                            text: {
                                if (row.device.pairing)
                                    return "Pairing…";
                                if (row.device.state === BluetoothDeviceState.Connecting)
                                    return "Connecting…";
                                if (row.device.state === BluetoothDeviceState.Disconnecting)
                                    return "Disconnecting…";
                                if (row.connected) {
                                    const b = BluetoothService.batteryText(row.device);
                                    return b !== "" ? `Connected · ${b}` : "Connected";
                                }
                                return row.isPaired ? "Paired" : "Tap to pair";
                            }
                            elide: Text.ElideRight
                            color: row.connected ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                            font.family: Theme.font
                            font.pixelSize: Theme.labelMedium
                        }
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    enabled: !row.busy
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (row.isPaired) {
                            // Paired: show Connect / Disconnect and Forget.
                            row.setExpanded(row.open ? "" : row.device.address);
                        } else {
                            // New device: pair, then connect.
                            row.wantsConnect = true;
                            BluetoothService.activate(row.device);
                        }
                    }
                }
            }

            // Actions
            RowLayout {
                visible: row.open
                Layout.fillWidth: true
                Layout.rightMargin: 16
                Layout.bottomMargin: 12
                spacing: 8

                Item { Layout.fillWidth: true }

                M3Button {
                    text: "Forget"
                    kind: "text"
                    onClicked: {
                        row.setExpanded("");
                        row.device.forget();
                    }
                }
                M3Button {
                    visible: row.connected
                    text: "Disconnect"
                    kind: "tonal"
                    onClicked: {
                        row.setExpanded("");
                        row.device.disconnect();
                    }
                }
                M3Button {
                    visible: !row.connected
                    text: "Connect"
                    onClicked: {
                        row.setExpanded("");
                        row.device.connect();
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        PageHeader {
            Layout.fillWidth: true
            title: "Bluetooth"
            showBack: page.showBack
            onBack: page.back()

            IconButton {
                id: scanButton
                visible: BluetoothService.enabled
                icon: "refresh"
                onClicked: BluetoothService.setScanning(true)

                RotationAnimation on rotation {
                    running: BluetoothService.scanning
                    from: 0
                    to: 360
                    duration: 1200
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) scanButton.rotation = 0
                }
            }

            M3Switch {
                Layout.leftMargin: 8
                visible: BluetoothService.available
                checked: BluetoothService.enabled
                onToggled: BluetoothService.setEnabled(!BluetoothService.enabled)
            }
        }

        Flickable {
            id: flick
            visible: BluetoothService.enabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content
                width: flick.width
                spacing: 2

                SectionLabel {
                    visible: BluetoothService.paired.length > 0
                    text: "Paired devices"
                }

                Repeater {
                    model: BluetoothService.paired
                    delegate: DeviceRow {
                        required property var modelData
                        device: modelData
                        expandedAddress: page.expanded
                        onSetExpanded: address => page.expanded = address
                    }
                }

                SectionLabel {
                    Layout.topMargin: BluetoothService.paired.length > 0 ? 12 : 4
                    text: BluetoothService.scanning ? "Nearby devices · searching…" : "Nearby devices"
                }

                Repeater {
                    model: BluetoothService.nearby
                    delegate: DeviceRow {
                        required property var modelData
                        device: modelData
                        expandedAddress: page.expanded
                        onSetExpanded: address => page.expanded = address
                    }
                }

                Text {
                    visible: BluetoothService.nearby.length === 0
                    Layout.leftMargin: 4
                    Layout.topMargin: 4
                    text: BluetoothService.scanning
                        ? "Make sure your device is in pairing mode."
                        : "None found. Press refresh to search again."
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.labelMedium
                }
            }
        }

        // Off / unavailable
        ColumnLayout {
            visible: !BluetoothService.enabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Item { Layout.fillHeight: true }
            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: BluetoothService.available ? "bluetooth_disabled" : "error"
                size: 40
                color: Theme.m3onSurfaceVariant
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: BluetoothService.available ? "Bluetooth is off" : "No Bluetooth adapter found"
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
            Item { Layout.fillHeight: true }
        }
    }
}
