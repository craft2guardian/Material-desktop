// Settings > About & updates: Material Desktop version and updates, and
// system information.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: page

    // --- Material Desktop version and updates ---------------------------

    property string repo: ""
    property string version: ""
    property string updateState: "idle"   // idle | checking | current | available | error | updating
    property int behind: 0
    property var incoming: []             // commit subjects

    // System info, key -> value
    property var info: ({})

    readonly property var infoRows: [
        { key: "host", label: "Device name", icon: "computer" },
        { key: "os", label: "Operating system", icon: "deployed_code" },
        { key: "kernel", label: "Kernel", icon: "terminal" },
        { key: "cpu", label: "Processor", icon: "memory" },
        { key: "memory", label: "Memory", icon: "memory_alt" },
        { key: "gpu", label: "Graphics", icon: "videogame_asset" },
        { key: "disk", label: "Storage (system drive)", icon: "hard_drive" },
        { key: "uptime", label: "Uptime", icon: "schedule" },
        { key: "quickshell", label: "Quickshell", icon: "widgets" },
        { key: "labwc", label: "labwc", icon: "select_window" }
    ].filter(r => (info[r.key] ?? "") !== "")

    function checkForUpdates() {
        if (repo === "" || updateState === "checking" || updateState === "updating")
            return;
        updateState = "checking";
        checker.running = true;
    }

    // Find the repo: the shell folder is a symlink into it.
    Process {
        id: findRepo
        running: true
        command: ["sh", "-c", 'dirname "$(readlink -f "$HOME/.config/quickshell/material-desktop")"']
        stdout: SplitParser {
            onRead: data => page.repo = data.trim()
        }
        onExited: {
            versionProc.running = true;
            page.checkForUpdates();
        }
    }

    Process {
        id: versionProc
        command: ["git", "-C", page.repo, "log", "-1", "--format=%h · %cd", "--date=format:%d %b %Y"]
        stdout: SplitParser {
            onRead: data => page.version = data.trim()
        }
    }

    // Fetch, then report how many commits we're behind and what they are.
    Process {
        id: checker
        property var lines: []
        command: ["sh", "-c",
            'git -C "$1" fetch --quiet origin main || exit 1; git -C "$1" rev-list --count HEAD..origin/main; git -C "$1" log --format=%s -n 6 HEAD..origin/main',
            "sh", page.repo]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: data => checker.lines.push(data)
        }
        onExited: (code, status) => {
            if (code !== 0 || lines.length === 0) {
                page.updateState = "error";
                return;
            }
            page.behind = parseInt(lines[0]) || 0;
            page.incoming = lines.slice(1);
            page.updateState = page.behind > 0 ? "available" : "current";
        }
    }

    // Runs scripts/update.sh, which stops the shell, pulls, reinstalls and
    // starts it again.
    Process {
        id: updater
        command: ["sh", `${page.repo}/scripts/update.sh`]
    }

    // --- System information ---------------------------------------------

    Process {
        id: sysinfo
        property var collected: ({})
        running: true
        command: ["sh", "-c", [
            '. /etc/os-release 2>/dev/null; echo "os=${PRETTY_NAME:-Linux}"',
            'echo "host=$(cat /proc/sys/kernel/hostname)"',
            'echo "kernel=$(uname -r)"',
            'echo "cpu=$(grep -m1 "model name" /proc/cpuinfo | cut -d: -f2- | sed "s/^ *//") ($(nproc) threads)"',
            'echo "memory=$(awk "/MemTotal/ {printf \\"%.1f GB\\", \\$2/1048576}" /proc/meminfo)"',
            'echo "gpu=$(lspci 2>/dev/null | grep -Ei "vga|3d|display" | head -n1 | cut -d: -f3- | sed "s/^ *//")"',
            'echo "disk=$(df -h --output=used,size / | tail -n1 | awk "{print \\$1 \\" used of \\" \\$2}")"',
            'echo "uptime=$(uptime -p | sed "s/^up //")"',
            'echo "quickshell=$(qs --version 2>/dev/null | head -n1 | cut -d"(" -f1)"',
            'echo "labwc=$(labwc --version 2>/dev/null | head -n1)"'
        ].join("\n")]
        onStarted: collected = {}
        stdout: SplitParser {
            onRead: data => {
                const i = data.indexOf("=");
                if (i > 0)
                    sysinfo.collected[data.slice(0, i)] = data.slice(i + 1).trim();
            }
        }
        onExited: page.info = Object.assign({}, collected)
    }

    // --- Layout -----------------------------------------------------------

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.implicitHeight + 32
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col
            x: 16
            y: 16
            width: flick.width - 32
            spacing: 12

            PageHeader {
                Layout.fillWidth: true
                title: "About & updates"
                showBack: false
            }

            // Hero card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 120
                radius: 28
                color: Theme.m3primaryContainer

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 24
                    spacing: 20

                    Rectangle {
                        implicitWidth: 64
                        implicitHeight: 64
                        radius: 20
                        color: Theme.m3primary
                        MaterialIcon {
                            anchors.centerIn: parent
                            icon: "desktop_windows"
                            size: 34
                            filled: true
                            color: Theme.m3onPrimary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: "Material Desktop"
                            color: Theme.m3onPrimaryContainer
                            font.family: Theme.font
                            font.pixelSize: Theme.px(24)
                            font.weight: Font.Medium
                        }
                        Text {
                            Layout.fillWidth: true
                            text: page.version !== "" ? `Version ${page.version}` : "Version unknown"
                            color: Theme.m3onPrimaryContainer
                            opacity: 0.8
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyMedium
                        }
                        Text {
                            Layout.fillWidth: true
                            text: page.info.host ? `on ${page.info.host}` : ""
                            color: Theme.m3onPrimaryContainer
                            opacity: 0.8
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyMedium
                        }
                    }
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "Material Desktop updates"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                SettingsRow {
                    last: page.updateState !== "available"
                    icon: page.updateState === "available" ? "system_update" : page.updateState === "error" ? "error" : "check_circle"
                    iconBg: page.updateState === "available" ? Theme.m3primary : Theme.m3surfaceContainerHighest
                    iconFg: page.updateState === "available" ? Theme.m3onPrimary : Theme.m3onSurface
                    title: {
                        switch (page.updateState) {
                        case "checking": return "Checking for updates…";
                        case "current": return "Material Desktop is up to date";
                        case "available": return page.behind === 1 ? "1 update available" : `${page.behind} updates available`;
                        case "updating": return "Updating…";
                        case "error": return "Couldn't check for updates";
                        default: return "Updates";
                        }
                    }
                    subtitle: {
                        switch (page.updateState) {
                        case "updating": return "The shell will restart in a moment.";
                        case "error": return page.repo === "" ? "Couldn't find the Material Desktop folder." : "Check your internet connection and try again.";
                        default: return page.repo;
                        }
                    }

                    M3Button {
                        visible: page.updateState !== "available" && page.updateState !== "updating"
                        enabled: page.updateState !== "checking"
                        text: "Check"
                        kind: "tonal"
                        onClicked: page.checkForUpdates()
                    }
                    M3Button {
                        visible: page.updateState === "available"
                        text: "Update now"
                        onClicked: {
                            page.updateState = "updating";
                            updater.startDetached();
                        }
                    }
                }

                // What's new
                SettingsRow {
                    visible: page.updateState === "available"
                    first: false
                    title: "What's new"
                    subtitle: page.incoming.map(s => "• " + s).join("\n")
                        + (page.behind > page.incoming.length ? `\n… and ${page.behind - page.incoming.length} more` : "")
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "System"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: page.infoRows
                    delegate: SettingsRow {
                        required property var modelData
                        required property int index
                        first: index === 0
                        last: index === page.infoRows.length - 1
                        icon: modelData.icon
                        iconBg: Theme.m3surfaceContainerHighest
                        iconFg: Theme.m3onSurfaceVariant
                        title: modelData.label
                        subtitle: page.info[modelData.key]
                    }
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "System updates"
            }

            SettingsRow {
                icon: "system_update"
                iconBg: Theme.m3surfaceContainerHighest
                iconFg: Theme.m3onSurfaceVariant
                title: "Operating system and app updates"
                subtitle: UpdateService.state === "available"
                    ? (UpdateService.count === 1 ? "1 update available" : `${UpdateService.count} updates available`)
                    : "Fedora / Arch packages and Flatpak apps"
                clickable: true
                chevron: true
                onClicked: SettingsApp.page = "updates"
            }
        }
    }
}
