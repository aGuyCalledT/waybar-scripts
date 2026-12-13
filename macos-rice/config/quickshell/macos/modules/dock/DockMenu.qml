pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

// Right-click menu of a Dock item.
Item {
    id: root
    required property var dock
    required property var entry
    signal closed

    width: 230
    height: menuList.implicitHeight + 10

    readonly property string appId: entry?.appId ?? ""
    readonly property var windows: entry?.kind === "app" ? Hypr.windowsOf(appId) : []

    readonly property var items: {
        const k = entry?.kind;
        if (k === "trash")
            return [
                { text: "Open", action: () => Quickshell.execDetached(["sh", "-c", Config.general.fileManager + " trash:///"]) },
                { separator: true },
                { text: "Empty Trash", action: () => Quickshell.execDetached(["gio", "trash", "--empty"]) }
            ];
        if (k === "launchpad")
            return [
                { text: "Open Apps", action: () => { ShellState.spotlightMode = "apps"; ShellState.spotlight = true; } },
                { separator: true },
                { text: Config.dock.autohide ? "Turn Hiding Off" : "Turn Hiding On", action: () => { Config.dock.autohide = !Config.dock.autohide; Config.save(); } },
                { text: Config.dock.magnification ? "Turn Magnification Off" : "Turn Magnification On", action: () => { Config.dock.magnification = !Config.dock.magnification; Config.save(); } }
            ];
        if (k === "window")
            return [
                { text: "Restore", action: () => Hypr.restore(entry.toplevel) },
                { text: "Close", action: () => Hypr.closeWindow(entry.toplevel) }
            ];
        const out = [];
        if (windows.length > 0) {
            out.push({ header: true, text: "Windows" });
            for (const w of windows)
                out.push({ text: Hypr.titleOf(w) || Apps.nameFor(appId), checked: w === Hypr.active, action: () => Hypr.focusWindow(w) });
            out.push({ separator: true });
        }
        out.push({ text: "New Window", action: () => Apps.launchId(Apps.entryFor(appId)?.id ?? appId) });
        out.push({ separator: true });
        const pinId = Apps.entryFor(appId)?.id ?? appId;
        out.push({ text: "Keep in Dock", checked: Config.isPinned(pinId) || Config.isPinned(appId), action: () => Config.togglePin(Config.isPinned(appId) ? appId : pinId) });
        if (windows.length > 0) {
            out.push({ separator: true });
            out.push({ text: "Show All Windows", action: () => ShellState.missionControl = true });
            out.push({ text: "Hide", action: () => Hypr.hideApp(appId) });
            out.push({ text: "Quit", action: () => Hypr.quitApp(appId) });
        }
        return out;
    }

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radiusMenu
        color: Theme.glassThick
        shadowBlur: 24
        shadowOffset: 8
    }
    MenuList {
        id: menuList
        x: 5
        y: 5
        width: parent.width - 10
        items: root.items
        onTriggered: root.closed()
    }
    focus: true
    Keys.onEscapePressed: root.closed()
}
