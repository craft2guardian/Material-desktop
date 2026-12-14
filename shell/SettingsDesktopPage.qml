// Settings > Desktop & taskbar: taskbar style, and pinned apps (reorder,
// remove, add by searching).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: page

    property string addQuery: ""

    readonly property var pinnedEntries: Config.pinnedApps.map(id => ({ id, entry: DesktopEntries.byId(id) }))

    // Apps matching the search that aren't pinned yet (up to 6).
    readonly property var addResults: {
        const q = addQuery.trim().toLowerCase();
        if (q === "")
            return [];
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && !Config.pinnedApps.includes(e.id) && e.name.toLowerCase().includes(q))
            .sort((a, b) => a.name.localeCompare(b.name))
            .slice(0, 6);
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
                title: "Desktop & taskbar"
                showBack: false
            }

            SectionLabel { text: "Taskbar" }

            SettingsRow {
                title: "Taskbar style"
                subtitle: Config.taskbarStyle === "floating" ? "Rounded, with a gap around it" : "Edge to edge"

                SegmentedButtons {
                    segmentWidth: 116
                    current: Config.taskbarStyle
                    model: [
                        { id: "full", label: "Full" },
                        { id: "floating", label: "Floating" }
                    ]
                    onSelected: id => Config.set("taskbarStyle", id)
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "Pinned apps"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: page.pinnedEntries
                    delegate: SettingsRow {
                        id: pinRow

                        required property var modelData
                        required property int index

                        first: index === 0
                        last: index === page.pinnedEntries.length - 1
                        title: modelData.entry?.name ?? modelData.id
                        subtitle: modelData.entry ? "" : "Not installed (skipped on the taskbar)"

                        IconImage {
                            visible: pinRow.modelData.entry !== null
                            implicitSize: 28
                            source: Quickshell.iconPath(pinRow.modelData.entry?.icon ?? "", "application-x-executable")
                        }
                        Item { implicitWidth: 8 }
                        IconButton {
                            icon: "arrow_upward"
                            opacity: pinRow.index > 0 ? 1 : 0.3
                            onClicked: Config.movePinned(pinRow.modelData.id, -1)
                        }
                        IconButton {
                            icon: "arrow_downward"
                            opacity: pinRow.index < page.pinnedEntries.length - 1 ? 1 : 0.3
                            onClicked: Config.movePinned(pinRow.modelData.id, 1)
                        }
                        IconButton {
                            icon: "keep_off"
                            onClicked: Config.unpin(pinRow.modelData.id)
                        }
                    }
                }

                SettingsRow {
                    visible: page.pinnedEntries.length === 0
                    title: "No pinned apps"
                    subtitle: "Add some below"
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "Pin an app"
            }

            // Search box
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 52
                radius: 26
                color: Theme.m3surfaceContainer

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 12

                    MaterialIcon { icon: "search"; color: Theme.m3onSurfaceVariant }

                    TextInput {
                        id: addSearch
                        Layout.fillWidth: true
                        color: Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyLarge
                        clip: true
                        onTextChanged: page.addQuery = text

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: addSearch.text === ""
                            text: "Search apps to pin"
                            color: Theme.m3onSurfaceVariant
                            font: addSearch.font
                        }
                    }
                }
            }

            ColumnLayout {
                visible: page.addResults.length > 0
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: page.addResults
                    delegate: SettingsRow {
                        id: addRow

                        required property var modelData
                        required property int index

                        first: index === 0
                        last: index === page.addResults.length - 1
                        title: modelData.name
                        subtitle: modelData.genericName ?? ""

                        IconImage {
                            implicitSize: 28
                            source: Quickshell.iconPath(addRow.modelData.icon ?? "", "application-x-executable")
                        }
                        M3Button {
                            text: "Pin"
                            kind: "tonal"
                            onClicked: {
                                Config.pin(addRow.modelData.id);
                                addSearch.text = "";
                            }
                        }
                    }
                }
            }
        }
    }
}
