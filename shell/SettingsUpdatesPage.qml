// Settings > System updates: check for and install OS package and
// Flatpak updates, with progress, details and a restart prompt.
import QtQuick
import QtQuick.Layouts

Item {
    id: page

    property bool showSystemList: false
    property bool showFlatpakList: false
    property bool showDetails: false

    readonly property string st: UpdateService.state
    readonly property bool supported: UpdateService.manager !== ""

    Component.onCompleted: {
        if (st === "idle" || (st === "none" && Date.now() - UpdateService.lastChecked > 15 * 60 * 1000))
            UpdateService.check();
    }

    // Check once detection has finished, if we opened before it did.
    Connections {
        target: UpdateService
        function onReadyChanged() {
            if (UpdateService.ready && UpdateService.state === "idle")
                UpdateService.check();
        }
    }

    function lastCheckedText() {
        if (!UpdateService.lastChecked)
            return "";
        const d = new Date(UpdateService.lastChecked);
        return "Last checked at " + Qt.formatTime(d, "hh:mm");
    }

    component PackageList: Rectangle {
        id: pl
        property var items: []
        Layout.fillWidth: true
        implicitHeight: list.implicitHeight + 16
        radius: 6
        color: Theme.m3surfaceContainer

        ColumnLayout {
            id: list
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 6

            Repeater {
                model: pl.items.slice(0, 150)
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 12
                    Text {
                        Layout.fillWidth: true
                        text: modelData.name
                        elide: Text.ElideRight
                        color: Theme.m3onSurface
                        font.family: Theme.font
                        font.pixelSize: Theme.bodyMedium
                    }
                    Text {
                        text: modelData.version
                        color: Theme.m3onSurfaceVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.labelMedium
                    }
                }
            }
            Text {
                visible: pl.items.length > 150
                text: `… and ${pl.items.length - 150} more`
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.labelMedium
            }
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
                title: "System updates"
                showBack: false
            }

            // --- Status card ----------------------------------------------

            Rectangle {
                id: statusCard
                Layout.fillWidth: true
                implicitHeight: statusCol.implicitHeight + 48
                radius: 28
                color: page.st === "available" || page.st === "installing" ? Theme.m3primaryContainer
                    : page.st === "failed" ? Theme.m3surfaceContainerHigh
                    : Theme.m3surfaceContainer
                Behavior on color { ColorAnimation { duration: Theme.durationMedium } }

                readonly property color fg: page.st === "available" || page.st === "installing"
                    ? Theme.m3onPrimaryContainer : Theme.m3onSurface

                ColumnLayout {
                    id: statusCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 24
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 20

                        Rectangle {
                            implicitWidth: 56
                            implicitHeight: 56
                            radius: 18
                            color: page.st === "failed" ? Theme.m3error : Theme.m3primary
                            MaterialIcon {
                                anchors.centerIn: parent
                                size: 30
                                filled: true
                                color: page.st === "failed" ? "#601410" : Theme.m3onPrimary
                                icon: {
                                    switch (page.st) {
                                    case "none": return "verified";
                                    case "done": return UpdateService.restartNeeded ? "restart_alt" : "check_circle";
                                    case "failed": return "error";
                                    case "checking": return "sync";
                                    default: return "system_update";
                                    }
                                }
                                RotationAnimation on rotation {
                                    running: page.st === "checking"
                                    from: 0
                                    to: 360
                                    duration: 1200
                                    loops: Animation.Infinite
                                    onRunningChanged: if (!running) parent.rotation = 0
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                color: statusCard.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.px(22)
                                text: {
                                    if (!page.supported && UpdateService.ready)
                                        return "Updates aren't supported here yet";
                                    switch (page.st) {
                                    case "checking": return "Checking for updates…";
                                    case "none": return "Your system is up to date";
                                    case "available": return UpdateService.count === 1 ? "1 update available" : `${UpdateService.count} updates available`;
                                    case "installing": return UpdateService.progress >= 0
                                        ? `Installing updates… ${Math.round(UpdateService.progress * 100)}%`
                                        : (UpdateService.phase === "flatpak" ? "Updating apps…" : "Installing updates…");
                                    case "done": return UpdateService.restartNeeded ? "Restart to finish" : "Updates installed";
                                    case "failed": return "Something went wrong";
                                    default: return "System updates";
                                    }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                color: statusCard.fg
                                opacity: 0.8
                                font.family: Theme.font
                                font.pixelSize: Theme.bodyMedium
                                text: {
                                    if (!page.supported && UpdateService.ready)
                                        return "Material Desktop can update systems that use dnf (Fedora) or pacman (Arch).";
                                    if (UpdateService.message !== "")
                                        return UpdateService.message;
                                    if (page.st === "installing")
                                        return "You'll be asked for your password. You can keep working while updates install.";
                                    if (page.st === "available") {
                                        const parts = [];
                                        if (UpdateService.systemCount > 0)
                                            parts.push(`${UpdateService.systemCount} system`);
                                        if (UpdateService.flatpakCount > 0)
                                            parts.push(`${UpdateService.flatpakCount} app`);
                                        return parts.join(" and ") + (UpdateService.count === 1 ? " update" : " updates") + (UpdateService.restartNeeded || UpdateService.updates.some(u => u.source === "system" && UpdateService.restartPackages.test(u.name)) ? " · restart needed afterwards" : "");
                                    }
                                    return page.lastCheckedText();
                                }
                            }
                        }
                    }

                    // Progress bar while installing (moving stripe when the
                    // percentage isn't known yet).
                    Rectangle {
                        id: track
                        visible: page.st === "installing"
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Theme.m3secondaryContainer
                        clip: true

                        Rectangle {
                            visible: UpdateService.progress >= 0
                            height: parent.height
                            radius: 3
                            width: parent.width * Math.max(0, UpdateService.progress)
                            color: Theme.m3primary
                            Behavior on width { NumberAnimation { duration: Theme.ms(400); easing.type: Easing.OutCubic } }
                        }

                        Rectangle {
                            id: stripe
                            visible: UpdateService.progress < 0
                            height: parent.height
                            radius: 3
                            width: parent.width * 0.3
                            color: Theme.m3primary
                            NumberAnimation on x {
                                running: track.visible && UpdateService.progress < 0
                                from: -track.width * 0.3
                                to: track.width
                                duration: 1400
                                loops: Animation.Infinite
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 8

                        M3Button {
                            visible: page.supported && (page.st === "none" || page.st === "failed" || page.st === "idle" || page.st === "available")
                            text: "Check again"
                            kind: page.st === "available" ? "text" : "tonal"
                            onClicked: UpdateService.check(true)
                        }
                        M3Button {
                            visible: page.st === "available"
                            text: "Install now"
                            onClicked: UpdateService.install()
                        }
                        M3Button {
                            visible: page.st === "done" && UpdateService.restartNeeded
                            text: "Restart now"
                            onClicked: UpdateService.restart()
                        }
                    }
                }
            }

            // --- What will be updated ---------------------------------------

            SectionLabel {
                visible: UpdateService.count > 0
                Layout.topMargin: 8
                text: "Updates"
            }

            ColumnLayout {
                visible: UpdateService.count > 0
                Layout.fillWidth: true
                spacing: 2

                SettingsRow {
                    visible: UpdateService.systemCount > 0
                    last: !page.showSystemList && UpdateService.flatpakCount === 0
                    icon: "deployed_code"
                    iconBg: Theme.m3surfaceContainerHighest
                    title: "System packages"
                    subtitle: UpdateService.systemCount === 1 ? "1 package" : `${UpdateService.systemCount} packages`
                    clickable: true
                    onClicked: page.showSystemList = !page.showSystemList

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.showSystemList ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.showSystemList && UpdateService.systemCount > 0
                    PackageList {
                        items: UpdateService.updates.filter(u => u.source === "system")
                    }
                }

                SettingsRow {
                    visible: UpdateService.flatpakCount > 0
                    first: UpdateService.systemCount === 0
                    last: !page.showFlatpakList
                    icon: "apps"
                    iconBg: Theme.m3surfaceContainerHighest
                    title: "Apps (Flatpak)"
                    subtitle: UpdateService.flatpakCount === 1 ? "1 app" : `${UpdateService.flatpakCount} apps`
                    clickable: true
                    onClicked: page.showFlatpakList = !page.showFlatpakList

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.showFlatpakList ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.showFlatpakList && UpdateService.flatpakCount > 0
                    PackageList {
                        items: UpdateService.updates.filter(u => u.source === "flatpak")
                    }
                }
            }

            // --- Install details ------------------------------------------

            SectionLabel {
                visible: UpdateService.log.length > 0
                Layout.topMargin: 8
                text: "Details"
            }

            ColumnLayout {
                visible: UpdateService.log.length > 0
                Layout.fillWidth: true
                spacing: 2

                SettingsRow {
                    last: !page.showDetails
                    icon: "terminal"
                    iconBg: Theme.m3surfaceContainerHighest
                    title: page.showDetails ? "Hide details" : "Show details"
                    subtitle: UpdateService.log[UpdateService.log.length - 1] ?? ""
                    clickable: true
                    onClicked: page.showDetails = !page.showDetails

                    MaterialIcon {
                        icon: "expand_more"
                        color: Theme.m3onSurfaceVariant
                        rotation: page.showDetails ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutQuint } }
                    }
                }

                Expander {
                    expanded: page.showDetails

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: logText.implicitHeight + 24
                        radius: 6
                        color: Theme.m3surface

                        Text {
                            id: logText
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            text: UpdateService.log.slice(-14).join("\n")
                            wrapMode: Text.WrapAnywhere
                            textFormat: Text.PlainText
                            color: Theme.m3onSurfaceVariant
                            font.family: "monospace"
                            font.pixelSize: Theme.px(12)
                        }
                    }
                }
            }

            // --- Options --------------------------------------------------

            SectionLabel {
                Layout.topMargin: 8
                text: "Options"
            }

            SettingsRow {
                icon: "schedule"
                iconBg: Theme.m3surfaceContainerHighest
                title: "Check automatically"
                subtitle: "Look for updates in the background and send a notification when some are ready"
                clickable: true
                onClicked: Config.set("autoCheckUpdates", !Config.autoCheckUpdates)

                M3Switch {
                    checked: Config.autoCheckUpdates
                    onToggled: Config.set("autoCheckUpdates", !Config.autoCheckUpdates)
                }
            }
        }
    }
}
