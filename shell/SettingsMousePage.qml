// Settings > Mouse & touchpad
import QtQuick
import QtQuick.Layouts

Item {
    id: page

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
                title: "Mouse & touchpad"
                showBack: false
            }

            // --- Mouse ----------------------------------------------------

            SectionLabel { text: "Mouse" }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                SettingsBlock {
                    last: false
                    title: "Pointer speed"

                    M3Slider {
                        Layout.fillWidth: true
                        icon: "speed"
                        showValue: false
                        value: (InputService.number("mouse.pointerSpeed", 0) + 1) / 2
                        onMoved: v => InputService.set("mouse.pointerSpeed", (v * 2 - 1).toFixed(2))
                    }
                }

                SettingsRow {
                    id: accelRow
                    first: false
                    last: false
                    title: "Pointer acceleration"
                    subtitle: "The pointer goes further when you move the mouse faster"
                    clickable: true
                    readonly property bool on: InputService.text("mouse.accelProfile", "adaptive") !== "flat"
                    onClicked: InputService.set("mouse.accelProfile", on ? "flat" : "adaptive")

                    M3Switch {
                        checked: accelRow.on
                        onToggled: InputService.set("mouse.accelProfile", accelRow.on ? "flat" : "adaptive")
                    }
                }

                SettingsRow {
                    first: false
                    last: false
                    title: "Natural scrolling"
                    subtitle: "Scrolling moves the content, like on a phone"
                    clickable: true
                    onClicked: InputService.set("mouse.naturalScroll", InputService.flag("mouse.naturalScroll", false) ? "no" : "yes")

                    M3Switch {
                        checked: InputService.flag("mouse.naturalScroll", false)
                        onToggled: InputService.set("mouse.naturalScroll", checked ? "no" : "yes")
                    }
                }

                SettingsRow {
                    first: false
                    title: "Primary button"
                    subtitle: "Swap buttons for left-handed use"

                    SegmentedButtons {
                        segmentWidth: 90
                        current: InputService.flag("mouse.leftHanded", false) ? "right" : "left"
                        model: [
                            { id: "left", label: "Left" },
                            { id: "right", label: "Right" }
                        ]
                        onSelected: id => InputService.set("mouse.leftHanded", id === "right" ? "yes" : "no")
                    }
                }
            }

            // --- Touchpad -------------------------------------------------

            SectionLabel {
                visible: InputService.hasTouchpad
                Layout.topMargin: 8
                text: "Touchpad"
            }

            ColumnLayout {
                visible: InputService.hasTouchpad
                Layout.fillWidth: true
                spacing: 2

                SettingsBlock {
                    last: false
                    title: "Pointer speed"

                    M3Slider {
                        Layout.fillWidth: true
                        icon: "speed"
                        showValue: false
                        value: (InputService.number("touchpad.pointerSpeed", 0) + 1) / 2
                        onMoved: v => InputService.set("touchpad.pointerSpeed", (v * 2 - 1).toFixed(2))
                    }
                }

                Repeater {
                    model: [
                        { key: "touchpad.tap", title: "Tap to click", subtitle: "Tap the touchpad instead of pressing it", def: true },
                        { key: "touchpad.tapAndDrag", title: "Tap and drag", subtitle: "Double-tap and hold to drag", def: true },
                        { key: "touchpad.naturalScroll", title: "Natural scrolling", subtitle: "Content follows your fingers", def: false },
                        { key: "touchpad.disableWhileTyping", title: "Ignore while typing", subtitle: "Stops your palm moving the pointer", def: true }
                    ]
                    delegate: SettingsRow {
                        id: tpRow
                        required property var modelData
                        readonly property bool on: InputService.flag(modelData.key, modelData.def)
                        first: false
                        last: false
                        title: modelData.title
                        subtitle: modelData.subtitle
                        clickable: true
                        onClicked: InputService.set(modelData.key, on ? "no" : "yes")

                        M3Switch {
                            checked: tpRow.on
                            onToggled: InputService.set(tpRow.modelData.key, tpRow.on ? "no" : "yes")
                        }
                    }
                }

                SettingsBlock {
                    first: false
                    last: false
                    title: "Scrolling"

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 2) / 2
                        current: InputService.text("touchpad.scrollMethod", "twofinger")
                        model: [
                            { id: "twofinger", label: "Two fingers" },
                            { id: "edge", label: "Right edge" }
                        ]
                        onSelected: id => InputService.set("touchpad.scrollMethod", id)
                    }
                }

                SettingsBlock {
                    first: false
                    title: "Right-click"

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 2) / 2
                        current: InputService.text("touchpad.clickMethod", "buttonAreas") === "clickfinger" ? "clickfinger" : "buttonAreas"
                        model: [
                            { id: "buttonAreas", label: "Bottom-right corner" },
                            { id: "clickfinger", label: "Click with two fingers" }
                        ]
                        onSelected: id => InputService.set("touchpad.clickMethod", id)
                    }
                }
            }

            // --- Windows --------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Windows"
            }

            SettingsRow {
                title: "Focus follows mouse"
                subtitle: "The window under the pointer gets keyboard focus, without clicking"
                clickable: true
                onClicked: InputService.set("focus.followMouse", InputService.flag("focus.followMouse", false) ? "no" : "yes")

                M3Switch {
                    checked: InputService.flag("focus.followMouse", false)
                    onToggled: InputService.set("focus.followMouse", checked ? "no" : "yes")
                }
            }
        }
    }
}
