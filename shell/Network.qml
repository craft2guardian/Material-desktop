pragma Singleton

// Wi-Fi state and actions, through NetworkManager's nmcli.
// Updates live: `nmcli monitor` tells us when anything changes.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // --- State ----------------------------------------------------------

    property bool available: true      // false if nmcli isn't installed
    property bool enabled: false       // Wi-Fi radio on?
    property string device: ""         // e.g. "wlp2s0"
    property var networks: []          // [{ ssid, signal, secure, active, saved }]
    property var savedNames: []        // saved connection names
    property bool scanning: false
    property string connectingSsid: ""
    property string failedSsid: ""
    property string error: ""

    readonly property var active: networks.find(n => n.active) ?? null

    readonly property string icon: !enabled ? "wifi_off"
        : active ? signalIcon(active.signal)
        : "signal_wifi_0_bar"

    readonly property string statusText: !available ? "Unavailable"
        : !enabled ? "Off"
        : connectingSsid !== "" ? "Connecting…"
        : active ? active.ssid
        : "Not connected"

    function signalIcon(strength) {
        return strength >= 67 ? "wifi" : strength >= 34 ? "wifi_2_bar" : "wifi_1_bar";
    }

    // --- Actions --------------------------------------------------------

    function refresh() {
        radioProc.running = true;
        savedProc.running = true;
        listProc.running = true;
    }

    function scan() {
        if (!enabled || scanning)
            return;
        scanning = true;
        rescanProc.running = true;
    }

    function setEnabled(on) {
        enabled = on; // update the UI now; nmcli monitor confirms
        run(["nmcli", "radio", "wifi", on ? "on" : "off"]);
    }

    function connect(ssid, password) {
        failedSsid = "";
        error = "";
        connectingSsid = ssid;

        const wasSaved = savedNames.includes(ssid);
        let cmd;
        if (password !== "")
            cmd = ["nmcli", "device", "wifi", "connect", ssid, "password", password];
        else if (wasSaved)
            cmd = ["nmcli", "connection", "up", "id", ssid];
        else
            cmd = ["nmcli", "device", "wifi", "connect", ssid];

        connectProc.ssid = ssid;
        connectProc.createdProfile = !wasSaved;
        connectProc.errText = "";
        connectProc.command = cmd;
        connectProc.running = true;
    }

    function disconnect() {
        if (device !== "")
            run(["nmcli", "device", "disconnect", device]);
    }

    function forget(ssid) {
        run(["nmcli", "connection", "delete", "id", ssid]);
    }

    function run(cmd) {
        actionProc.command = cmd;
        actionProc.running = true;
    }

    // nmcli -t output separates fields with ':' and escapes ':' and '\'
    // inside values with a backslash.
    function splitTerse(line) {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const ch = line[i];
            if (ch === "\\" && i + 1 < line.length) {
                cur += line[++i];
            } else if (ch === ":") {
                out.push(cur);
                cur = "";
            } else {
                cur += ch;
            }
        }
        out.push(cur);
        return out;
    }

    function friendlyError(text) {
        if (/secrets|password|psk|802-1x|authentication/i.test(text))
            return "Wrong password, or this network needs one.";
        if (/no network with ssid/i.test(text))
            return "This network is out of range.";
        const line = text.split("\n").find(l => l.startsWith("Error:"));
        return line ? line.replace(/^Error:\s*/, "") : "Couldn't connect.";
    }

    Component.onCompleted: {
        deviceProc.running = true;
        refresh();
    }

    // --- Processes ------------------------------------------------------

    // Find the Wi-Fi interface.
    Process {
        id: deviceProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE", "device"]
        stdout: SplitParser {
            onRead: data => {
                const f = root.splitTerse(data);
                if (f[1] === "wifi" && root.device === "")
                    root.device = f[0];
            }
        }
        onExited: (code, status) => {
            if (code !== 0)
                root.available = false;
        }
    }

    // Is the radio on?
    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: SplitParser {
            onRead: data => root.enabled = data.trim() === "enabled"
        }
    }

    // Saved Wi-Fi connections.
    Process {
        id: savedProc
        property var names: []
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        onStarted: names = []
        stdout: SplitParser {
            onRead: data => {
                const f = root.splitTerse(data);
                if (f[1] === "802-11-wireless")
                    savedProc.names.push(f[0]);
            }
        }
        onExited: {
            root.savedNames = names;
            // The list may have been read first; update its "saved" flags.
            root.networks = root.networks.map(n => Object.assign({}, n, { saved: names.includes(n.ssid) }));
        }
    }

    // Visible networks (from the last scan).
    Process {
        id: listProc
        property var lines: []
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "no"]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: data => listProc.lines.push(data)
        }
        onExited: {
            const bySsid = {};
            for (const line of lines) {
                const f = root.splitTerse(line);
                if (f.length < 4)
                    continue;
                const ssid = f.slice(3).join(":");
                if (ssid === "")
                    continue; // hidden network
                const n = {
                    ssid: ssid,
                    signal: parseInt(f[1]) || 0,
                    secure: f[2] !== "" && f[2] !== "--",
                    active: f[0] === "*",
                    saved: root.savedNames.includes(ssid)
                };
                const prev = bySsid[ssid];
                if (!prev) {
                    bySsid[ssid] = n;
                } else {
                    // Same network from several access points: keep the best.
                    prev.active = prev.active || n.active;
                    prev.signal = Math.max(prev.signal, n.signal);
                }
            }
            root.networks = Object.values(bySsid).sort((a, b) =>
                (b.active - a.active) || (b.saved - a.saved) || (b.signal - a.signal));
        }
    }

    // Ask the card for a fresh scan, then re-read the list.
    Process {
        id: rescanProc
        command: ["nmcli", "device", "wifi", "rescan"]
        onExited: {
            // A scan takes a few seconds to fill in; read now and again soon.
            listProc.running = true;
            scanSettle.restart();
        }
    }

    Timer {
        id: scanSettle
        interval: 3000
        onTriggered: {
            root.scanning = false;
            listProc.running = true;
        }
    }

    // Connect, then report errors.
    Process {
        id: connectProc
        property string ssid: ""
        property bool createdProfile: false
        property string errText: ""
        stderr: SplitParser {
            onRead: data => connectProc.errText += data + "\n"
        }
        stdout: SplitParser {
            onRead: data => {
                if (data.startsWith("Error:"))
                    connectProc.errText += data + "\n";
            }
        }
        onExited: (code, status) => {
            // Set the error before clearing connectingSsid: the Wi-Fi page
            // collapses the row when connecting ends without an error.
            if (code !== 0) {
                root.failedSsid = ssid;
                root.error = root.friendlyError(errText);
                // A failed first attempt can leave a broken saved profile
                // behind (e.g. wrong password); remove it.
                if (createdProfile)
                    root.run(["nmcli", "connection", "delete", "id", ssid]);
            }
            root.connectingSsid = "";
            root.refresh();
        }
    }

    // Toggle radio, disconnect, forget.
    Process {
        id: actionProc
        onExited: root.refresh()
    }

    // Live updates: any NetworkManager change -> refresh (debounced).
    Process {
        id: monitorProc
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: data => debounce.restart()
        }
        onExited: monitorRestart.start()
    }

    Timer {
        id: debounce
        interval: 400
        onTriggered: root.refresh()
    }

    Timer {
        id: monitorRestart
        interval: 5000
        onTriggered: monitorProc.running = true
    }
}
