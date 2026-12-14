// One notification: app, time, close button, image, title, body,
// action buttons and an inline reply field. Used for pop-ups and in the
// notification centre.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle {
    id: card

    required property var notification
    property bool popup: false        // pop-ups use a raised colour and shadow
    property bool showApp: true       // hide when a group header already says it
    signal closeClicked
    signal hovered(bool inside)

    readonly property var n: notification
    readonly property bool critical: n.urgency === NotificationUrgency.Critical
    readonly property string imageSource: NotificationService.iconSource(n.image)
    readonly property string appIconSource: NotificationService.iconSource(n.appIcon)

    implicitHeight: col.implicitHeight + 32
    radius: Theme.radiusLarge - 8
    color: popup ? Theme.m3surfaceContainerHigh : Theme.m3surfaceContainerHighest
    border.width: critical ? 2 : 0
    border.color: Theme.m3error

    // Hover / click layer for the whole card (the default action).
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.m3onSurface
        opacity: cardMouse.pressed ? 0.10 : cardMouse.containsMouse ? 0.05 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durationShort } }
    }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: card.hovered(containsMouse)
        onClicked: NotificationService.activate(card.n)
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 8

        // App row: icon, name, time, close
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            IconImage {
                visible: card.showApp && card.appIconSource !== ""
                implicitSize: 18
                source: card.appIconSource
            }
            Text {
                visible: card.showApp
                text: NotificationService.appName(card.n)
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.labelMedium
                font.weight: Font.Medium
            }
            Text {
                text: (card.showApp ? "· " : "") + NotificationService.timeAgo(card.n)
                color: Theme.m3onSurfaceVariant
                font.family: Theme.font
                font.pixelSize: Theme.labelMedium
            }
            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: closeMouse.containsMouse ? Theme.m3surfaceContainerHighest : "transparent"
                MaterialIcon {
                    anchors.centerIn: parent
                    icon: "close"
                    size: 18
                    color: Theme.m3onSurfaceVariant
                }
                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.closeClicked()
                }
            }
        }

        // Content: image, title and body
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // Image (e.g. a contact photo), with rounded corners.
            ClippingRectangle {
                visible: card.imageSource !== "" && picture.status === Image.Ready
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                Layout.alignment: Qt.AlignTop
                radius: 12
                color: "transparent"

                Image {
                    id: picture
                    anchors.fill: parent
                    source: card.imageSource
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: card.n.summary
                    visible: text !== ""
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: Theme.m3onSurface
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyLarge
                    font.weight: Font.Medium
                }
                Text {
                    Layout.fillWidth: true
                    text: NotificationService.cleanBody(card.n.body)
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    maximumLineCount: card.popup ? 3 : 5
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    linkColor: Theme.m3primary
                    color: Theme.m3onSurfaceVariant
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }
            }
        }

        // Actions
        Flow {
            visible: actionsRepeater.count > 0
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8

            Repeater {
                id: actionsRepeater
                model: card.n.actions.filter(a => a.identifier !== "default" && a.text !== "")
                delegate: M3Button {
                    required property var modelData
                    text: modelData.text
                    kind: "tonal"
                    onClicked: NotificationService.invoke(card.n, modelData)
                }
            }
        }

        // Inline reply (e.g. chat apps)
        Rectangle {
            visible: card.n.hasInlineReply
            Layout.fillWidth: true
            Layout.topMargin: 4
            implicitHeight: 44
            radius: 22
            color: card.popup ? Theme.m3surfaceContainerHighest : Theme.m3surfaceContainerHigh
            border.width: reply.activeFocus ? 2 : 0
            border.color: Theme.m3primary

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 4
                spacing: 4

                TextInput {
                    id: reply
                    Layout.fillWidth: true
                    color: Theme.m3onSurface
                    font.family: Theme.font
                    font.pixelSize: Theme.bodyMedium
                    clip: true
                    onAccepted: send()
                    function send() {
                        if (text === "")
                            return;
                        card.n.sendInlineReply(text);
                        text = "";
                        NotificationService.hidePopup(card.n);
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: reply.text === ""
                        text: card.n.inlineReplyPlaceholder || "Reply"
                        color: Theme.m3onSurfaceVariant
                        font: reply.font
                    }
                }
                IconButton {
                    implicitWidth: 36
                    implicitHeight: 36
                    icon: "send"
                    iconColor: Theme.m3primary
                    onClicked: reply.send()
                }
            }
        }
    }
}
