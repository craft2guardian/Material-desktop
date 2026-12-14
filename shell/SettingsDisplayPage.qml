// Settings > Display: brightness, Night light, and for each screen its
// resolution, refresh rate, scale, rotation and position. With several
// screens, a picture of their arrangement picks which one to change.
import QtQuick
import QtQuick.Layouts

Item {
    id: page

    property string selectedName: ""
    property string picker: ""          // "" | "resolution" | "refresh"

    readonly property var outputs: DisplayService.outputs
    readonly property var sel: outputs.find(o => o.name === selectedName)
        ?? DisplayService.enabledOutputs[0] ?? outputs[0] ?? null
    readonly property var selMode: sel ? DisplayService.currentMode(sel) : null
    readonly property bool multi: outputs.length > 1

    // The other screen the selected one is positioned against.
    readonly property var other: sel ? (DisplayService.enabledOutputs.find(o => o.name !== sel.name) ?? null) : null

    readonly property string relation: {
        if (!sel || !other)
            return "";
        const ls = DisplayService.logicalSize(sel);
        const lo = DisplayService.logicalSize(other);
        if (sel.x + ls.w <= other.x)
            return "left";
        if (sel.x >= other.x + lo.w)
            return "right";
        if (sel.y + ls.h <= other.y)
            return "above";
        if (sel.y >= other.y + lo.h)
            return "below";
        return "";
    }

    function placeSelected(where) {
        const ls = DisplayService.logicalSize(sel);
        const lo = DisplayService.logicalSize(other);
        const pos = {
            left: [other.x - ls.w, other.y],
            right: [other.x + lo.w, other.y],
            above: [other.x, other.y - ls.h],
            below: [other.x, other.y + lo.h]
        }[where];
        DisplayService.apply(sel.name, { pos: `${pos[0]},${pos[1]}` });
    }

    Component.onCompleted: {
        DisplayService.refresh();
        DisplayService.readBrightness();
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
                title: "Display"
                showBack: false
            }

            // --- Brightness and Night light -------------------------------

            SectionLabel { text: "Brightness & colour" }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                SettingsBlock {
                    visible: DisplayService.hasBacklight
                    last: false
                    title: "Brightness"

                    M3Slider {
                        Layout.fillWidth: true
                        icon: "brightness_6"
                        value: DisplayService.brightness
                        onMoved: v => DisplayService.setBrightness(v)
                    }
                }

                SettingsRow {
                    first: !DisplayService.hasBacklight
                    last: !DisplayService.nightLight
                    icon: "nightlight"
                    iconBg: DisplayService.nightLight ? "#E9C16C" : Theme.m3surfaceContainerHighest
                    iconFg: DisplayService.nightLight ? "#3F2E00" : Theme.m3onSurface
                    title: "Night light"
                    subtitle: DisplayService.nightLightAvailable
                        ? "Warmer colours, easier on your eyes at night"
                        : "Install gammastep to use Night light: sudo dnf install gammastep"
                    clickable: DisplayService.nightLightAvailable
                    onClicked: DisplayService.setNightLight(!DisplayService.nightLight)

                    M3Switch {
                        visible: DisplayService.nightLightAvailable
                        checked: DisplayService.nightLight
                        onToggled: DisplayService.setNightLight(!DisplayService.nightLight)
                    }
                }

                SettingsBlock {
                    visible: DisplayService.nightLight
                    first: false
                    title: "Warmth"
                    subtitle: `${DisplayService.nightLightTemp} K`

                    // Right = warmer (lower kelvin): 6000 K .. 2500 K
                    M3Slider {
                        Layout.fillWidth: true
                        icon: "wb_twilight"
                        showValue: false
                        value: (6000 - DisplayService.nightLightTemp) / 3500
                        onMoved: v => DisplayService.setNightLightTemp(6000 - v * 3500)
                    }
                }
            }

            // --- Screens --------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: page.multi ? "Screens" : "Screen"
            }

            SettingsRow {
                visible: !DisplayService.available
                icon: "error"
                iconBg: Theme.m3surfaceContainerHighest
                title: "Can't read screen settings"
                subtitle: "Install wlr-randr to change resolution, scale and rotation: sudo dnf install wlr-randr"
            }

            // Arrangement picture (several screens): click one to select it.
            Rectangle {
                id: arrangement
                visible: page.multi && DisplayService.available
                Layout.fillWidth: true
                implicitHeight: 200
                radius: 24
                color: Theme.m3surfaceContainer

                readonly property var rects: {
                    const list = DisplayService.enabledOutputs.map(o => {
                        const s = DisplayService.logicalSize(o);
                        return { o, x: o.x, y: o.y, w: s.w, h: s.h };
                    });
                    if (list.length === 0)
                        return [];
                    const minX = Math.min(...list.map(r => r.x));
                    const minY = Math.min(...list.map(r => r.y));
                    const maxX = Math.max(...list.map(r => r.x + r.w));
                    const maxY = Math.max(...list.map(r => r.y + r.h));
                    const k = Math.min((width - 64) / (maxX - minX), (height - 48) / (maxY - minY));
                    const offX = (width - (maxX - minX) * k) / 2;
                    const offY = (height - (maxY - minY) * k) / 2;
                    return list.map((r, i) => ({
                        o: r.o, n: i + 1,
                        x: offX + (r.x - minX) * k, y: offY + (r.y - minY) * k,
                        w: r.w * k - 4, h: r.h * k - 4
                    }));
                }

                Repeater {
                    model: arrangement.rects
                    delegate: Rectangle {
                        id: screenBox

                        required property var modelData
                        readonly property bool isSel: page.sel && modelData.o.name === page.sel.name

                        x: modelData.x
                        y: modelData.y
                        width: modelData.w
                        height: modelData.h
                        radius: 12
                        color: isSel ? Theme.m3primaryContainer : Theme.m3surfaceContainerHighest
                        border.width: isSel ? 2 : 0
                        border.color: Theme.m3primary
                        Behavior on x { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: screenBox.modelData.n
                            color: screenBox.isSel ? Theme.m3onPrimaryContainer : Theme.m3onSurface
                            font.family: Theme.font
                            font.pixelSize: Theme.px(22)
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                page.selectedName = screenBox.modelData.o.name;
                                page.picker = "";
                            }
                        }
                    }
                }
            }

            // Selected screen's settings
            ColumnLayout {
                visible: page.sel !== null && DisplayService.available
                Layout.fillWidth: true
                spacing: 2

                SettingsRow {
                    icon: "desktop_windows"
                    iconBg: Theme.m3primaryContainer
                    iconFg: Theme.m3onPrimaryContainer
                    last: false
                    title: page.sel ? DisplayService.displayName(page.sel) : ""
                    subtitle: page.sel ? page.sel.name + (page.multi && !page.sel.enabled ? " · off" : "") : ""

                    M3Switch {
                        visible: page.multi
                        checked: page.sel?.enabled ?? false
                        onToggled: DisplayService.apply(page.sel.name, { enabled: !page.sel.enabled })
                    }
                }

                // Resolution
                SettingsRow {
                    visible: page.sel?.enabled ?? false
                    first: false
                    last: false
                    title: "Resolution"
                    subtitle: page.selMode
                        ? `${page.selMode.w} × ${page.selMode.h}` + (page.selMode.preferred ? " (recommended)" : "")
                        : ""
                    clickable: true
                    onClicked: page.picker = page.picker === "resolution" ? "" : "resolution"

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.picker === "resolution" ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.picker === "resolution" && (page.sel?.enabled ?? false)

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: resList.implicitHeight + 16
                        radius: 6
                        color: Theme.m3surfaceContainer

                        ColumnLayout {
                            id: resList
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 8
                            spacing: 2

                            Repeater {
                                model: page.sel ? DisplayService.resolutions(page.sel) : []
                                delegate: ChoiceRow {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    icon: "aspect_ratio"
                                    title: `${modelData.w} × ${modelData.h}` + (modelData.preferred ? " (recommended)" : "")
                                    selected: page.selMode && page.selMode.w === modelData.w && page.selMode.h === modelData.h
                                    onClicked: {
                                        // Keep the refresh rate if this resolution has it.
                                        const rates = DisplayService.refreshRates(page.sel, modelData.w, modelData.h);
                                        const m = rates.find(r => Math.abs(r.refresh - (page.selMode?.refresh ?? 0)) < 0.5) ?? rates[0];
                                        page.picker = "";
                                        DisplayService.apply(page.sel.name, { mode: DisplayService.modeString(m) });
                                    }
                                }
                            }
                        }
                    }
                }

                // Refresh rate
                SettingsRow {
                    id: refreshRow
                    visible: page.sel?.enabled ?? false
                    first: false
                    last: false
                    title: "Refresh rate"
                    subtitle: page.selMode && page.selMode.refresh > 0 ? `${page.selMode.refresh.toFixed(page.selMode.refresh % 1 > 0.05 && page.selMode.refresh % 1 < 0.95 ? 2 : 0)} Hz` : "Unknown"
                    clickable: page.sel ? DisplayService.refreshRates(page.sel, page.selMode?.w ?? 0, page.selMode?.h ?? 0).length > 1 : false
                    onClicked: page.picker = page.picker === "refresh" ? "" : "refresh"

                    MaterialIcon {
                        visible: refreshRow.clickable
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.picker === "refresh" ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.picker === "refresh" && (page.sel?.enabled ?? false)

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: rateList.implicitHeight + 16
                        radius: 6
                        color: Theme.m3surfaceContainer

                        ColumnLayout {
                            id: rateList
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 8
                            spacing: 2

                            Repeater {
                                model: page.sel && page.selMode ? DisplayService.refreshRates(page.sel, page.selMode.w, page.selMode.h) : []
                                delegate: ChoiceRow {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    icon: "speed"
                                    title: `${modelData.refresh.toFixed(2)} Hz`
                                    selected: page.selMode && Math.abs(page.selMode.refresh - modelData.refresh) < 0.001
                                    onClicked: {
                                        page.picker = "";
                                        DisplayService.apply(page.sel.name, { mode: DisplayService.modeString(modelData) });
                                    }
                                }
                            }
                        }
                    }
                }

                // Scale
                SettingsBlock {
                    visible: page.sel?.enabled ?? false
                    first: false
                    last: false
                    title: "Scale"
                    subtitle: "Makes text and apps bigger or smaller"

                    SegmentedButtons {
                        readonly property var options: [1, 1.25, 1.5, 1.75, 2]
                        segmentWidth: (col.width - 32 - 8) / 5
                        current: options.find(s => Math.abs(s - (page.sel?.scale ?? 1)) < 0.01) ?? -1
                        model: options.map(s => ({ id: s, label: `${Math.round(s * 100)}%` }))
                        onSelected: id => DisplayService.apply(page.sel.name, { scale: id })
                    }
                }

                // Rotation
                SettingsBlock {
                    visible: page.sel?.enabled ?? false
                    first: false
                    last: !(page.multi && page.other)
                    title: "Rotation"

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 6) / 4
                        current: page.sel?.transform ?? "normal"
                        model: [
                            { id: "normal", label: "Normal" },
                            { id: "90", label: "90°" },
                            { id: "180", label: "180°" },
                            { id: "270", label: "270°" }
                        ]
                        onSelected: id => DisplayService.apply(page.sel.name, { transform: id })
                    }
                }

                // Position next to the other screen
                SettingsBlock {
                    visible: (page.sel?.enabled ?? false) && page.multi && page.other !== null
                    first: false
                    title: "Position"
                    subtitle: page.other ? `Where this screen sits next to ${DisplayService.displayName(page.other)}` : ""

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 6) / 4
                        current: page.relation
                        model: [
                            { id: "left", label: "Left", icon: "west" },
                            { id: "right", label: "Right", icon: "east" },
                            { id: "above", label: "Above", icon: "north" },
                            { id: "below", label: "Below", icon: "south" }
                        ]
                        onSelected: id => page.placeSelected(id)
                    }
                }
            }
        }
    }
}
