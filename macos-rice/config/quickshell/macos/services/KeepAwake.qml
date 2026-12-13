pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// "Keep Awake" (like Amphetamine/caffeinate): a systemd idle inhibitor
// that hypridle respects.
Singleton {
    id: root
    property alias enabled: inhibit.running

    function toggle() {
        inhibit.running = !inhibit.running;
    }

    Process {
        id: inhibit
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=macos-rice", "--why=Keep Awake", "--mode=block", "sleep", "infinity"]
    }
}
