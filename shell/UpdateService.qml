pragma Singleton

// System updates: OS packages (dnf on Fedora, pacman on Arch) and
// Flatpak apps. Checking needs no password; installing runs through
// pkexec, which asks for your password with the polkit dialog.
//
// Checks in the background a few minutes after login and every 6 hours
// (if enabled), and sends a notification when updates are waiting.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // --- State ----------------------------------------------------------

    property string manager: ""          // "dnf" | "pacman" | "" (unsupported)
    property bool hasFlatpak: false
    property bool ready: false           // detection finished

    // idle | checking | none | available | installing | done | failed
    property string state: "idle"
    property var updates: []             // [{ name, version, source: "system" | "flatpak" }]
    property real lastChecked: 0
    property string message: ""          // short status or error
    property var log: []                 // last lines of install output
    property real progress: -1           // 0..1, or -1 when unknown
    property string phase: ""            // what's being installed now
    property bool restartNeeded: false

    readonly property int count: updates.length
    readonly property int systemCount: updates.filter(u => u.source === "system").length
    readonly property int flatpakCount: updates.filter(u => u.source === "flatpak").length
    readonly property bool busy: state === "checking" || state === "installing"

    // Updates to these need a restart to take effect.
    readonly property var restartPackages: /^(kernel|linux|glibc|systemd|mesa|nvidia|dbus|grub2|linux-firmware|amd-ucode|intel-ucode)/

    // --- Parsing --------------------------------------------------------

    // dnf check-update:  "firefox.x86_64   133.0-1.fc41   updates"
    // pacman checkupdates: "firefox 132.0-1 -> 133.0-1"
    // flatpak remote-ls: "org.gnome.Calculator\t46.1"
    function parseSystem(lines) {
        const out = [];
        for (const raw of lines) {
            const line = raw.trim();
            if (line === "" || /^(Last metadata|Obsoleting|Security:|Updating|Repositories loaded|Upgrades|Available upgrades)/i.test(line))
                continue;
            const f = line.split(/\s+/);
            if (manager === "pacman") {
                if (f.length >= 4 && f[2] === "->")
                    out.push({ name: f[0], version: f[3], source: "system" });
            } else if (f.length >= 3 && f[0].includes(".")) {
                const name = f[0].replace(/\.[^.]+$/, ""); // drop ".x86_64"
                out.push({ name, version: f[1], source: "system" });
            }
        }
        return out;
    }

    function parseFlatpak(lines) {
        return lines.filter(l => l.trim() !== "").map(l => {
            const f = l.split("\t");
            return { name: f[0].trim(), version: (f[1] ?? "").trim(), source: "flatpak" };
        });
    }

    // Progress from install output: dnf5 "[ 12/120]", dnf4 "  12/120",
    // pacman "(12/120)".
    function readProgress(line) {
        const m = line.match(/[\[(\s](\d+)\s*\/\s*(\d+)[\])\s]/);
        if (m) {
            const n = parseInt(m[1]);
            const total = parseInt(m[2]);
            if (total > 0 && n <= total)
                progress = n / total;
        }
    }

    // --- Actions --------------------------------------------------------

    // refresh: download fresh package lists first (the "Check again"
    // button). Without it, use the lists Fedora keeps up to date itself
    // (dnf-makecache), which is quick and doesn't lock dnf, so it never
    // gets in the way of your own dnf commands.
    function check(refresh) {
        if (!ready || busy || manager === "")
            return;
        state = "checking";
        message = "";
        checkProc.refresh = refresh === true;
        checkProc.running = true;
    }

    function install() {
        if (busy || count === 0)
            return;
        state = "installing";
        message = "";
        log = [];
        progress = -1;
        restartNeeded = updates.some(u => u.source === "system" && restartPackages.test(u.name));
        if (systemCount > 0)
            startSystemInstall();
        else
            startFlatpakInstall();
    }

    function startSystemInstall() {
        phase = "system";
        progress = -1;
        installProc.command = manager === "dnf"
            ? ["pkexec", "dnf", "upgrade", "-y", "--refresh"]
            : ["pkexec", "pacman", "-Syu", "--noconfirm"];
        installProc.running = true;
    }

    function startFlatpakInstall() {
        phase = "flatpak";
        progress = -1;
        installProc.command = ["flatpak", "update", "-y", "--noninteractive"];
        installProc.running = true;
    }

    function restart() {
        restartProc.running = true;
    }

    function addLog(line) {
        const l = log.concat([line]);
        log = l.length > 200 ? l.slice(l.length - 200) : l;
    }

    // --- Processes ------------------------------------------------------

    Process {
        id: detect
        running: true
        command: ["sh", "-c", "command -v dnf >/dev/null && echo dnf; command -v pacman >/dev/null && echo pacman; command -v flatpak >/dev/null && echo flatpak"]
        stdout: SplitParser {
            onRead: data => {
                const d = data.trim();
                if ((d === "dnf" || d === "pacman") && root.manager === "")
                    root.manager = d;
                if (d === "flatpak")
                    root.hasFlatpak = true;
            }
        }
        onExited: root.ready = true
    }

    // Check system packages, then Flatpaks. Exit code 100 from dnf means
    // "updates available"; checkupdates exits 2 for "none".
    Process {
        id: checkProc
        property var lines: []
        property bool refresh: false
        command: root.manager === "dnf"
            ? (refresh
                ? ["sh", "-c", "dnf -q check-update --refresh 2>/dev/null; c=$?; if [ $c -ne 0 ] && [ $c -ne 100 ]; then dnf -q check-update 2>/dev/null; c=$?; fi; [ $c -eq 0 ] || [ $c -eq 100 ]"]
                // Cached lists only; if there are none yet, a normal check.
                : ["sh", "-c", "dnf -q -C check-update 2>/dev/null; c=$?; if [ $c -ne 0 ] && [ $c -ne 100 ]; then dnf -q check-update 2>/dev/null; c=$?; fi; [ $c -eq 0 ] || [ $c -eq 100 ]"])
            : ["sh", "-c", "if command -v checkupdates >/dev/null; then checkupdates; c=$?; [ $c -eq 0 ] || [ $c -eq 2 ]; else pacman -Qu; true; fi"]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: data => checkProc.lines.push(data)
        }
        onExited: (code, status) => {
            if (code !== 0) {
                root.state = "failed";
                root.message = "Couldn't check for updates. Check your internet connection.";
                return;
            }
            root.updates = root.parseSystem(lines);
            if (root.hasFlatpak)
                flatpakCheck.running = true;
            else
                root.finishCheck();
        }
    }

    Process {
        id: flatpakCheck
        property var lines: []
        command: ["flatpak", "remote-ls", "--updates", "--columns=application,version"]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: data => flatpakCheck.lines.push(data)
        }
        onExited: {
            root.updates = root.updates.concat(root.parseFlatpak(lines));
            root.finishCheck();
        }
    }

    function finishCheck() {
        lastChecked = Date.now();
        state = count > 0 ? "available" : "none";
        if (count > 0 && notifyNext) {
            notifyNext = false;
            notifier.command = ["notify-send", "-a", "System updates", "-i", "system-software-update",
                count === 1 ? "1 update available" : `${count} updates available`,
                "Open Settings › System updates to install them."];
            notifier.running = true;
        }
    }

    property bool notifyNext: false

    Process {
        id: notifier
    }

    Process {
        id: installProc
        stdout: SplitParser {
            onRead: data => {
                root.addLog(data);
                root.readProgress(" " + data + " ");
            }
        }
        stderr: SplitParser {
            onRead: data => root.addLog(data)
        }
        onExited: (code, status) => {
            if (code === 126 || code === 127) {
                // pkexec: authentication cancelled or not allowed
                root.state = "available";
                root.message = "Cancelled: the password prompt was closed.";
                return;
            }
            if (code !== 0) {
                root.state = "failed";
                root.message = root.phase === "flatpak" ? "Couldn't update Flatpak apps." : "Couldn't install system updates.";
                return;
            }
            if (root.phase === "system" && root.flatpakCount > 0) {
                root.startFlatpakInstall();
                return;
            }
            root.state = "done";
            root.updates = [];
            root.progress = 1;
            root.message = root.restartNeeded ? "Restart to finish updating." : "All updates are installed.";
        }
    }

    Process {
        id: restartProc
        command: ["systemctl", "reboot"]
    }

    // --- Background checks ----------------------------------------------

    Timer {
        // First check a few minutes after login, then every 6 hours.
        interval: root.lastChecked === 0 ? 3 * 60 * 1000 : 6 * 3600 * 1000
        running: root.ready && root.manager !== "" && Config.autoCheckUpdates
        repeat: true
        onTriggered: {
            if (!root.busy) {
                root.notifyNext = true;
                root.check();
            }
        }
    }

    IpcHandler {
        target: "updates"

        function check(): void {
            root.check(true);
        }

        function install(): void {
            root.install();
        }
    }
}
