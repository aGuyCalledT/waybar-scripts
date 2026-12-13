pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.common

// The secondary display switch from secondary-screen-toggle.sh, done the
// Hyprland 0.55+ way (Lua eval instead of `hyprctl keyword`).
Singleton {
    id: root

    readonly property string name: Config.general.secondaryMonitor
    readonly property bool enabled: Hyprland.monitors.values.some(m => m.name === root.name)
    property bool known: false

    function toggle() {
        if (root.enabled) {
            Quickshell.execDetached(["hyprctl", "eval", `hl.monitor({ output = "${root.name}", disabled = true })`]);
        } else {
            const parts = Config.general.secondaryMonitorMode.split(",");
            const mode = parts[0] ?? "preferred";
            const pos = parts[1] ?? "auto";
            const scale = parts[2] ?? "1";
            Quickshell.execDetached(["hyprctl", "eval", `hl.monitor({ output = "${root.name}", mode = "${mode}", position = "${pos}", scale = ${scale} })`]);
        }
        Qt.callLater(Hyprland.refreshMonitors);
    }
}
