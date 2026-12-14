pragma Singleton

// Mouse, touchpad, keyboard and cursor settings. They live in labwc's
// rc.xml and environment file; scripts/labwc-settings.py reads and
// changes them (keeping your own settings and comments) and reloads labwc.
// Some also go to GTK apps through gsettings.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string script: `${Quickshell.env("HOME")}/.config/material-desktop/scripts/labwc-settings.py`

    property var values: ({})       // e.g. { "mouse.naturalScroll": "yes" }
    property bool loaded: false
    property bool hasTouchpad: false
    property var layouts: []        // [{ code, name }] keyboard layouts

    // --- Reading ----------------------------------------------------------

    function text(key, fallback) {
        return values[key] ?? fallback;
    }

    function flag(key, fallback) {
        const v = values[key];
        return v === undefined ? fallback : (v === "yes" || v === "on" || v === "true");
    }

    function number(key, fallback) {
        const v = parseFloat(values[key]);
        return isNaN(v) ? fallback : v;
    }

    // Keyboard layouts as a list, e.g. "us,de" -> ["us", "de"]
    readonly property var activeLayouts: text("env.XKB_DEFAULT_LAYOUT", "us").split(",").map(s => s.trim()).filter(s => s !== "")

    // The layout-switch shortcut part of XKB options (grp:...)
    readonly property string switchOption: (text("env.XKB_DEFAULT_OPTIONS", "").split(",").find(o => o.startsWith("grp:")) ?? "")

    function layoutName(code) {
        return layouts.find(l => l.code === code)?.name ?? code;
    }

    // --- Changing ---------------------------------------------------------

    property var pending: ({})

    // Change a setting. Changes are batched and written a moment later,
    // so dragging a slider doesn't reload labwc on every step.
    function set(key, value) {
        const v = Object.assign({}, values);
        v[key] = String(value);
        values = v;
        const p = Object.assign({}, pending);
        p[key] = String(value);
        pending = p;
        writeTimer.restart();
    }

    function setLayouts(list) {
        set("env.XKB_DEFAULT_LAYOUT", list.join(","));
        // Two or more layouts need a switch shortcut; default Alt+Shift.
        if (list.length > 1 && switchOption === "")
            setSwitchOption("grp:alt_shift_toggle");
        if (list.length <= 1 && switchOption !== "")
            setSwitchOption("");
    }

    function setSwitchOption(opt) {
        const others = text("env.XKB_DEFAULT_OPTIONS", "").split(",").filter(o => o !== "" && !o.startsWith("grp:"));
        if (opt !== "")
            others.push(opt);
        set("env.XKB_DEFAULT_OPTIONS", others.join(","));
    }

    // Cursor size for labwc and apps (XCURSOR_SIZE needs a theme set).
    function setCursorSize(size) {
        if (text("env.XCURSOR_THEME", "") === "")
            set("env.XCURSOR_THEME", "Adwaita");
        set("env.XCURSOR_SIZE", size);
        gsettings("org.gnome.desktop.interface", "cursor-size", String(size));
    }

    function gsettings(schema, key, value) {
        gs.command = ["gsettings", "set", schema, key, value];
        gs.startDetached();
    }

    function reload() {
        getProc.running = true;
    }

    Timer {
        id: writeTimer
        interval: 400
        onTriggered: {
            if (setProc.running) {
                restart();
                return;
            }
            const args = Object.keys(root.pending).map(k => `${k}=${root.pending[k]}`);
            root.pending = {};
            if (args.length === 0)
                return;
            setProc.command = ["python3", root.script, "set"].concat(args);
            setProc.running = true;
        }
    }

    // --- Processes ------------------------------------------------------

    Process {
        id: getProc
        property string out: ""
        command: ["python3", root.script, "get"]
        onStarted: out = ""
        stdout: SplitParser {
            onRead: data => getProc.out += data
        }
        onExited: (code, status) => {
            if (code === 0) {
                try {
                    root.values = JSON.parse(out);
                    root.loaded = true;
                } catch (e) {
                    console.warn("labwc-settings: couldn't read settings", e);
                }
            }
        }
    }

    Process {
        id: setProc
    }

    Process {
        id: gs
    }

    // Touchpad present? Device names in /proc mention "Touchpad".
    Process {
        id: touchpadCheck
        command: ["sh", "-c", "grep -qi touchpad /proc/bus/input/devices"]
        onExited: (code, status) => root.hasTouchpad = code === 0
    }

    // Keyboard layouts known to XKB.
    Process {
        id: layoutsProc
        property var list: []
        command: ["sh", "-c", "sed -n '/^! layout/,/^ *$/p' /usr/share/X11/xkb/rules/evdev.lst | tail -n +2"]
        onStarted: list = []
        stdout: SplitParser {
            onRead: data => {
                const m = data.match(/^\s+(\S+)\s+(.+)$/);
                if (m)
                    layoutsProc.list.push({ code: m[1], name: m[2].trim() });
            }
        }
        onExited: root.layouts = list.sort((a, b) => a.name.localeCompare(b.name))
    }

    Component.onCompleted: {
        getProc.running = true;
        touchpadCheck.running = true;
        layoutsProc.running = true;
    }
}
