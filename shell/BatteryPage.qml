// Battery page: charge, time left, health, and power mode.
import QtQuick
import QtQuick.Layouts

Item {
    id: page

    signal back
    property bool showBack: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        PageHeader {
            Layout.fillWidth: true
            title: BatteryService.available ? "Battery" : "Power"
            showBack: page.showBack
            onBack: page.back()
        }

        // Big charge readout
        RowLayout {
            visible: BatteryService.available
            Layout.fillWidth: true
            Layout.leftMargin: 8
            spacing: 16

            MaterialIcon {
                icon: BatteryService.icon
                size: 48
                filled: true
                color: BatteryService.low ? Theme.m3error : Theme.m3primary
            }

            ColumnLayout {
                spacing: 0
                Text {
                    text: `${Math.round(BatteryService.percent)}%`
                    color: Theme.m3onSurface
                    font.family: Theme.font
                    font.pixelSize: Theme.px(36)
                    font.weight: Font.Medium
                }
                Text {
                    text: BatteryService.statusText
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                }
            }
        }

        // Charge bar
        Rectangle {
            visible: BatteryService.available
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            implicitHeight: 8
            radius: 4
            color: Theme.m3secondaryContainer

            Rectangle {
                width: parent.width * Math.min(1, BatteryService.percent / 100)
                height: parent.height
                radius: 4
                color: BatteryService.low ? Theme.m3error : Theme.m3primary
                Behavior on width { NumberAnimation { duration: Theme.durationMedium } }
            }
        }

        Text {
            visible: BatteryService.healthSupported && BatteryService.health > 0
            Layout.leftMargin: 8
            text: `Battery health: ${Math.round(BatteryService.health)}%`
            color: Theme.m3onSurfaceVariant
            font.family: Theme.font
            font.pixelSize: Theme.labelMedium
        }

        SectionLabel {
            Layout.topMargin: 8
            text: "Power mode"
        }

        // M3 segmented buttons
        Row {
            Layout.fillWidth: true
            spacing: 2

            Repeater {
                model: BatteryService.profiles
                delegate: Rectangle {
                    id: seg

                    required property var modelData
                    required property int index
                    readonly property bool selected: BatteryService.profile === modelData.id
                    readonly property int count: BatteryService.profiles.length

                    width: (page.width - 32 - (count - 1) * 2) / count
                    height: 44
                    // Rounded outer corners only, as in M3 segmented buttons.
                    topLeftRadius: index === 0 ? 22 : 6
                    bottomLeftRadius: index === 0 ? 22 : 6
                    topRightRadius: index === count - 1 ? 22 : 6
                    bottomRightRadius: index === count - 1 ? 22 : 6
                    color: selected ? Theme.m3secondaryContainer : Theme.m3surfaceContainerHighest
                    Behavior on color { ColorAnimation { duration: Theme.durationShort } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        MaterialIcon {
                            icon: seg.selected ? "check" : seg.modelData.icon
                            size: 18
                            color: seg.selected ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                        }
                        Text {
                            text: seg.modelData.label
                            color: seg.selected ? Theme.m3onSecondaryContainer : Theme.m3onSurface
                            font.family: Theme.font
                            font.pixelSize: Theme.labelMedium
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BatteryService.setProfile(seg.modelData.id)
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
