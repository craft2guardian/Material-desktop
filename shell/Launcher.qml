// Start-menu style launcher: search, pinned apps, all apps, and a
// user / power footer. Opens above the taskbar; Esc or a click outside
// closes it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Popout {
    id: win

    shown: Popouts.launcher
    cardWidth: 640
    cardHeight: 600
    WlrLayershell.namespace: "material-desktop-launcher"

    property string query: ""
    property bool powerMenu: false

    onShownChanged: {
        if (shown) {
            search.text = "";
            powerMenu = false;
            grid.currentIndex = -1;
            grid.positionViewAtBeginning();
            search.forceActiveFocus();
        }
    }

    // --- Data -----------------------------------------------------------

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    readonly property var pinned: Config.pinnedApps
        .map(id => DesktopEntries.byId(id))
        .filter(e => e !== null)
        .slice(0, 6)

    readonly property var results: {
        const q = query.trim().toLowerCase();
        if (q === "")
            return apps;
        const scored = [];
        for (const e of apps) {
            const name = e.name.toLowerCase();
            let score = -1;
            if (name.startsWith(q))
                score = 3;
            else if (name.includes(q))
                score = 2;
            else if ((e.genericName ?? "").toLowerCase().includes(q))
                score = 1;
            else if ((e.keywords ?? []).some(k => k.toLowerCase().includes(q)))
                score = 0;
            if (score >= 0)
                scored.push({ e, score });
        }
        return scored.sort((a, b) => b.score - a.score).map(s => s.e);
    }

    function launch(entry) {
        if (!entry)
            return;
        entry.execute();
        Popouts.close();
    }

    function run(command) {
        Popouts.close();
        runner.command = command;
        runner.startDetached();
    }

    Process {
        id: runner
    }

    // --- Layout (inside the card) ---------------------------------------

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 24
        anchors.leftMargin: 28
        anchors.rightMargin: 28
        spacing: 16

        // Search field
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 56
            radius: 28
            color: Theme.m3surfaceContainerHighest

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 12

                MaterialIcon { icon: "search"; size: 22; color: Theme.m3onSurfaceVariant }

                TextInput {
                    id: search
                    Layout.fillWidth: true
                    color: Theme.m3onSurface
                    selectionColor: Theme.m3primaryContainer
                    selectedTextColor: Theme.m3onPrimaryContainer
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyLarge
                    clip: true
                    onTextChanged: {
                        win.query = text;
                        grid.currentIndex = text === "" ? -1 : 0;
                    }

                    Keys.onEscapePressed: Popouts.close()
                    Keys.onReturnPressed: win.launch(win.results[Math.max(grid.currentIndex, 0)])
                    Keys.onDownPressed: {
                        grid.forceActiveFocus();
                        if (grid.currentIndex < 0)
                            grid.currentIndex = 0;
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "Search apps"
                        color: Theme.m3onSurfaceVariant
                        font: search.font
                    }
                }
            }
        }

        // Pinned (hidden while searching)
        Text {
            visible: win.query === "" && win.pinned.length > 0
            text: "Pinned"
            color: Theme.m3onSurface
            font.family: Theme.font
            font.pixelSize: Theme.titleMedium
            font.weight: Font.Medium
        }

        RowLayout {
            visible: win.query === "" && win.pinned.length > 0
            Layout.fillWidth: true
            spacing: 0
            Repeater {
                model: win.pinned
                delegate: AppTile {
                    required property var modelData
                    Layout.preferredWidth: (win.cardWidth - 56) / 6
                    entry: modelData
                    onActivated: win.launch(modelData)
                }
            }
            Item { Layout.fillWidth: true }
        }

        Text {
            text: win.query === "" ? "All apps" : `Results (${win.results.length})`
            color: Theme.m3onSurface
            font.family: Theme.font
            font.pixelSize: Theme.titleMedium
            font.weight: Font.Medium
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: width / 6
            cellHeight: 96
            model: win.results
            currentIndex: -1
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds

            delegate: AppTile {
                required property var modelData
                required property int index
                width: grid.cellWidth
                entry: modelData
                highlighted: grid.activeFocus && grid.currentIndex === index
                onActivated: win.launch(modelData)
            }

            Keys.onReturnPressed: win.launch(win.results[currentIndex])
            Keys.onEscapePressed: Popouts.close()
            Keys.onUpPressed: event => {
                if (currentIndex < 6)
                    search.forceActiveFocus();
                else
                    moveCurrentIndexUp();
            }

            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                text: "No apps found"
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }
        }

        // Footer: user, lock and power
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: -28
            Layout.rightMargin: -28
            implicitHeight: 68
            color: Theme.m3surfaceContainer

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 28
                anchors.rightMargin: 28
                spacing: 8

                // User
                RowLayout {
                    visible: !win.powerMenu
                    spacing: 12
                    Rectangle {
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: 20
                        color: Theme.m3primary
                        Text {
                            anchors.centerIn: parent
                            text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase()
                            color: Theme.m3onPrimary
                            font.family: Theme.font
                            font.pixelSize: Theme.px(16)
                            font.weight: Font.DemiBold
                        }
                    }
                    Text {
                        text: Quickshell.env("USER") ?? ""
                        color: Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                        font.weight: Font.Medium
                    }
                }

                // Power options (shown after pressing the power button)
                RowLayout {
                    visible: win.powerMenu
                    spacing: 8
                    Repeater {
                        model: [
                            { label: "Log out", cmd: Config.logoutCommand },
                            { label: "Sleep", cmd: Config.suspendCommand },
                            { label: "Restart", cmd: Config.rebootCommand },
                            { label: "Shut down", cmd: Config.poweroffCommand }
                        ]
                        delegate: M3Button {
                            required property var modelData
                            text: modelData.label
                            kind: "tonal"
                            onClicked: win.run(modelData.cmd)
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                IconButton {
                    visible: !win.powerMenu
                    icon: "lock"
                    tonal: true
                    onClicked: win.run(Config.lockCommand)
                }
                IconButton {
                    icon: win.powerMenu ? "close" : "power_settings_new"
                    tonal: true
                    onClicked: win.powerMenu = !win.powerMenu
                }
            }
        }
    }
}
