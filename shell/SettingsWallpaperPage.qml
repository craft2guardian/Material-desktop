// Settings > Wallpaper & style: current wallpaper, pictures from your
// Pictures folder to choose from, and colour info. Choosing a wallpaper
// also makes a new colour scheme from it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: page

    readonly property string picturesDir: `${Quickshell.env("HOME")}/Pictures`
    property var pictures: []
    property bool loading: true

    // Find images in ~/Pictures (two levels deep, newest first, up to 60).
    Process {
        id: finder
        property var found: []
        running: true
        command: ["sh", "-c",
            'find "$1" -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) -printf "%T@ %p\\n" 2>/dev/null | sort -rn | head -n 60 | cut -d" " -f2-',
            "sh", page.picturesDir]
        onStarted: found = []
        stdout: SplitParser {
            onRead: data => finder.found.push(data)
        }
        onExited: {
            page.pictures = found;
            page.loading = false;
        }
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
                title: "Wallpaper & style"
                showBack: false
            }

            // Current wallpaper
            ClippingRectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width * 9 / 16
                radius: 24
                color: Theme.m3surfaceContainer

                Image {
                    anchors.fill: parent
                    source: "file://" + WallpaperService.path
                    sourceSize: Qt.size(1280, 720)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: WallpaperService.path === WallpaperService.defaultPath
                        ? "Default wallpaper"
                        : WallpaperService.path.split("/").pop()
                    elide: Text.ElideMiddle
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                }
                M3Button {
                    visible: WallpaperService.path !== WallpaperService.defaultPath
                    text: "Use default"
                    kind: "tonal"
                    onClicked: WallpaperService.reset()
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "Your pictures"
            }

            Text {
                visible: !page.loading && page.pictures.length === 0
                Layout.fillWidth: true
                Layout.leftMargin: 4
                wrapMode: Text.Wrap
                text: `No pictures found. Put images in ${page.picturesDir} to choose them here.`
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
            }

            // Thumbnails
            Grid {
                id: grid
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor((col.width + spacing) / (180 + spacing)))
                spacing: 8

                readonly property real cellWidth: (col.width - (columns - 1) * spacing) / columns

                Repeater {
                    model: page.pictures
                    delegate: Item {
                        id: thumb

                        required property string modelData
                        readonly property bool current: WallpaperService.path === modelData

                        width: grid.cellWidth
                        height: width * 9 / 16

                        ClippingRectangle {
                            anchors.fill: parent
                            radius: thumb.current ? 24 : 16
                            color: Theme.m3surfaceContainer
                            Behavior on radius { NumberAnimation { duration: Theme.durationMedium } }

                            Image {
                                anchors.fill: parent
                                source: "file://" + thumb.modelData
                                sourceSize: Qt.size(320, 180)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }

                        // Selected ring and check badge
                        Rectangle {
                            visible: thumb.current
                            anchors.fill: parent
                            radius: 24
                            color: "transparent"
                            border.width: 3
                            border.color: Theme.m3primary
                        }
                        Rectangle {
                            visible: thumb.current
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 8
                            width: 28
                            height: 28
                            radius: 14
                            color: Theme.m3primary
                            MaterialIcon {
                                anchors.centerIn: parent
                                icon: "check"
                                size: 18
                                color: Theme.m3onPrimary
                            }
                        }

                        MouseArea {
                            id: thumbMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: WallpaperService.set(thumb.modelData)
                        }

                        scale: thumbMouse.pressed ? 0.96 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.durationShort } }
                    }
                }
            }

            SectionLabel {
                Layout.topMargin: 8
                text: "Colours"
            }

            SettingsRow {
                icon: "palette"
                iconBg: Theme.m3primaryContainer
                iconFg: Theme.m3onPrimaryContainer
                title: "Colours from wallpaper"
                subtitle: "The shell and window title bars follow your wallpaper's colours. Colour presets and light mode are coming next."

                // A peek at the current scheme
                Row {
                    spacing: 4
                    Repeater {
                        model: [Theme.m3primary, Theme.m3secondaryContainer, Theme.m3tertiaryContainer, Theme.m3surfaceContainerHighest]
                        delegate: Rectangle {
                            required property color modelData
                            width: 20
                            height: 20
                            radius: 10
                            color: modelData
                        }
                    }
                }
            }
        }
    }
}
