pragma Singleton

// Global search: apps, settings pages, files, a calculator, commands and
// the web. The search window (SearchPanel) shows what this finds.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string query: ""
    property var files: []           // file paths matching the query
    property bool searchingFiles: false

    readonly property string q: query.trim()

    // --- Settings pages ---------------------------------------------------

    readonly property var settingsPages: [
        { id: "network", title: "Wi-Fi & network", icon: "wifi", keys: "wifi wi-fi wireless internet network password connect" },
        { id: "bluetooth", title: "Bluetooth", icon: "bluetooth", keys: "pair pairing devices headphones speaker" },
        { id: "display", title: "Display", icon: "desktop_windows", keys: "screen monitor resolution refresh scale rotation brightness night light" },
        { id: "sound", title: "Sound", icon: "volume_up", keys: "volume speaker headphones microphone mic audio output input" },
        { id: "mouse", title: "Mouse & touchpad", icon: "mouse", keys: "mouse touchpad pointer speed scroll natural tap click" },
        { id: "keyboard", title: "Keyboard", icon: "keyboard", keys: "keyboard layout language repeat shortcuts num lock" },
        { id: "power", title: "Battery & power", icon: "battery_full", keys: "battery power saver performance energy" },
        { id: "notifications", title: "Notifications", icon: "notifications", keys: "do not disturb dnd alerts" },
        { id: "wallpaper", title: "Wallpaper & style", icon: "palette", keys: "background theme colour color picture" },
        { id: "desktop", title: "Desktop & taskbar", icon: "dock_to_bottom", keys: "taskbar pinned apps floating" },
        { id: "startup", title: "Startup apps", icon: "rocket_launch", keys: "startup autostart login boot automatically" },
        { id: "accessibility", title: "Accessibility", icon: "accessibility_new", keys: "text size bigger cursor magnifier zoom motion" },
        { id: "updates", title: "System updates", icon: "system_update", keys: "update upgrade dnf flatpak packages" },
        { id: "about", title: "About & updates", icon: "info", keys: "version system information cpu memory disk" }
    ]

    // --- Calculator ---------------------------------------------------------

    // Only arithmetic is evaluated: digits, + - * / % ^ ( ) and decimals.
    function calculate(text) {
        const e = text.replace(/^=\s*/, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, ".");
        if (!/^[\d\s+\-*/%^().]+$/.test(e) || !/\d/.test(e) || !/[+\-*/%^]/.test(e))
            return "";
        try {
            const v = Function(`"use strict"; return (${e.replace(/\^/g, "**")});`)();
            if (typeof v !== "number" || !isFinite(v))
                return "";
            return String(Math.round(v * 1e10) / 1e10);
        } catch (err) {
            return "";
        }
    }

    readonly property string calcResult: calculate(q)

    // --- Results ------------------------------------------------------------

    function score(text, query) {
        const t = text.toLowerCase();
        if (t === query)
            return 4;
        if (t.startsWith(query))
            return 3;
        if (t.split(/[\s\-_.]/).some(w => w.startsWith(query)))
            return 2;
        if (t.includes(query))
            return 1;
        return 0;
    }

    readonly property var appResults: {
        const ql = q.toLowerCase();
        if (ql === "" || ql.startsWith(">"))
            return [];
        const scored = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay)
                continue;
            let s = score(e.name, ql) * 3;
            if (s === 0)
                s = score(e.genericName ?? "", ql) * 2;
            if (s === 0 && (e.keywords ?? []).some(k => k.toLowerCase().startsWith(ql)))
                s = 1;
            if (s > 0)
                scored.push({ e, s });
        }
        return scored.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name)).slice(0, 8).map(x => x.e);
    }

    readonly property var settingsResults: {
        const ql = q.toLowerCase();
        if (ql.length < 2 || ql.startsWith(">"))
            return [];
        return settingsPages.filter(p => score(p.title, ql) > 0 || p.keys.split(" ").some(k => k.startsWith(ql))).slice(0, 4);
    }

    // Flat list for the window: group headers plus items.
    // Item: { kind, title, subtitle, icon (symbol) or iconSource, data }
    readonly property var results: {
        const out = [];
        const add = (header, items) => {
            if (items.length === 0)
                return;
            out.push({ kind: "header", title: header });
            for (const it of items)
                out.push(it);
        };

        if (q.startsWith(">")) {
            const cmd = q.slice(1).trim();
            if (cmd !== "")
                add("Command", [{ kind: "command", title: cmd, subtitle: "Run this command", icon: "terminal", data: cmd }]);
            return out;
        }
        if (q === "")
            return out;

        if (calcResult !== "")
            add("Calculator", [{ kind: "calc", title: calcResult, subtitle: `${q.replace(/^=\s*/, "")} =`, icon: "calculate", data: calcResult }]);

        add("Apps", appResults.map(e => ({
            kind: "app", title: e.name, subtitle: e.genericName || e.comment || "App", icon: "apps",
            iconSource: Quickshell.iconPath(e.icon ?? "", "application-x-executable"), data: e
        })));

        add("Settings", settingsResults.map(p => ({
            kind: "setting", title: p.title, subtitle: "Settings", icon: p.icon, data: p.id
        })));

        add("Files", files.map(path => {
            const name = path.split("/").pop();
            const dir = path.slice(0, path.length - name.length - 1).replace(Quickshell.env("HOME"), "~");
            return { kind: "file", title: name, subtitle: dir, icon: fileIcon(name), data: path };
        }));

        add("Web", [{ kind: "web", title: `Search the web for “${q}”`, subtitle: "Opens in your browser", icon: "travel_explore", data: q }]);
        return out;
    }

    function fileIcon(name) {
        const ext = (name.split(".").pop() ?? "").toLowerCase();
        if (/^(png|jpe?g|gif|webp|svg|bmp|heic|avif)$/.test(ext))
            return "image";
        if (/^(mp4|mkv|webm|mov|avi)$/.test(ext))
            return "movie";
        if (/^(mp3|flac|ogg|opus|wav|m4a)$/.test(ext))
            return "music_note";
        if (/^(pdf)$/.test(ext))
            return "picture_as_pdf";
        if (/^(zip|tar|gz|xz|7z|rar|zst)$/.test(ext))
            return "folder_zip";
        if (/^(odt|docx?|txt|md|rtf)$/.test(ext))
            return "description";
        if (/^(ods|xlsx?|csv)$/.test(ext))
            return "table";
        if (!name.includes("."))
            return "folder";
        return "draft";
    }

    // --- Actions --------------------------------------------------------

    function activate(item) {
        if (!item)
            return;
        switch (item.kind) {
        case "app":
            item.data.execute();
            break;
        case "setting":
            SettingsApp.show(item.data);
            break;
        case "file":
            Quickshell.execDetached(["xdg-open", item.data]);
            break;
        case "calc":
            Quickshell.clipboardText = item.data;
            break;
        case "command":
            Quickshell.execDetached(["sh", "-c", item.data]);
            break;
        case "web":
            Quickshell.execDetached(["xdg-open", Config.searchUrl.replace("%s", encodeURIComponent(item.data))]);
            break;
        }
        Popouts.close();
    }

    function openFolder(path) {
        Quickshell.execDetached(["xdg-open", path.slice(0, path.lastIndexOf("/"))]);
        Popouts.close();
    }

    // --- File search ------------------------------------------------------

    // plocate (fast, indexed) when available, else find in your home
    // folder. Hidden files and folders are skipped.
    Process {
        id: fileProc
        property var found: []
        property bool again: false      // query changed while running
        command: ["sh", "-c",
            'q="$1"; if command -v plocate >/dev/null 2>&1; then plocate -i -b -l 400 -- "$q" 2>/dev/null; else find "$HOME" -maxdepth 5 -not -path "*/.*" -iname "*$q*" 2>/dev/null; fi | grep "^$HOME/" | grep -v "/\\." | head -n 8',
            "sh", root.q]
        onStarted: found = []
        stdout: SplitParser {
            onRead: data => fileProc.found.push(data)
        }
        onExited: {
            if (again) {
                // Results are for an old query: search again.
                again = false;
                running = true;
                return;
            }
            root.files = found;
            root.searchingFiles = false;
        }
    }

    onQChanged: {
        files = [];
        if (q.length >= 2 && !q.startsWith(">") && calculate(q) === "") {
            searchingFiles = true;
            fileDelay.restart();
        } else {
            searchingFiles = false;
            fileDelay.stop();
        }
    }

    Timer {
        id: fileDelay
        interval: 250
        onTriggered: {
            if (fileProc.running) {
                fileProc.again = true;
                fileProc.running = false;
            } else {
                fileProc.running = true;
            }
        }
    }
}
