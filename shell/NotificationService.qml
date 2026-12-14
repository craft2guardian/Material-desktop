pragma Singleton

// Notification server: receives app notifications, keeps the history,
// decides which ones pop up, and handles Do not disturb.
//
// IPC:  qs -c material-desktop ipc call notifications toggleDnd
//       qs -c material-desktop ipc call notifications clearAll
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    // --- State ----------------------------------------------------------

    property bool dnd: false
    property var popups: []          // notifications showing as pop-ups
    property int unread: 0           // arrived since the centre was last opened
    property var times: ({})         // id -> time received (ms)
    property real now: Date.now()    // ticks so "5 min ago" stays current

    readonly property var all: server.trackedNotifications.values
    readonly property int count: all.length

    // History for the centre: grouped by app, newest group first, newest
    // first inside each group.
    readonly property var history: {
        const order = [];
        const groups = {};
        const t = times;
        const sorted = all.slice().sort((a, b) => (t[b.id] ?? 0) - (t[a.id] ?? 0));
        for (const n of sorted) {
            const app = appName(n);
            if (!groups[app]) {
                groups[app] = [];
                order.push(app);
            }
            groups[app].push(n);
        }
        // (QML's JavaScript has no Array.flatMap(), so concat the groups.)
        return order.reduce((list, app) => list.concat(groups[app]), []);
    }

    readonly property string icon: dnd ? "notifications_off"
        : unread > 0 ? "notifications_unread"
        : "notifications"

    // --- Actions --------------------------------------------------------

    function setDnd(on) {
        dnd = on;
        dndFile.setText(on ? "on\n" : "off\n");
        if (on)
            popups = popups.filter(n => n.urgency === NotificationUrgency.Critical);
    }

    // Hide a pop-up but keep the notification in the centre.
    function hidePopup(n) {
        popups = popups.filter(p => p !== n);
        if (n.transient)
            n.expire();
    }

    // Remove a notification completely.
    function dismiss(n) {
        popups = popups.filter(p => p !== n);
        n.dismiss();
    }

    function clearApp(app) {
        for (const n of all.slice())
            if (appName(n) === app)
                dismiss(n);
    }

    function clearAll() {
        popups = [];
        for (const n of all.slice())
            n.dismiss();
    }

    function markRead() {
        unread = 0;
    }

    function invoke(n, action) {
        action.invoke();
        popups = popups.filter(p => p !== n);
        if (!n.resident)
            n.dismiss();
    }

    // The default action, used when the notification itself is clicked.
    function activate(n) {
        const a = n.actions.find(x => x.identifier === "default");
        if (a)
            invoke(n, a);
        else
            hidePopup(n);
    }

    // --- Helpers ----------------------------------------------------------

    function appName(n) {
        return n?.appName || "Notifications";
    }

    // App icon or image: a theme icon name, a file path, or an image URL.
    function iconSource(name) {
        if (!name)
            return "";
        if (name.startsWith("image:") || name.startsWith("file:") || name.startsWith("qrc:"))
            return name;
        if (name.startsWith("/"))
            return "file://" + name;
        return Quickshell.iconPath(name, true);
    }

    // Body text: basic markup is allowed, but never images (they could
    // load from the network) or scripts.
    function cleanBody(body) {
        return (body ?? "").replace(/<img[^>]*>/gi, "").replace(/<\/?(script|style|iframe)[^>]*>/gi, "");
    }

    // Milliseconds a pop-up stays up.
    function popupTimeout(n) {
        if (n.urgency === NotificationUrgency.Critical)
            return 0; // until dismissed
        // Never shorter than the time chosen in Settings > Accessibility.
        const minimum = Config.notificationSeconds * 1000;
        let t = n.expireTimeout;
        if (!(t > 0))
            return minimum;
        if (t < 100)
            t *= 1000; // seconds -> ms
        return Math.max(minimum, Math.min(Math.max(30000, minimum), t));
    }

    function timeAgo(n) {
        const t = times[n.id];
        if (!t)
            return "";
        const mins = Math.floor((now - t) / 60000);
        if (mins < 1)
            return "now";
        if (mins < 60)
            return `${mins} min`;
        const d = new Date(t);
        if (now - t < 24 * 3600 * 1000)
            return Qt.formatTime(d, "hh:mm");
        return Qt.formatDate(d, "d MMM");
    }

    // --- Server -----------------------------------------------------------

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: false
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true;

            const t = Object.assign({}, root.times);
            t[n.id] = Date.now();
            root.times = t;

            if (!Popouts.notifications)
                root.unread += 1;

            const showPopup = !Popouts.notifications
                && (!root.dnd || n.urgency === NotificationUrgency.Critical);
            if (showPopup)
                root.popups = root.popups.filter(p => p.id !== n.id).concat([n]);

            n.closed.connect(() => {
                root.popups = root.popups.filter(p => p !== n);
            });
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    // Remember Do not disturb between sessions.
    FileView {
        id: dndFile
        path: `${Quickshell.env("HOME")}/.config/material-desktop/dnd`
        blockLoading: true
        printErrors: false
        onLoaded: root.dnd = text().trim() === "on"
    }

    IpcHandler {
        target: "notifications"

        function toggleDnd(): void {
            root.setDnd(!root.dnd);
        }

        function clearAll(): void {
            root.clearAll();
        }
    }
}
