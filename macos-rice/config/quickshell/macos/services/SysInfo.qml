pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// "About This PC" facts and live load (the numbers overview.sh printed).
Singleton {
    id: root

    property string hostname: ""
    property string user: Quickshell.env("USER") ?? ""
    property string realName: ""
    property string os: "CachyOS"
    property string kernel: ""
    property string cpu: ""
    property string gpu: ""
    property string memory: ""
    property string disk: ""
    property string uptime: ""
    property string resolution: ""
    property string hyprland: ""
    property string serial: ""

    property real cpuUsage: 0
    property real memUsage: 0
    property real temperature: 0
    property real diskUsage: 0

    property bool watching: false
    property var _prevCpu: null

    function refresh() {
        facts.running = true;
    }

    Process {
        id: facts
        running: true
        command: ["sh", "-c", [
            "echo \"host=$(cat /etc/hostname 2>/dev/null || uname -n)\"",
            "echo \"name=$(getent passwd $USER | cut -d: -f5 | cut -d, -f1)\"",
            "echo \"os=$(. /etc/os-release; echo ${PRETTY_NAME:-$NAME})\"",
            "echo \"kernel=$(uname -r)\"",
            "echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//;s/(R)//g;s/(TM)//g;s/ CPU//;s/ @.*//;s/ [0-9]*-Core Processor//')\"",
            "echo \"cores=$(nproc)\"",
            "echo \"gpu=$(lspci 2>/dev/null | grep -Ei 'vga|3d|display' | head -n1 | sed 's/.*: //;s/Corporation //;s/ (rev.*//' )\"",
            "echo \"mem=$(awk '/MemTotal/ {printf \"%.0f GB\", $2/1048576}' /proc/meminfo)\"",
            "echo \"disk=$(df -h --output=size,avail / | tail -n1 | awk '{print $2\" available of \"$1}')\"",
            "echo \"hypr=$(hyprctl version -j 2>/dev/null | grep -m1 '\"version\"' | sed 's/.*: \"//;s/\".*//')\"",
            "echo \"serial=$(cat /etc/machine-id 2>/dev/null | cut -c1-12 | tr a-z A-Z)\""
        ].join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0)
                        kv[line.slice(0, i)] = line.slice(i + 1).trim();
                }
                root.hostname = kv.host ?? "";
                root.realName = kv.name || root.user;
                root.os = kv.os || "CachyOS";
                root.kernel = kv.kernel ?? "";
                root.cpu = (kv.cpu ?? "") + (kv.cores ? ` (${kv.cores} threads)` : "");
                root.gpu = kv.gpu ?? "";
                root.memory = kv.mem ?? "";
                root.disk = kv.disk ?? "";
                root.hyprland = kv.hypr ?? "";
                root.serial = kv.serial ?? "";
            }
        }
    }

    // Live load, only while someone is looking (About This PC / Spotlight)
    Timer {
        interval: 2000
        repeat: true
        running: root.watching
        triggeredOnStart: true
        onTriggered: load.running = true
    }

    Process {
        id: load
        // one "key value" line each, so a missing sensor can't shift the rest
        command: ["sh", "-c", "echo cpu $(head -n1 /proc/stat | cut -d' ' -f2-); echo mem $(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print t, a}' /proc/meminfo); echo temp $(cat /sys/class/thermal/thermal_zone*/temp /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null | head -n1); echo disk $(df --output=pcent / | tail -n1 | tr -dc 0-9); echo up $(cut -d' ' -f1 /proc/uptime)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const line of text.trim().split("\n")) {
                    const parts = line.trim().split(/\s+/);
                    kv[parts[0]] = parts.slice(1).map(Number);
                }
                const c = kv.cpu ?? [];
                if (c.length >= 5) {
                    const idle = c[3] + c[4];
                    const total = c.reduce((a, b) => a + b, 0);
                    if (root._prevCpu)
                        root.cpuUsage = 1 - (idle - root._prevCpu.idle) / Math.max(1, total - root._prevCpu.total);
                    root._prevCpu = { idle, total };
                }
                if ((kv.mem ?? []).length === 2)
                    root.memUsage = 1 - kv.mem[1] / Math.max(1, kv.mem[0]);
                root.temperature = ((kv.temp ?? [])[0] || 0) / 1000;
                root.diskUsage = ((kv.disk ?? [])[0] || 0) / 100;
                const up = (kv.up ?? [])[0] || 0;
                const d = Math.floor(up / 86400), h = Math.floor(up % 86400 / 3600), m = Math.floor(up % 3600 / 60);
                root.uptime = (d > 0 ? d + "d " : "") + h + "h " + m + "m";
            }
        }
    }
}
