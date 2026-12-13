pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.common

// The notification daemon. Banners slide in at the top right; everything
// stays in Notification Center (grouped by app) until dismissed.
Singleton {
    id: root

    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length
    readonly property bool dnd: Config.doNotDisturb

    // Banners currently on screen (newest first)
    property var popups: []
    // Arrival time per notification id (the protocol has none)
    property var times: ({})

    signal arrived(var n)

    function groups() {
        const map = {};
        const order = [];
        for (const n of root.list) {
            const key = n.appName || "Notifications";
            if (!map[key]) {
                map[key] = [];
                order.push(key);
            }
            map[key].push(n);
        }
        return order.map(k => ({ app: k, items: map[k] }));
    }

    function hidePopup(n) {
        root.popups = root.popups.filter(p => p !== n);
    }

    function dismiss(n) {
        hidePopup(n);
        n.dismiss();
    }

    function clearAll() {
        root.popups = [];
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }

    function clearApp(app) {
        for (const n of root.list.filter(n => (n.appName || "Notifications") === app))
            dismiss(n);
    }

    function setDnd(on) {
        Config.doNotDisturb = on;
    }

    function timeOf(n) {
        return root.times[n.id] ?? new Date();
    }

    function relativeTime(n, now) {
        const d = root.timeOf(n);
        const secs = Math.max(0, (now - d) / 1000);
        if (secs < 60)
            return "now";
        if (secs < 3600)
            return Math.floor(secs / 60) + "m ago";
        if (secs < 86400)
            return Math.floor(secs / 3600) + "h ago";
        return Qt.formatDate(d, "d MMM");
    }

    function iconFor(n) {
        if (n.appIcon)
            return Apps.icon(n.appIcon);
        if (n.desktopEntry)
            return Apps.iconFor(n.desktopEntry);
        return Apps.iconFor(n.appName);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        actionsSupported: true
        actionIconsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.hidePopup(n));
            const t = Object.assign({}, root.times);
            t[n.id] = new Date();
            root.times = t;
            const critical = n.urgency === NotificationUrgency.Critical;
            if (!root.dnd || critical) {
                root.popups = [n, ...root.popups.filter(p => p.id !== n.id)].slice(0, 5);
                root.arrived(n);
            }
        }
    }
}
