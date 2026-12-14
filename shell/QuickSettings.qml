// Quick settings panel: opens from the taskbar's status chip.
// Main page: 2x2 tiles, then edit / settings buttons.
// Tile chevrons open detail pages (Wi-Fi so far), which slide in.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Popout {
    id: qs

    shown: Popouts.quickSettings
    alignRight: true
    cardWidth: 400
    cardHeight: page === "wifi" ? 520 : mainPage.implicitHeight + 32
    WlrLayershell.namespace: "material-desktop-quicksettings"

    // "main" | "wifi"
    property string page: "main"

    function openPage(name) {
        page = name;
        if (name === "wifi")
            Network.scan();
    }

    onShownChanged: {
        if (shown) {
            page = "main";
            Network.refresh();
        }
    }

    // --- Main page --------------------------------------------------------

    ColumnLayout {
        id: mainPage

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        spacing: 12

        // Shared-axis transition: slides left and fades as a page opens.
        opacity: qs.page === "main" ? 1 : 0
        visible: opacity > 0
        transform: Translate {
            x: qs.page === "main" ? 0 : -40
            Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
        }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Grid {
            columns: 2
            spacing: 8

            QsTile {
                width: (qs.cardWidth - 40) / 2
                icon: Network.icon
                title: "Wi-Fi"
                subtitle: Network.statusText
                active: Network.enabled
                available: Network.available
                hasDetails: true
                onToggled: Network.setEnabled(!Network.enabled)
                onOpened: qs.openPage("wifi")
            }

            // TODO: make these work (BlueZ, notifications, wlsunset/gammastep).
            QsTile {
                width: (qs.cardWidth - 40) / 2
                icon: "bluetooth"
                title: "Bluetooth"
                subtitle: "Coming soon"
                available: false
            }

            QsTile {
                width: (qs.cardWidth - 40) / 2
                icon: "do_not_disturb_on"
                title: "Do not disturb"
                subtitle: "Coming soon"
                available: false
            }

            QsTile {
                width: (qs.cardWidth - 40) / 2
                icon: "nightlight"
                title: "Night light"
                subtitle: "Coming soon"
                available: false
            }
        }

        // Edit tiles / settings (from the sketch). TODO: wire up.
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Item { Layout.fillWidth: true }

            IconButton {
                icon: "edit"
                opacity: 0.5
            }
            IconButton {
                icon: "settings"
                opacity: 0.5
            }
        }
    }

    // --- Wi-Fi page ------------------------------------------------------

    WifiPage {
        anchors.fill: parent

        opacity: qs.page === "wifi" ? 1 : 0
        visible: opacity > 0
        transform: Translate {
            x: qs.page === "wifi" ? 0 : 40
            Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
        }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        onBack: qs.page = "main"
    }
}
