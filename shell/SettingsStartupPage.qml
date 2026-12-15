// Settings > Startup apps: what starts when you log in. Uses the
// standard autostart folders (~/.config/autostart, /etc/xdg/autostart)
// through scripts/autostart.py, so apps that add themselves (Nextcloud,
// Discord, …) show up here too.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: page

    readonly property string script: `${Quickshell.env("HOME")}/.config/material-desktop/scripts/autostart.py`

    property var items: []
    property bool loaded: false
    property bool addingApp: false
    property bool addingCommand: false
    property string appQuery: ""

    function reload() {
        listProc.running = true;
    }

    function run(args) {
        actionProc.command = ["python3", script].concat(args);
        actionProc.running = true;
    }

    // Optimistic update, so switches respond at once.
    function setEnabled(file, on) {
        items = items.map(i => i.file === file ? Object.assign({}, i, { enabled: on }) : i);
        run(["set", file, on ? "on" : "off"]);
    }

    readonly property var appMatches: {
        const q = appQuery.trim().toLowerCase();
        if (q === "")
            return [];
        const taken = items.map(i => i.file.replace(/\.desktop$/, ""));
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && !taken.includes(e.id) && e.name.toLowerCase().includes(q))
            .sort((a, b) => a.name.localeCompare(b.name))
            .slice(0, 6);
    }

    Component.onCompleted: reload()

    Process {
        id: listProc
        property string out: ""
        command: ["python3", page.script, "list"]
        onStarted: out = ""
        stdout: SplitParser {
            onRead: data => listProc.out += data
        }
        onExited: (code, status) => {
            if (code === 0) {
                try {
                    page.items = JSON.parse(out);
                } catch (e) {
                    console.warn("autostart: couldn't read list", e);
                }
            }
            page.loaded = true;
        }
    }

    Process {
        id: actionProc
        onExited: page.reload()
    }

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
                title: "Startup apps"
                showBack: false
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                wrapMode: Text.Wrap
                text: "These start when you log in. Apps that set themselves to start automatically appear here too."
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }

            // --- The list -----------------------------------------------------

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: page.items
                    delegate: SettingsRow {
                        id: row

                        required property var modelData
                        required property int index

                        first: index === 0
                        last: index === page.items.length - 1
                        iconSource: modelData.icon !== "" ? Quickshell.iconPath(modelData.icon, true) : ""
                        icon: modelData.file.startsWith("custom-") ? "terminal" : "apps"
                        iconBg: Theme.m3surfaceContainerHighest
                        iconFg: Theme.m3onSurfaceVariant
                        title: modelData.name
                        subtitle: !modelData.installed ? "Not installed" : (modelData.comment || modelData.exec)
                        opacity: modelData.installed ? 1 : 0.6
                        clickable: modelData.installed
                        onClicked: page.setEnabled(modelData.file, !modelData.enabled)

                        IconButton {
                            visible: row.modelData.removable
                            icon: "delete"
                            onClicked: page.run(["remove", row.modelData.file])
                        }

                        M3Switch {
                            visible: row.modelData.installed
                            checked: row.modelData.enabled
                            onToggled: page.setEnabled(row.modelData.file, !row.modelData.enabled)
                        }
                    }
                }

                SettingsRow {
                    visible: page.loaded && page.items.length === 0
                    icon: "rocket_launch"
                    iconBg: Theme.m3surfaceContainerHighest
                    title: "No startup apps"
                    subtitle: "Add one below"
                }
            }

            // --- Add --------------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Add"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                SettingsRow {
                    last: false
                    icon: "add"
                    iconBg: Theme.m3primaryContainer
                    iconFg: Theme.m3onPrimaryContainer
                    title: "Add an app"
                    clickable: true
                    onClicked: {
                        page.addingApp = !page.addingApp;
                        page.addingCommand = false;
                    }

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.addingApp ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.addingApp

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: appCol.implicitHeight + 16
                        radius: 6
                        color: Theme.m3surfaceContainer

                        ColumnLayout {
                            id: appCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 8
                            spacing: 2

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 48
                                radius: 24
                                color: Theme.m3surfaceContainerHighest

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    spacing: 12
                                    MaterialIcon { icon: "search"; color: Theme.m3onSurfaceVariant }
                                    TextInput {
                                        id: appSearch
                                        Layout.fillWidth: true
                                        color: Theme.m3onSurface
                                        font.family: Theme.font
                                        font.pixelSize: Theme.bodyLarge
                                        clip: true
                                        onTextChanged: page.appQuery = text
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: appSearch.text === ""
                                            text: "Search installed apps"
                                            color: Theme.m3onSurfaceVariant
                                            font: appSearch.font
                                        }
                                    }
                                }
                            }

                            Repeater {
                                model: page.appMatches
                                delegate: Rectangle {
                                    id: match
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 52
                                    radius: 16
                                    color: matchMouse.containsMouse ? Theme.m3surfaceContainerHighest : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 8
                                        spacing: 14
                                        IconImage {
                                            implicitSize: 28
                                            source: Quickshell.iconPath(match.modelData.icon ?? "", "application-x-executable")
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: match.modelData.name
                                            elide: Text.ElideRight
                                            color: Theme.m3onSurface
                                            font.family: Theme.font
                                            font.pixelSize: Theme.bodyLarge
                                        }
                                        M3Button {
                                            text: "Add"
                                            kind: "tonal"
                                            onClicked: {
                                                page.run(["add", match.modelData.id]);
                                                appSearch.text = "";
                                                page.addingApp = false;
                                            }
                                        }
                                    }
                                    MouseArea {
                                        id: matchMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.NoButton
                                    }
                                }
                            }
                        }
                    }
                }

                SettingsRow {
                    first: false
                    last: !page.addingCommand
                    icon: "terminal"
                    iconBg: Theme.m3surfaceContainerHighest
                    title: "Add a command"
                    subtitle: "For scripts and programs without an app entry"
                    clickable: true
                    onClicked: {
                        page.addingCommand = !page.addingCommand;
                        page.addingApp = false;
                    }

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.addingCommand ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.addingCommand

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: cmdCol.implicitHeight + 24
                        radius: 6
                        bottomLeftRadius: 24
                        bottomRightRadius: 24
                        color: Theme.m3surfaceContainer

                        ColumnLayout {
                            id: cmdCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 8

                            Repeater {
                                model: [
                                    { id: "name", hint: "Name, e.g. Sync notes" },
                                    { id: "cmd", hint: "Command, e.g. rclone mount notes: ~/Notes" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 48
                                    radius: 16
                                    color: Theme.m3surfaceContainerHighest
                                    border.width: input.activeFocus ? 2 : 0
                                    border.color: Theme.m3primary

                                    TextInput {
                                        id: input
                                        objectName: modelData.id
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.m3onSurface
                                        font.family: modelData.id === "cmd" ? "monospace" : Theme.font
                                        font.pixelSize: Theme.bodyMedium
                                        clip: true
                                        onTextChanged: {
                                            if (modelData.id === "name")
                                                cmdCol.name = text;
                                            else
                                                cmdCol.cmd = text;
                                        }
                                        Connections {
                                            target: cmdCol
                                            function onClearRequested() {
                                                input.text = "";
                                            }
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: input.text === ""
                                            text: modelData.hint
                                            color: Theme.m3onSurfaceVariant
                                            font.family: Theme.font
                                            font.pixelSize: Theme.bodyMedium
                                        }
                                    }
                                }
                            }

                            property string name: ""
                            property string cmd: ""
                            signal clearRequested

                            M3Button {
                                Layout.alignment: Qt.AlignRight
                                text: "Add"
                                enabled: cmdCol.name.trim() !== "" && cmdCol.cmd.trim() !== ""
                                onClicked: {
                                    page.run(["add-command", cmdCol.name.trim(), cmdCol.cmd.trim()]);
                                    cmdCol.clearRequested();
                                    page.addingCommand = false;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
