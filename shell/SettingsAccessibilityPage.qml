// Settings > Accessibility: text size, cursor size, magnifier, and
// reduce motion.
import QtQuick
import QtQuick.Layouts

Item {
    id: page

    Component.onCompleted: InputService.reload()

    function setTextScale(scale) {
        Config.set("textScale", scale);
        // GTK apps follow too.
        InputService.gsettings("org.gnome.desktop.interface", "text-scaling-factor", String(scale));
    }

    function setReduceMotion(on) {
        Config.set("reduceMotion", on);
        InputService.gsettings("org.gnome.desktop.interface", "enable-animations", on ? "false" : "true");
    }

    readonly property bool magnifierOn: InputService.flag("magnifier.keys", false)
    readonly property bool magnifierFull: InputService.number("magnifier.width", 400) < 0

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
                title: "Accessibility"
                showBack: false
            }

            // --- Seeing -----------------------------------------------------

            SectionLabel { text: "Seeing" }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                SettingsBlock {
                    last: false
                    title: "Text size"
                    subtitle: "For the desktop and apps that follow your system settings"

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 6) / 4
                        current: [1, 1.15, 1.3, 1.5].find(s => Math.abs(s - Config.textScale) < 0.01) ?? -1
                        model: [
                            { id: 1, label: "Default" },
                            { id: 1.15, label: "Large" },
                            { id: 1.3, label: "Larger" },
                            { id: 1.5, label: "Largest" }
                        ]
                        onSelected: id => page.setTextScale(id)
                    }

                    // Preview at the chosen size
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        text: "The quick brown fox jumps over the lazy dog."
                        wrapMode: Text.Wrap
                        color: Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyLarge
                    }
                }

                SettingsBlock {
                    first: false
                    last: false
                    title: "Pointer size"
                    subtitle: "Applies to new windows straight away, and everywhere after you log out and back in"

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 6) / 4
                        current: InputService.number("env.XCURSOR_SIZE", 24)
                        model: [
                            { id: 24, label: "Default" },
                            { id: 32, label: "Large" },
                            { id: 48, label: "Larger" },
                            { id: 64, label: "Largest" }
                        ]
                        onSelected: id => InputService.setCursorSize(id)
                    }
                }

                SettingsRow {
                    first: false
                    last: !page.magnifierOn
                    icon: "zoom_in"
                    iconBg: page.magnifierOn ? Theme.m3primary : Theme.m3surfaceContainerHighest
                    iconFg: page.magnifierOn ? Theme.m3onPrimary : Theme.m3onSurface
                    title: "Magnifier"
                    subtitle: "Super + = to zoom in, Super + − to zoom out, Super + 0 to turn it on or off"
                    clickable: true
                    onClicked: InputService.set("magnifier.keys", page.magnifierOn ? "no" : "yes")

                    M3Switch {
                        checked: page.magnifierOn
                        onToggled: InputService.set("magnifier.keys", page.magnifierOn ? "no" : "yes")
                    }
                }

                SettingsBlock {
                    visible: page.magnifierOn
                    first: false
                    title: "Magnifier view"

                    SegmentedButtons {
                        segmentWidth: (col.width - 32 - 2) / 2
                        current: page.magnifierFull ? "full" : "lens"
                        model: [
                            { id: "lens", label: "Lens around the pointer", icon: "center_focus_strong" },
                            { id: "full", label: "Full screen", icon: "fullscreen" }
                        ]
                        onSelected: id => {
                            const size = id === "full" ? -1 : 400;
                            InputService.set("magnifier.width", size);
                            InputService.set("magnifier.height", size);
                        }
                    }
                }
            }

            // --- Motion ------------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Motion"
            }

            SettingsRow {
                icon: "animation"
                iconBg: Config.reduceMotion ? Theme.m3primary : Theme.m3surfaceContainerHighest
                iconFg: Config.reduceMotion ? Theme.m3onPrimary : Theme.m3onSurface
                title: "Reduce motion"
                subtitle: "Turn off animations in the desktop and in apps that support it"
                clickable: true
                onClicked: page.setReduceMotion(!Config.reduceMotion)

                M3Switch {
                    checked: Config.reduceMotion
                    onToggled: page.setReduceMotion(!Config.reduceMotion)
                }
            }

            // --- Hearing & interaction ---------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Notifications"
            }

            SettingsRow {
                icon: "timer"
                iconBg: Theme.m3surfaceContainerHighest
                title: "Notification time"
                subtitle: "How long pop-up notifications stay on screen"

                SegmentedButtons {
                    segmentWidth: 76
                    current: Config.notificationSeconds
                    model: [
                        { id: 6, label: "6 s" },
                        { id: 10, label: "10 s" },
                        { id: 20, label: "20 s" },
                        { id: 60, label: "1 min" }
                    ]
                    onSelected: id => Config.set("notificationSeconds", id)
                }
            }
        }
    }
}
