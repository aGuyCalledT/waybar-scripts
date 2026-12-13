pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.paired || d.connected)
        .slice().sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    readonly property var connected: devices.filter(d => d.connected)

    function setEnabled(on) {
        if (root.adapter)
            root.adapter.enabled = on;
    }

    function toggleDevice(d) {
        if (d.connected)
            d.disconnect();
        else
            d.connect();
    }

    function iconOf(d) {
        const i = d?.icon ?? "";
        if (i.includes("headset") || i.includes("headphone") || i.includes("audio"))
            return "headphones";
        if (i.includes("keyboard"))
            return "keyboard";
        if (i.includes("mouse"))
            return "mouse";
        if (i.includes("phone"))
            return "smartphone";
        if (i.includes("gaming") || i.includes("joystick"))
            return "sports_esports";
        if (i.includes("computer"))
            return "laptop_mac";
        return "bluetooth";
    }
}
