pragma Singleton

// Displays, brightness and Night light.
//
// - Monitors: read and changed with wlr-randr. Confirmed settings are
//   saved per monitor in ~/.config/material-desktop/displays.json and
//   applied again at login and when a monitor is plugged in.
// - Risky changes (resolution, refresh rate, rotation, turning a screen
//   off) ask "Keep these display settings?" and revert after 15 seconds.
// - Brightness: laptop backlight via brightnessctl.
// - Night light: gammastep, kept running while on (on Wayland the colour
//   resets when it exits).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // --- Monitors -------------------------------------------------------

    property bool available: true       // wlr-randr installed and working
    property var outputs: []            // see parse()
    readonly property var enabledOutputs: outputs.filter(o => o.enabled)

    // Confirmation after a risky change
    property bool confirming: false
    property int secondsLeft: 0
    property var revertArgs: []
    property var pendingSave: null      // { key, config } saved on "Keep"

    readonly property var transforms: ["normal", "90", "180", "270"]

    // Parse `wlr-randr` text output (stable across versions):
    //   eDP-1 "BOE 0x0A1C (eDP-1)"
    //     Enabled: yes
    //     Modes:
    //       1920x1080 px, 60.000000 Hz (preferred, current)
    //     Position: 0,0
    //     Transform: normal
    //     Scale: 1.000000
    function parse(lines) {
        const outs = [];
        let cur = null;
        let inModes = false;
        for (const raw of lines) {
            if (raw.trim() === "")
                continue;
            if (raw[0] !== " " && raw[0] !== "\t") {
                const m = raw.match(/^(\S+)\s+"(.*)"\s*$/);
                cur = {
                    name: m ? m[1] : raw.trim(),
                    description: m ? m[2] : "",
                    make: "", model: "", serial: "",
                    enabled: true, modes: [],
                    x: 0, y: 0, transform: "normal", scale: 1
                };
                outs.push(cur);
                inModes = false;
                continue;
            }
            if (!cur)
                continue;
            const line = raw.trim();
            const mode = line.match(/^(\d+)x(\d+) px(?:, ([\d.]+) Hz)?(?: \((.*)\))?$/);
            if (inModes && mode) {
                const flags = mode[4] ?? "";
                cur.modes.push({
                    w: parseInt(mode[1]),
                    h: parseInt(mode[2]),
                    refreshText: mode[3] ?? "",
                    refresh: parseFloat(mode[3] ?? "0"),
                    preferred: flags.includes("preferred"),
                    current: flags.includes("current")
                });
                continue;
            }
            const kv = line.match(/^([^:]+):\s*(.*)$/);
            if (!kv)
                continue;
            const key = kv[1];
            const val = kv[2];
            inModes = key === "Modes";
            if (key === "Enabled")
                cur.enabled = val === "yes";
            else if (key === "Position") {
                const p = val.split(",");
                cur.x = parseInt(p[0]) || 0;
                cur.y = parseInt(p[1]) || 0;
            } else if (key === "Transform")
                cur.transform = val;
            else if (key === "Scale")
                cur.scale = parseFloat(val) || 1;
            else if (key === "Make")
                cur.make = val;
            else if (key === "Model")
                cur.model = val;
            else if (key === "Serial")
                cur.serial = val === "(null)" ? "" : val;
        }
        return outs;
    }

    // --- Helpers ----------------------------------------------------------

    function currentMode(o) {
        return o?.modes.find(m => m.current) ?? o?.modes.find(m => m.preferred) ?? o?.modes[0] ?? null;
    }

    function modeString(m) {
        return m.refreshText !== "" ? `${m.w}x${m.h}@${m.refreshText}Hz` : `${m.w}x${m.h}`;
    }

    function rotated(o) {
        return o.transform.endsWith("90") || o.transform.endsWith("270");
    }

    // Size in desktop (logical) pixels: mode / scale, swapped if rotated.
    function logicalSize(o) {
        const m = currentMode(o);
        if (!m)
            return { w: 0, h: 0 };
        const w = Math.round(m.w / o.scale);
        const h = Math.round(m.h / o.scale);
        return rotated(o) ? { w: h, h: w } : { w, h };
    }

    // Resolutions, biggest first, and refresh rates for one resolution.
    function resolutions(o) {
        const seen = {};
        const list = [];
        for (const m of o.modes) {
            const k = `${m.w}x${m.h}`;
            if (!seen[k]) {
                seen[k] = true;
                list.push({ w: m.w, h: m.h, preferred: o.modes.some(x => x.w === m.w && x.h === m.h && x.preferred) });
            }
        }
        return list.sort((a, b) => b.w * b.h - a.w * a.h);
    }

    function refreshRates(o, w, h) {
        return o.modes.filter(m => m.w === w && m.h === h).sort((a, b) => b.refresh - a.refresh);
    }

    // A stable name for a monitor, so settings follow it between ports.
    function key(o) {
        const id = `${o.make} ${o.model} ${o.serial}`.trim();
        // Older wlr-randr has no make/model lines; use the description
        // without its "(HDMI-A-1)" port suffix.
        const desc = o.description.replace(/\s*\([^)]*\)\s*$/, "").trim();
        return id !== "" ? id : (desc !== "" ? desc : o.name);
    }

    function displayName(o) {
        const d = o.description.replace(/\s*\([^)]*\)\s*$/, "").trim();
        const builtIn = /^(eDP|LVDS|DSI)/.test(o.name);
        if (builtIn)
            return "Built-in display";
        return d !== "" ? d : o.name;
    }

    // Everything needed to recreate an output's current setup.
    function snapshot(o) {
        const m = currentMode(o);
        return {
            enabled: o.enabled,
            mode: m ? modeString(m) : "",
            scale: o.scale,
            transform: o.transform,
            pos: `${o.x},${o.y}`
        };
    }

    function argsFor(name, cfg) {
        if (cfg.enabled === false)
            return ["--output", name, "--off"];
        const a = ["--output", name, "--on"];
        if (cfg.mode)
            a.push("--mode", cfg.mode);
        if (cfg.scale)
            a.push("--scale", String(cfg.scale));
        if (cfg.transform)
            a.push("--transform", cfg.transform);
        if (cfg.pos)
            a.push("--pos", cfg.pos);
        return a;
    }

    // --- Actions --------------------------------------------------------

    function refresh() {
        listProc.running = true;
    }

    // Change one output. `change` holds any of: enabled, mode, scale,
    // transform, pos. Risky changes ask for confirmation.
    function apply(name, change) {
        const o = outputs.find(x => x.name === name);
        if (!o || applyProc.running)
            return;
        const before = snapshot(o);
        const after = Object.assign({}, before, change);
        const risky = "mode" in change || "transform" in change || change.enabled === false;

        applyProc.command = ["wlr-randr"].concat(argsFor(name, after));
        applyProc.running = true;

        if (risky) {
            revertArgs = ["wlr-randr"].concat(argsFor(name, before));
            pendingSave = { key: key(o), config: after };
            secondsLeft = 15;
            confirming = true;
            countdown.restart();
        } else {
            save(key(o), after);
        }
    }

    function keep() {
        countdown.stop();
        confirming = false;
        if (pendingSave)
            save(pendingSave.key, pendingSave.config);
        pendingSave = null;
    }

    function revert() {
        countdown.stop();
        confirming = false;
        pendingSave = null;
        applyProc.command = revertArgs;
        applyProc.running = true;
    }

    function save(k, cfg) {
        const all = Object.assign({}, saved.outputs);
        all[k] = cfg;
        saved.outputs = all;
    }

    // Put every connected monitor back the way it was saved.
    function applySaved() {
        let args = [];
        for (const o of outputs) {
            const cfg = saved.outputs[key(o)];
            if (cfg)
                args = args.concat(argsFor(o.name, cfg));
        }
        // Never turn every screen off.
        const anyOn = outputs.some(o => (saved.outputs[key(o)]?.enabled ?? o.enabled) !== false);
        if (args.length > 0 && anyOn) {
            applyProc.command = ["wlr-randr"].concat(args);
            applyProc.running = true;
        }
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            root.secondsLeft -= 1;
            if (root.secondsLeft <= 0)
                root.revert();
        }
    }

    Process {
        id: listProc
        property var lines: []
        property bool applyAfter: false
        command: ["wlr-randr"]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: data => listProc.lines.push(data)
        }
        onExited: (code, status) => {
            root.available = code === 0;
            if (code !== 0)
                return;
            root.outputs = root.parse(lines);
            if (applyAfter) {
                applyAfter = false;
                root.applySaved();
            }
        }
    }

    Process {
        id: applyProc
        onExited: refreshLater.restart()
    }

    Timer {
        id: refreshLater
        interval: 300
        onTriggered: root.refresh()
    }

    // Saved monitor setups, keyed by monitor (see key()).
    FileView {
        path: `${Quickshell.env("HOME")}/.config/material-desktop/displays.json`
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: saved
            property var outputs: ({})
        }
    }

    // At startup and when monitors come and go: read, then apply saved.
    Component.onCompleted: {
        listProc.applyAfter = true;
        listProc.running = true;
        brightnessRead.running = true;
        nightCheck.running = true;
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            listProc.applyAfter = true;
            hotplug.restart();
        }
    }

    Timer {
        id: hotplug
        interval: 800
        onTriggered: listProc.running = true
    }

    // --- Brightness -----------------------------------------------------

    property bool hasBacklight: false
    property real brightness: 1

    function readBrightness() {
        brightnessRead.running = true;
    }

    function setBrightness(v) {
        brightness = Math.max(0.01, Math.min(1, v));
        brightnessThrottle.start();
    }

    function changeBrightness(delta) {
        setBrightness(brightness + delta);
    }

    // `brightnessctl -m` prints: device,class,current,percent%,max
    Process {
        id: brightnessRead
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: SplitParser {
            onRead: data => {
                const f = data.split(",");
                if (f.length >= 5 && parseInt(f[4]) > 0) {
                    root.hasBacklight = true;
                    root.brightness = parseInt(f[2]) / parseInt(f[4]);
                }
            }
        }
    }

    // Send at most ~15 updates a second while dragging.
    Timer {
        id: brightnessThrottle
        interval: 60
        onTriggered: {
            brightnessSet.command = ["brightnessctl", "-q", "-c", "backlight", "set", `${Math.max(1, Math.round(root.brightness * 100))}%`];
            brightnessSet.running = true;
        }
    }

    Process {
        id: brightnessSet
    }

    // --- Night light ------------------------------------------------------

    property bool nightLightAvailable: true
    readonly property bool nightLight: Config.nightLight
    readonly property int nightLightTemp: Config.nightLightTemp

    function setNightLight(on) {
        Config.set("nightLight", on);
    }

    function setNightLightTemp(kelvin) {
        Config.set("nightLightTemp", Math.round(Math.max(2500, Math.min(6000, kelvin)) / 50) * 50);
    }

    onNightLightChanged: nightRestart.restart()
    onNightLightTempChanged: nightRestart.restart()

    Process {
        id: nightCheck
        command: ["sh", "-c", "command -v gammastep"]
        onExited: (code, status) => {
            root.nightLightAvailable = code === 0;
            nightRestart.restart();
        }
    }

    // gammastep keeps running while Night light is on.
    Process {
        id: nightProc
        command: ["gammastep", "-m", "wayland", "-P", "-O", String(root.nightLightTemp)]
    }

    // Restart it after a change (debounced while dragging the slider).
    Timer {
        id: nightRestart
        interval: 250
        onTriggered: {
            nightProc.running = false;
            if (root.nightLight && root.nightLightAvailable)
                nightStart.restart();
        }
    }

    Timer {
        id: nightStart
        interval: 100
        onTriggered: nightProc.running = true
    }

    IpcHandler {
        target: "display"

        function toggleNightLight(): void {
            root.setNightLight(!root.nightLight);
        }

        function brightnessUp(): void {
            root.changeBrightness(0.05);
        }

        function brightnessDown(): void {
            root.changeBrightness(-0.05);
        }

        function keep(): void {
            root.keep();
        }

        function revert(): void {
            root.revert();
        }
    }
}
