// Settings > Keyboard: layouts (add, remove, switch shortcut), typing
// repeat, Num Lock, and a list of desktop shortcuts.
import QtQuick
import QtQuick.Layouts

Item {
    id: page

    property bool adding: false
    property string query: ""

    readonly property var matches: {
        const q = query.trim().toLowerCase();
        const active = InputService.activeLayouts;
        return InputService.layouts
            .filter(l => !active.includes(l.code) && (q === "" || l.name.toLowerCase().includes(q) || l.code === q))
            .slice(0, 8);
    }

    Component.onCompleted: InputService.reload()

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
                title: "Keyboard"
                showBack: false
            }

            // --- Layouts --------------------------------------------------

            SectionLabel { text: "Layouts" }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: InputService.activeLayouts
                    delegate: SettingsRow {
                        id: layoutRow
                        required property string modelData
                        required property int index
                        first: index === 0
                        last: false
                        icon: "keyboard"
                        iconBg: index === 0 ? Theme.m3primaryContainer : Theme.m3surfaceContainerHighest
                        iconFg: index === 0 ? Theme.m3onPrimaryContainer : Theme.m3onSurface
                        title: InputService.layoutName(modelData)
                        subtitle: index === 0 ? `${modelData} · default` : modelData

                        IconButton {
                            visible: layoutRow.index > 0
                            icon: "arrow_upward"
                            onClicked: {
                                const l = InputService.activeLayouts.slice();
                                l.splice(layoutRow.index, 1);
                                l.splice(layoutRow.index - 1, 0, layoutRow.modelData);
                                InputService.setLayouts(l);
                            }
                        }
                        IconButton {
                            visible: InputService.activeLayouts.length > 1
                            icon: "delete"
                            onClicked: InputService.setLayouts(InputService.activeLayouts.filter(c => c !== layoutRow.modelData))
                        }
                    }
                }

                SettingsRow {
                    first: false
                    last: !page.adding
                    icon: "add"
                    iconBg: Theme.m3surfaceContainerHighest
                    title: "Add a layout"
                    clickable: true
                    onClicked: page.adding = !page.adding

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.adding ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.adding

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: addCol.implicitHeight + 16
                        radius: 6
                        color: Theme.m3surfaceContainer

                        ColumnLayout {
                            id: addCol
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
                                        id: layoutSearch
                                        Layout.fillWidth: true
                                        color: Theme.m3onSurface
                                        font.family: Theme.font
                                        font.pixelSize: Theme.bodyLarge
                                        clip: true
                                        onTextChanged: page.query = text
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: layoutSearch.text === ""
                                            text: "Search layouts, e.g. German"
                                            color: Theme.m3onSurfaceVariant
                                            font: layoutSearch.font
                                        }
                                    }
                                }
                            }

                            Repeater {
                                model: page.matches
                                delegate: ChoiceRow {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    icon: "keyboard"
                                    title: modelData.name
                                    subtitle: modelData.code
                                    onClicked: {
                                        InputService.setLayouts(InputService.activeLayouts.concat([modelData.code]));
                                        layoutSearch.text = "";
                                        page.adding = false;
                                    }
                                }
                            }
                        }
                    }
                }
            }

            SettingsBlock {
                visible: InputService.activeLayouts.length > 1
                title: "Switch layouts with"

                SegmentedButtons {
                    segmentWidth: (col.width - 32 - 4) / 3
                    current: InputService.switchOption
                    model: [
                        { id: "grp:alt_shift_toggle", label: "Alt + Shift" },
                        { id: "grp:ctrl_shift_toggle", label: "Ctrl + Shift" },
                        { id: "grp:caps_toggle", label: "Caps Lock" }
                    ]
                    onSelected: id => InputService.setSwitchOption(id)
                }
            }

            // --- Typing ---------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Typing"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                SettingsBlock {
                    last: false
                    title: "Repeat delay"
                    subtitle: `Hold a key ${InputService.number("keyboard.repeatDelay", 600)} ms before it repeats`

                    // 150 ms .. 1000 ms
                    M3Slider {
                        Layout.fillWidth: true
                        icon: "timer"
                        showValue: false
                        value: (InputService.number("keyboard.repeatDelay", 600) - 150) / 850
                        onMoved: v => InputService.set("keyboard.repeatDelay", Math.round((150 + v * 850) / 10) * 10)
                    }
                }

                SettingsBlock {
                    first: false
                    last: false
                    title: "Repeat speed"
                    subtitle: `${InputService.number("keyboard.repeatRate", 25)} characters a second`

                    // 10 .. 60 per second
                    M3Slider {
                        Layout.fillWidth: true
                        icon: "fast_forward"
                        showValue: false
                        value: (InputService.number("keyboard.repeatRate", 25) - 10) / 50
                        onMoved: v => InputService.set("keyboard.repeatRate", Math.round(10 + v * 50))
                    }
                }

                // Try it out
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 56
                    radius: 6
                    color: Theme.m3surfaceContainer

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 8
                        radius: 20
                        color: Theme.m3surfaceContainerHighest
                        border.width: testField.activeFocus ? 2 : 0
                        border.color: Theme.m3primary

                        TextInput {
                            id: testField
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.m3onSurface
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyMedium
                            clip: true
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: testField.text === ""
                                text: "Type here to test (hold a key)"
                                color: Theme.m3onSurfaceVariant
                                font: testField.font
                            }
                        }
                    }
                }

                SettingsRow {
                    first: false
                    title: "Num Lock on at startup"
                    clickable: true
                    onClicked: InputService.set("keyboard.numlock", InputService.flag("keyboard.numlock", false) ? "off" : "on")

                    M3Switch {
                        checked: InputService.flag("keyboard.numlock", false)
                        onToggled: InputService.set("keyboard.numlock", checked ? "off" : "on")
                    }
                }
            }

            // --- Shortcuts --------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Shortcuts"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    id: shortcuts
                    model: [
                        { keys: "Super", action: "Open the launcher" },
                        { keys: "Super + Space", action: "Open the launcher" },
                        { keys: "Ctrl + Space", action: "Search apps, settings and files" },
                        { keys: "Super + ← / →", action: "Snap window to the left / right half" },
                        { keys: "Super + ↑ / ↓", action: "Maximise / minimise" },
                        { keys: "Alt + Tab", action: "Switch windows" },
                        { keys: "Super + = / − / 0", action: "Magnifier: zoom in / out / on-off (if turned on in Accessibility)" }
                    ]
                    delegate: SettingsRow {
                        id: shortcutRow
                        required property var modelData
                        required property int index
                        first: index === 0
                        last: index === shortcuts.count - 1
                        title: modelData.action

                        Rectangle {
                            implicitHeight: 32
                            implicitWidth: keysText.implicitWidth + 20
                            radius: 8
                            color: Theme.m3surfaceContainerHighest
                            Text {
                                id: keysText
                                anchors.centerIn: parent
                                text: shortcutRow.modelData.keys
                                color: Theme.m3onSurface
                                font.family: Theme.font
                                font.pixelSize: Theme.labelMedium
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }
        }
    }
}
