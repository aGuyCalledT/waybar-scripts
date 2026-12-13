pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Active keyboard layout for the menu bar "input source" item
// (replaces layout-toggle.sh's notification with a live indicator).
Singleton {
    id: root

    property string name: ""
    property var layouts: []
    readonly property string short: {
        const n = root.name.toLowerCase();
        if (n.includes("german")) return "DE";
        if (n.includes("english") && n.includes("uk")) return "GB";
        if (n.includes("english")) return "US";
        if (n.includes("french")) return "FR";
        if (n.includes("spanish")) return "ES";
        if (n.includes("italian")) return "IT";
        if (n.includes("russian")) return "RU";
        if (n.includes("chinese")) return "CN";
        if (n.includes("japanese")) return "JP";
        return root.name.slice(0, 2).toUpperCase();
    }
    readonly property bool multiple: layouts.length > 1

    function next() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
    }
    function select(i) {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(i)]);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const parts = event.data.split(",");
                root.name = parts.slice(1).join(",");
            } else if (event.name === "configreloaded") {
                query.running = true;
            }
        }
    }

    Process {
        id: query
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kb = JSON.parse(text).keyboards;
                    const main = kb.find(k => k.main) ?? kb[0];
                    root.name = main?.active_keymap ?? "";
                    root.layouts = (main?.layout ?? "").split(",").filter(s => s !== "");
                } catch (e) {}
            }
        }
    }
}
