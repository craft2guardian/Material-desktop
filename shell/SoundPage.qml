// Sound page: output volume and device, microphone volume and device.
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
            title: "Sound"
            showBack: page.showBack
            onBack: page.back()
        }

        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content
                width: flick.width
                spacing: 4

                // --- Output ---
                SectionLabel { text: "Output" }

                M3Slider {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.bottomMargin: 8
                    icon: AudioService.icon
                    value: AudioService.muted ? 0 : AudioService.volume
                    onMoved: v => AudioService.setVolume(v)
                    onIconClicked: AudioService.toggleMute()
                }

                Repeater {
                    model: AudioService.outputs
                    delegate: ChoiceRow {
                        required property var modelData
                        Layout.fillWidth: true
                        icon: AudioService.deviceIcon(modelData, false)
                        title: AudioService.name(modelData)
                        selected: modelData === AudioService.sink
                        onClicked: AudioService.setOutput(modelData)
                    }
                }

                // --- Input ---
                SectionLabel {
                    Layout.topMargin: 12
                    text: "Microphone"
                }

                M3Slider {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.bottomMargin: 8
                    icon: AudioService.micIcon
                    value: AudioService.micMuted ? 0 : AudioService.micVolume
                    onMoved: v => AudioService.setMicVolume(v)
                    onIconClicked: AudioService.toggleMicMute()
                }

                Repeater {
                    model: AudioService.inputs
                    delegate: ChoiceRow {
                        required property var modelData
                        Layout.fillWidth: true
                        icon: AudioService.deviceIcon(modelData, true)
                        title: AudioService.name(modelData)
                        selected: modelData === AudioService.source
                        onClicked: AudioService.setInput(modelData)
                    }
                }

                Text {
                    visible: AudioService.outputs.length === 0 && AudioService.inputs.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 24
                    text: "No sound devices found"
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                }
            }
        }
    }
}
