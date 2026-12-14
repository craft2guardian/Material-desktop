// The search window (opens from the taskbar's search pill, or Ctrl+Space).
// Separate from the start menu: one box searches apps, settings, files,
// does sums and runs commands. Results on the left, a preview with
// actions on the right. ↑/↓ to move, Enter to open, Esc to close.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland

Popout {
    id: win

    shown: Popouts.search
    cardWidth: 780
    cardHeight: 560
    WlrLayershell.namespace: "material-desktop-search"

    property int sel: -1

    readonly property var results: SearchService.results
    readonly property var current: sel >= 0 && sel < results.length ? results[sel] : null

    function firstItem() {
        return results.findIndex(r => r.kind !== "header");
    }

    function move(delta) {
        let i = sel;
        do {
            i += delta;
        } while (i >= 0 && i < results.length && results[i].kind === "header");
        if (i >= 0 && i < results.length) {
            sel = i;
            list.positionViewAtIndex(i, ListView.Contain);
        }
    }

    onResultsChanged: sel = firstItem()

    onShownChanged: {
        if (shown) {
            field.text = "";
            field.forceActiveFocus();
        }
    }

    // --- Search field -------------------------------------------------------

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 16

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 60
            radius: 30
            color: Theme.m3surfaceContainerHighest
            border.width: field.activeFocus ? 2 : 0
            border.color: Theme.m3primary

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 12
                spacing: 14

                MaterialIcon {
                    icon: "search"
                    size: 24
                    color: Theme.m3onSurfaceVariant
                }

                TextInput {
                    id: field
                    Layout.fillWidth: true
                    color: Theme.m3onSurface
                    selectionColor: Theme.m3primaryContainer
                    selectedTextColor: Theme.m3onPrimaryContainer
                    font.family: Theme.font
                    font.pixelSize: Theme.px(18)
                    clip: true
                    onTextChanged: SearchService.query = text

                    Keys.onEscapePressed: Popouts.close()
                    Keys.onDownPressed: win.move(1)
                    Keys.onUpPressed: win.move(-1)
                    Keys.onReturnPressed: SearchService.activate(win.current)
                    Keys.onEnterPressed: SearchService.activate(win.current)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: "Search apps, settings, files and the web"
                        color: Theme.m3onSurfaceVariant
                        font: field.font
                    }
                }

                IconButton {
                    visible: field.text !== ""
                    icon: "close"
                    onClicked: {
                        field.text = "";
                        field.forceActiveFocus();
                    }
                }
            }
        }

        // --- Suggestions (empty search) -----------------------------------

        ColumnLayout {
            visible: SearchService.q === ""
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            SectionLabel { text: "Your apps" }

            RowLayout {
                Layout.fillWidth: true
                spacing: 0
                Repeater {
                    model: Config.pinnedApps.map(id => DesktopEntries.byId(id)).filter(e => e !== null).slice(0, 7)
                    delegate: AppTile {
                        required property var modelData
                        Layout.preferredWidth: (win.cardWidth - 40) / 7
                        entry: modelData
                        onActivated: {
                            modelData.execute();
                            Popouts.close();
                        }
                    }
                }
                Item { Layout.fillWidth: true }
            }

            SectionLabel {
                Layout.topMargin: 4
                text: "Settings"
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: SearchService.settingsPages.filter(p => ["network", "bluetooth", "display", "sound", "wallpaper", "updates"].includes(p.id))
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        implicitHeight: 40
                        implicitWidth: chipRow.implicitWidth + 32
                        radius: 12
                        color: chipMouse.containsMouse ? Theme.m3secondaryContainer : Theme.m3surfaceContainerHighest
                        Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                        RowLayout {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 8
                            MaterialIcon { icon: chip.modelData.icon; size: 18 }
                            Text {
                                text: chip.modelData.title
                                color: Theme.m3onSurface
                                font.family: Theme.font
                                font.pixelSize: Theme.bodyMedium
                            }
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                SettingsApp.show(chip.modelData.id);
                            }
                        }
                    }
                }
            }

            SectionLabel {
                Layout.topMargin: 4
                text: "Tips"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { icon: "calculate", text: "Type a sum like 12 * 4.5 to calculate it, then Enter to copy the answer" },
                        { icon: "terminal", text: "Start with > to run a command, e.g. > firefox --private-window" },
                        { icon: "folder", text: "Files in your home folder show up as you type" }
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        spacing: 12
                        MaterialIcon { icon: modelData.icon; size: 18; color: Theme.m3onSurfaceVariant }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.text
                            wrapMode: Text.Wrap
                            color: Theme.m3onSurfaceVariant
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyMedium
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }

        // --- Results and preview --------------------------------------------

        RowLayout {
            visible: SearchService.q !== ""
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16

            ListView {
                id: list
                Layout.preferredWidth: 390
                Layout.fillHeight: true
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: win.results

                delegate: Item {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool header: modelData.kind === "header"
                    readonly property bool isSel: index === win.sel

                    width: list.width
                    height: header ? 36 : 56

                    Text {
                        visible: entry.header
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                        text: entry.modelData.title
                        color: Theme.m3primary
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        visible: !entry.header
                        anchors.fill: parent
                        radius: 16
                        color: entry.isSel ? Theme.m3secondaryContainer
                            : rowMouse.containsMouse ? Theme.m3surfaceContainerHighest
                            : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 14

                            Item {
                                implicitWidth: 32
                                implicitHeight: 32
                                IconImage {
                                    visible: (entry.modelData.iconSource ?? "") !== ""
                                    anchors.centerIn: parent
                                    implicitSize: 32
                                    source: entry.modelData.iconSource ?? ""
                                }
                                MaterialIcon {
                                    visible: (entry.modelData.iconSource ?? "") === ""
                                    anchors.centerIn: parent
                                    icon: entry.modelData.icon ?? ""
                                    size: 24
                                    color: entry.isSel ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: entry.modelData.title
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    color: entry.isSel ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                                    font.family: Theme.font
                                    font.pixelSize: entry.modelData.kind === "calc" ? Theme.px(20) : Theme.bodyLarge
                                    font.weight: entry.modelData.kind === "calc" ? Font.Medium : Font.Normal
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: entry.modelData.subtitle ?? ""
                                    elide: Text.ElideMiddle
                                    textFormat: Text.PlainText
                                    color: entry.isSel ? Theme.m3onSecondaryContainer : Theme.m3onSurfaceVariant
                                    font.family: Theme.font
                                    font.pixelSize: Theme.labelMedium
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.sel = entry.index
                            onClicked: SearchService.activate(entry.modelData)
                        }
                    }
                }

                footer: Text {
                    visible: SearchService.searchingFiles
                    width: list.width
                    height: 32
                    leftPadding: 12
                    verticalAlignment: Text.AlignVCenter
                    text: "Searching files…"
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.labelMedium
                }
            }

            // Preview of the selected result
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 24
                color: Theme.m3surfaceContainer

                ColumnLayout {
                    visible: win.current !== null
                    anchors.centerIn: parent
                    width: parent.width - 48
                    spacing: 12

                    // Big icon
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 88
                        implicitHeight: 88
                        radius: 28
                        color: (win.current?.iconSource ?? "") !== "" ? "transparent" : Theme.m3primaryContainer

                        IconImage {
                            visible: (win.current?.iconSource ?? "") !== ""
                            anchors.centerIn: parent
                            implicitSize: 72
                            source: win.current?.iconSource ?? ""
                        }
                        MaterialIcon {
                            visible: (win.current?.iconSource ?? "") === ""
                            anchors.centerIn: parent
                            icon: win.current?.icon ?? ""
                            size: 44
                            filled: true
                            color: Theme.m3onPrimaryContainer
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: win.current?.title ?? ""
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        color: Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: win.current?.kind === "calc" ? Theme.px(36) : Theme.px(22)
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: {
                            switch (win.current?.kind) {
                            case "app": return "App";
                            case "setting": return "Settings";
                            case "file": return win.current.subtitle;
                            case "calc": return win.current.subtitle;
                            case "command": return "Command";
                            case "web": return Config.searchUrl.split("/")[2] ?? "Web";
                            default: return "";
                            }
                        }
                        wrapMode: Text.WrapAnywhere
                        textFormat: Text.PlainText
                        color: Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                    }

                    // Actions
                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 8
                        spacing: 8

                        M3Button {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                switch (win.current?.kind) {
                                case "setting": return "Open settings";
                                case "calc": return "Copy answer";
                                case "command": return "Run";
                                case "web": return "Search";
                                default: return "Open";
                                }
                            }
                            onClicked: SearchService.activate(win.current)
                        }
                        M3Button {
                            visible: win.current?.kind === "file"
                            Layout.alignment: Qt.AlignHCenter
                            text: "Open folder"
                            kind: "tonal"
                            onClicked: SearchService.openFolder(win.current.data)
                        }
                        M3Button {
                            visible: win.current?.kind === "file"
                            Layout.alignment: Qt.AlignHCenter
                            text: "Copy path"
                            kind: "text"
                            onClicked: Quickshell.clipboardText = win.current.data
                        }
                        M3Button {
                            readonly property bool pinned: win.current?.kind === "app" && Config.pinnedApps.includes(win.current.data.id)
                            visible: win.current?.kind === "app"
                            Layout.alignment: Qt.AlignHCenter
                            text: pinned ? "Unpin from taskbar" : "Pin to taskbar"
                            kind: "tonal"
                            onClicked: pinned ? Config.unpin(win.current.data.id) : Config.pin(win.current.data.id)
                        }
                    }
                }

                // Nothing found
                ColumnLayout {
                    visible: win.current === null
                    anchors.centerIn: parent
                    spacing: 8
                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        icon: "search_off"
                        size: 40
                        color: Theme.m3onSurfaceVariant
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No results"
                        color: Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                    }
                }
            }
        }
    }
}
