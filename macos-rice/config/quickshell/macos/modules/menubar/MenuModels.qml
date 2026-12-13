pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.services

// The contents of the menu bar menus. Wayland apps don't export their menus,
// so these are the standard macOS menus wired to real actions: Edit/View/File
// items send the matching shortcut to the frontmost window, Window items are
// Hyprland window management.
Singleton {
    id: root

    readonly property var win: Hypr.active
    readonly property string appId: Hypr.appIdOf(win)
    readonly property bool hasApp: appId !== ""
    readonly property string appName: hasApp ? Apps.nameFor(appId) : "Finder"

    function send(mods, key) {
        if (!root.win)
            return;
        Hypr.dispatch(`hl.dsp.send_shortcut({ mods = "${mods}", key = "${key}", window = "${Hypr.sel(root.win)}" })`);
    }

    function openFolder(path) {
        Quickshell.execDetached(["xdg-open", path.replace("~", Theme.home)]);
    }

    function fileManager() {
        Quickshell.execDetached(["sh", "-c", Config.general.fileManager]);
    }

    function powerMenu(kind) {
        ShellState.powerDialog = kind;
    }

    readonly property var logo: [
        { text: "About This PC", action: () => ShellState.aboutThisPc = true },
        { separator: true },
        { text: "System Settings…", action: () => Hypr.exec("command -v systemsettings >/dev/null && exec systemsettings; command -v gnome-control-center >/dev/null && exec gnome-control-center; exec nwg-look") },
        { text: "App Store…", action: () => Hypr.exec("command -v octopi >/dev/null && exec octopi; command -v pamac-manager >/dev/null && exec pamac-manager; command -v bauh >/dev/null && exec bauh; exec " + Config.general.terminal + " -e paru") },
        { text: "Welcome to CachyOS", action: () => Hypr.exec("cachyos-hello") },
        { separator: true },
        { text: "Force Quit…", shortcut: "⌥⌘⎋", action: () => ShellState.forceQuit = true },
        { separator: true },
        { text: "Sleep", action: () => Hypr.exec("systemctl suspend") },
        { text: "Restart…", action: () => root.powerMenu("restart") },
        { text: "Shut Down…", action: () => root.powerMenu("shutdown") },
        { separator: true },
        { text: "Lock Screen", shortcut: "⌃⌘Q", action: () => Hypr.exec("loginctl lock-session") },
        { text: "Log Out " + (SysInfo.realName || SysInfo.user) + "…", action: () => root.powerMenu("logout") }
    ]

    readonly property var app: hasApp ? [
        { text: "About " + appName, action: () => Hypr.exec(`notify-send -a "${appName}" -i "${Apps.entryFor(appId)?.icon ?? appId}" "${appName}" "${(Apps.entryFor(appId)?.comment ?? appId).replace(/"/g, "'")}"`) },
        { separator: true },
        { text: Config.isPinned(Apps.entryFor(appId)?.id ?? appId) ? "Remove from Dock" : "Keep in Dock", action: () => Config.togglePin(Apps.entryFor(appId)?.id ?? appId) },
        { separator: true },
        { text: "Hide " + appName, shortcut: "⌘H", action: () => Hypr.hideApp(appId) },
        { text: "Hide Others", shortcut: "⌥⌘H", action: () => Hypr.hideOthers(appId) },
        { text: "Show All", action: () => Hypr.showAll() },
        { separator: true },
        { text: "Quit " + appName, shortcut: "⌘Q", action: () => Hypr.quitApp(appId) }
    ] : [
        { text: "About Finder", action: () => ShellState.aboutThisPc = true },
        { separator: true },
        { text: "Empty Trash…", action: () => Hypr.exec("gio trash --empty && notify-send -a Finder -i user-trash 'Trash' 'The Trash has been emptied.'") },
        { separator: true },
        { text: "Show All", action: () => Hypr.showAll() }
    ]

    readonly property var file: hasApp ? [
        { text: "New Window", shortcut: "⌘N", action: () => root.send("CTRL", "N") },
        { text: "New Tab", shortcut: "⌘T", action: () => root.send("CTRL", "T") },
        { text: "Open…", shortcut: "⌘O", action: () => root.send("CTRL", "O") },
        { separator: true },
        { text: "Close Window", shortcut: "⌘W", action: () => Hypr.closeWindow(root.win) },
        { text: "Save", shortcut: "⌘S", action: () => root.send("CTRL", "S") },
        { text: "Save As…", shortcut: "⇧⌘S", action: () => root.send("CTRL SHIFT", "S") },
        { separator: true },
        { text: "Print…", shortcut: "⌘P", action: () => root.send("CTRL", "P") }
    ] : [
        { text: "New Finder Window", shortcut: "⌘E", action: () => root.fileManager() },
        { text: "New Terminal", shortcut: "⌘↩", action: () => Quickshell.execDetached(["sh", "-c", Config.general.terminal]) },
        { separator: true },
        { text: "Find…", shortcut: "⌘Space", action: () => ShellState.spotlight = true }
    ]

    readonly property var edit: [
        { text: "Undo", shortcut: "⌘Z", enabled: hasApp, action: () => root.send("CTRL", "Z") },
        { text: "Redo", shortcut: "⇧⌘Z", enabled: hasApp, action: () => root.send("CTRL SHIFT", "Z") },
        { separator: true },
        { text: "Cut", shortcut: "⌘X", enabled: hasApp, action: () => root.send("CTRL", "X") },
        { text: "Copy", shortcut: "⌘C", enabled: hasApp, action: () => root.send("CTRL", "C") },
        { text: "Paste", shortcut: "⌘V", enabled: hasApp, action: () => root.send("CTRL", "V") },
        { text: "Select All", shortcut: "⌘A", enabled: hasApp, action: () => root.send("CTRL", "A") },
        { separator: true },
        { text: "Find", shortcut: "⌘F", enabled: hasApp, action: () => root.send("CTRL", "F") },
        { text: "Clipboard History…", action: () => { ShellState.spotlightMode = "clipboard"; ShellState.spotlight = true; } },
        { text: "Emoji & Symbols", shortcut: "⌃⌘Space", action: () => Hypr.exec("command -v smile >/dev/null && exec smile; command -v gnome-characters >/dev/null && exec gnome-characters") }
    ]

    readonly property var view: [
        { text: "Enter Full Screen", shortcut: "⌃⌘F", enabled: hasApp, action: () => Hypr.fullscreen(root.win, "fullscreen") },
        { separator: true },
        { text: "Zoom In", shortcut: "⌘+", enabled: hasApp, action: () => root.send("CTRL", "plus") },
        { text: "Zoom Out", shortcut: "⌘−", enabled: hasApp, action: () => root.send("CTRL", "minus") },
        { text: "Actual Size", shortcut: "⌘0", enabled: hasApp, action: () => root.send("CTRL", "0") },
        { separator: true },
        { text: "Reload", shortcut: "⌘R", enabled: hasApp, action: () => root.send("CTRL", "R") },
        { separator: true },
        { text: Config.dock.autohide ? "Show Dock" : "Hide Dock", shortcut: "⌥⌘D", action: () => Config.dock.autohide = !Config.dock.autohide },
        { text: "Mission Control", shortcut: "⌃⌘↑", action: () => ShellState.missionControl = true }
    ]

    readonly property var go: [
        { text: "Back", shortcut: "⌘[", enabled: hasApp, action: () => root.send("ALT", "Left") },
        { text: "Forward", shortcut: "⌘]", enabled: hasApp, action: () => root.send("ALT", "Right") },
        { separator: true },
        { text: "Home", icon: "home", action: () => root.openFolder("~") },
        { text: "Desktop", icon: "desktop_windows", action: () => root.openFolder("~/Desktop") },
        { text: "Documents", icon: "description", action: () => root.openFolder("~/Documents") },
        { text: "Downloads", icon: "download", action: () => root.openFolder("~/Downloads") },
        { text: "Pictures", icon: "image", action: () => root.openFolder("~/Pictures") },
        { text: "Music", icon: "music_note", action: () => root.openFolder("~/Music") },
        { separator: true },
        { text: "Computer", icon: "computer", action: () => root.openFolder("/") },
        { text: "Network", icon: "lan", action: () => root.openFolder("network:///") },
        { text: "Trash", icon: "delete", action: () => root.openFolder("trash:///") },
        { separator: true },
        { text: "Connect to Server…", shortcut: "⌘K", action: () => root.openFolder("~") }
    ]

    readonly property var window: {
        const items = [
            { text: "Minimize", shortcut: "⌘M", enabled: hasApp, action: () => Hypr.minimize(root.win) },
            { text: "Zoom", shortcut: "⌘F", enabled: hasApp, action: () => Hypr.fullscreen(root.win, "maximized") },
            { text: (win?.lastIpcObject?.floating ?? false) ? "Tile Window" : "Float Window", shortcut: "⌘T", enabled: hasApp, action: () => Hypr.toggleFloating(root.win) },
            { text: "Center", shortcut: "⌃⌘C", enabled: hasApp, action: () => Hypr.center(root.win) },
            { text: "Keep on All Desktops", shortcut: "⌘P", enabled: hasApp, checked: win?.lastIpcObject?.pinned ?? false, action: () => Hypr.pin(root.win) },
            { separator: true },
            { header: true, text: "Move to" }
        ];
        const cur = win?.workspace?.id ?? -1;
        const count = Math.max(4, ...Hypr.workspaces.map(w => w.id));
        for (let i = 1; i <= Math.min(count + 1, 10); i++) {
            const id = i;
            items.push({ text: "Desktop " + id, enabled: hasApp && id !== cur, action: () => Hypr.moveToWorkspace(root.win, id) });
        }
        items.push({ separator: true });
        items.push({ text: "Bring All to Front", action: () => Hypr.showAll() });
        if (hasApp) {
            const wins = Hypr.windowsOf(appId);
            if (wins.length > 0)
                items.push({ separator: true });
            for (const w of wins) {
                const t = w;
                items.push({ text: Hypr.titleOf(t) || appName, checked: t === root.win, action: () => Hypr.focusWindow(t) });
            }
        }
        return items;
    }

    readonly property var help: [
        { text: "Keyboard Shortcuts", shortcut: "⌘/", action: () => ShellState.shortcuts = true },
        { separator: true },
        { text: "Hyprland Wiki", action: () => Quickshell.execDetached(["xdg-open", "https://wiki.hypr.land"]) },
        { text: "Quickshell Docs", action: () => Quickshell.execDetached(["xdg-open", "https://quickshell.org/docs"]) },
        { text: "CachyOS Wiki", action: () => Quickshell.execDetached(["xdg-open", "https://wiki.cachyos.org"]) }
    ]

    readonly property var titles: hasApp ? ["File", "Edit", "View", "Window", "Help"] : ["File", "Edit", "View", "Go", "Window", "Help"]

    function itemsFor(title) {
        switch (title) {
        case "File": return root.file;
        case "Edit": return root.edit;
        case "View": return root.view;
        case "Go": return root.go;
        case "Window": return root.window;
        case "Help": return root.help;
        }
        return [];
    }
}
