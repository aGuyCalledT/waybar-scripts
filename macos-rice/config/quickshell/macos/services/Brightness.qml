pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Display brightness: the laptop backlight through brightnessctl, or an
// external monitor through DDC/CI (ddcutil) when there is no backlight.
Singleton {
    id: root

    property bool available: false
    property string backend: ""      // "backlight" | "ddc"
    property real value: 0.5         // 0…1
    property int _max: 100

    signal changed

    function set(v, showHud) {
        v = Math.max(0.01, Math.min(1, v));
        root.value = v;
        applyTimer.restart();
        if (showHud)
            root.changed();
    }
    function step(delta) {
        set(root.value + delta, true);
    }

    Timer {
        id: applyTimer
        interval: root.backend === "ddc" ? 250 : 16
        onTriggered: {
            const pct = Math.round(root.value * 100);
            if (root.backend === "backlight")
                Quickshell.execDetached(["brightnessctl", "-q", "set", pct + "%"]);
            else if (root.backend === "ddc")
                Quickshell.execDetached(["ddcutil", "--noverify", "--sleep-multiplier", "0.2", "setvcp", "10", String(pct)]);
        }
    }

    Process {
        id: probeBacklight
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight 2>/dev/null | head -n1 | grep -q . && brightnessctl -m -c backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                // name,class,current,percent,max
                const parts = text.trim().split(",");
                if (parts.length >= 5) {
                    root.backend = "backlight";
                    root._max = parseInt(parts[4]);
                    root.value = parseInt(parts[2]) / root._max;
                    root.available = true;
                } else {
                    probeDdc.running = true;
                }
            }
        }
    }

    Process {
        id: probeDdc
        command: ["sh", "-c", "command -v ddcutil >/dev/null && ddcutil --brief getvcp 10 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "VCP 10 C 50 100"
                const m = text.trim().match(/VCP 10 C (\d+) (\d+)/);
                if (m) {
                    root.backend = "ddc";
                    root._max = parseInt(m[2]);
                    root.value = parseInt(m[1]) / root._max;
                    root.available = true;
                }
            }
        }
    }
}
