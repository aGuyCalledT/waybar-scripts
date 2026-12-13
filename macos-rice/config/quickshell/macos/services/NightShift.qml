pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Night Shift via hyprsunset (warm colour temperature).
Singleton {
    id: root

    readonly property bool enabled: Config.nightShift
    property int temperature: 4300

    function set(on) {
        Config.nightShift = on;
    }
    function toggle() {
        set(!root.enabled);
    }

    onEnabledChanged: apply()
    Component.onCompleted: apply()

    function apply() {
        if (root.enabled)
            Quickshell.execDetached(["sh", "-c", `pkill -x hyprsunset; sleep 0.2; exec hyprsunset -t ${root.temperature}`]);
        else
            Quickshell.execDetached(["pkill", "-x", "hyprsunset"]);
    }
}
