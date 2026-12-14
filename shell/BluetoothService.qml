pragma Singleton

// Bluetooth through BlueZ (Quickshell.Bluetooth).
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null && adapter !== undefined
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool scanning: adapter?.discovering ?? false

    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var connected: devices.filter(d => d.connected)

    // Paired first (connected at the top), then nearby unpaired ones that
    // have a real name.
    readonly property var paired: devices
        .filter(d => d.paired || d.bonded)
        .sort((a, b) => (b.connected - a.connected) || name(a).localeCompare(name(b)))
    readonly property var nearby: devices
        .filter(d => !(d.paired || d.bonded) && d.deviceName !== "")
        .sort((a, b) => name(a).localeCompare(name(b)))

    readonly property string icon: !enabled ? "bluetooth_disabled"
        : connected.length > 0 ? "bluetooth_connected"
        : "bluetooth"

    readonly property string statusText: !available ? "Unavailable"
        : !enabled ? "Off"
        : connected.length === 1 ? name(connected[0])
        : connected.length > 1 ? `${connected.length} devices`
        : "On"

    function setEnabled(on) {
        if (adapter)
            adapter.enabled = on;
    }

    function setScanning(on) {
        if (adapter && adapter.enabled && adapter.discovering !== on)
            adapter.discovering = on;
    }

    // Connect to a paired device, or pair a new one (it connects once
    // pairing finishes; see BluetoothPage).
    function activate(device) {
        if (device.connected)
            return;
        if (device.paired || device.bonded) {
            device.connect();
        } else {
            device.trusted = true;
            device.pair();
        }
    }

    function name(device) {
        return device?.name || device?.deviceName || device?.address || "Unknown device";
    }

    // BlueZ icon names -> Material Symbols.
    function deviceIcon(device) {
        const i = device?.icon ?? "";
        if (i.startsWith("audio-headset") || i.startsWith("audio-headphones"))
            return "headphones";
        if (i.startsWith("audio"))
            return "speaker";
        if (i === "input-keyboard")
            return "keyboard";
        if (i === "input-mouse")
            return "mouse";
        if (i === "input-gaming")
            return "sports_esports";
        if (i === "input-tablet")
            return "stylus";
        if (i === "phone")
            return "smartphone";
        if (i === "computer")
            return "computer";
        if (i.startsWith("camera"))
            return "photo_camera";
        if (i === "printer")
            return "print";
        return "bluetooth";
    }

    function batteryText(device) {
        return device?.batteryAvailable ? `${Math.round(device.battery * 100)}% battery` : "";
    }
}
