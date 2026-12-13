pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// KDE Connect, presented the way macOS presents iPhone Mirroring /
// Continuity (replaces kde-indicator.sh).
Singleton {
    id: root

    property bool available: false
    property var devices: []          // reachable device names
    readonly property bool connected: devices.length > 0

    function ping() {
        Quickshell.execDetached(["sh", "-c", "kdeconnect-cli -a --id-only | xargs -r -I{} kdeconnect-cli -d {} --ping"]);
    }
    function sendFiles() {
        Quickshell.execDetached(["sh", "-c", "f=$(zenity --file-selection --multiple --separator='\\n' 2>/dev/null) && kdeconnect-cli -a --id-only | head -n1 | xargs -r -I{} sh -c 'echo \"$0\" | while read -r p; do kdeconnect-cli -d {} --share \"$p\"; done' \"$f\""]);
    }
    function openApp() {
        Quickshell.execDetached(["sh", "-c", "kdeconnect-app || kdeconnect-settings"]);
    }

    Process {
        id: poll
        command: ["sh", "-c", "command -v kdeconnect-cli >/dev/null && { echo __ok; kdeconnect-cli -a --name-only 2>/dev/null; }"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l.trim() !== "");
                root.available = lines[0] === "__ok";
                root.devices = lines.slice(1);
            }
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: poll.running = true
    }
}
