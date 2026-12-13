pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Persistent user preferences (~/.config/macos-rice/shell.json).
// Edit the file by hand or through the shell; both stay in sync.
Singleton {
    id: root

    property alias dock: adapter.dock
    property alias menuBar: adapter.menuBar
    property alias general: adapter.general

    property alias pinned: adapter.pinned
    property alias doNotDisturb: adapter.doNotDisturb
    property alias nightShift: adapter.nightShift

    function save() {
        file.writeAdapter();
    }

    function isPinned(id) {
        return root.pinned.indexOf(id) >= 0;
    }
    function togglePin(id) {
        const list = root.pinned.slice();
        const i = list.indexOf(id);
        if (i >= 0)
            list.splice(i, 1);
        else
            list.push(id);
        root.pinned = list;
        save();
    }
    function movePin(id, toIndex) {
        const list = root.pinned.slice();
        const from = list.indexOf(id);
        if (from < 0)
            return;
        list.splice(from, 1);
        list.splice(Math.max(0, Math.min(toIndex, list.length)), 0, id);
        root.pinned = list;
        save();
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/macos-rice/shell.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            // Apps kept in the Dock, by desktop entry id (file name without .desktop)
            property list<string> pinned: ["org.gnome.Nautilus", "firefox", "kitty", "org.gnome.Calendar", "obsidian", "code", "spotify", "steam", "org.gnome.Settings"]

            property bool doNotDisturb: false
            property bool nightShift: false

            property JsonObject dock: JsonObject {
                property int iconSize: 54
                property bool magnification: true
                property int magnifiedSize: 86
                property bool autohide: false
                property bool showRecents: true
                property bool minimizeIntoApp: false
            }

            property JsonObject menuBar: JsonObject {
                // macOS 26 shows the menu bar without a background; set true
                // for the classic translucent strip.
                property bool showBackground: false
                property bool use24Hour: true
                property bool showSeconds: false
                property bool showDate: true
                property bool showBatteryPercentage: true
                property bool showInputSource: true
                property bool showNowPlaying: true
            }

            property JsonObject general: JsonObject {
                property bool hotCorners: true
                property string weatherLocation: ""      // empty = by IP
                property string terminal: "kitty"
                property string fileManager: "nautilus"
                // Sinks the output picker hides (from sound-toggle.sh)
                property list<string> hiddenSinks: []
                // ProtonVPN systemd unit used by the VPN tile (vpn-network.sh)
                property string vpnService: "protonvpn.service"
                // Secondary display toggled by the Display tile (secondary-screen-toggle.sh)
                property string secondaryMonitor: "DP-2"
                property string secondaryMonitorMode: "2560x1440@170,0x0,1.0"
            }
        }
    }
}
