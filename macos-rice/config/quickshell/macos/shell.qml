//@ pragma UseQApplication
//@ pragma IconTheme WhiteSur-dark
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QSG_RENDER_LOOP=threaded

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.modules.menubar
import qs.modules.dock
import qs.modules.spotlight
import qs.modules.notifications
import qs.modules.osd
import qs.modules.missioncontrol
import qs.modules.switcher
import qs.modules.dialogs
import qs.modules.desktop

// macos-rice: a macOS-style desktop shell for Hyprland.
// Run with `qs -c macos`. Everything is driven by ShellState; Hyprland
// binds reach it through global shortcuts (appid "macos") and `qs ipc`.
ShellRoot {
    id: shell

    Wallpaper {}
    MenuBar {}
    Dock {}
    HotCorners {}
    NotificationPopups {}
    Osd {}
    Spotlight {}
    MissionControl {}
    AppSwitcher { id: switcher }
    PowerDialog {}
    AboutThisPC {}
    ForceQuit {}
    PolkitDialog {}
    ShortcutsSheet {}

    // ── Hyprland global shortcuts (hl.dsp.global("macos:<name>")) ──────
    function focusedScreen() {
        return Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
    }
    function toggleRight(name) {
        const s = focusedScreen();
        ShellState.toggle(name, s?.name ?? "", (s?.width ?? 1920) - 10);
    }

    GlobalShortcut {
        appid: "macos"
        name: "spotlight"
        description: "Spotlight"
        onPressed: ShellState.spotlight = !ShellState.spotlight
    }
    GlobalShortcut {
        appid: "macos"
        name: "switcherNext"
        description: "App switcher"
        onPressed: switcher.next(1)
    }
    GlobalShortcut {
        appid: "macos"
        name: "switcherPrev"
        description: "App switcher (reverse)"
        onPressed: switcher.next(-1)
    }
    GlobalShortcut {
        appid: "macos"
        name: "missionControl"
        description: "Mission Control"
        onPressed: ShellState.missionControl = !ShellState.missionControl
    }
    GlobalShortcut {
        appid: "macos"
        name: "controlCenter"
        description: "Control Center"
        onPressed: shell.toggleRight("controlcenter")
    }
    GlobalShortcut {
        appid: "macos"
        name: "notificationCenter"
        description: "Notification Center"
        onPressed: shell.toggleRight("notifications")
    }
    GlobalShortcut {
        appid: "macos"
        name: "forceQuit"
        description: "Force Quit Applications"
        onPressed: ShellState.forceQuit = !ShellState.forceQuit
    }
    GlobalShortcut {
        appid: "macos"
        name: "shortcuts"
        description: "Keyboard shortcuts"
        onPressed: ShellState.shortcuts = !ShellState.shortcuts
    }
    GlobalShortcut {
        appid: "macos"
        name: "toggleDock"
        description: "Turn Dock hiding on/off"
        onPressed: {
            Config.dock.autohide = !Config.dock.autohide;
            Config.save();
        }
    }
    GlobalShortcut {
        appid: "macos"
        name: "power"
        description: "Shut Down…"
        onPressed: ShellState.powerDialog = ShellState.powerDialog === "" ? "shutdown" : ""
    }
    GlobalShortcut {
        appid: "macos"
        name: "brightnessUp"
        description: "Brightness up"
        onPressed: Brightness.step(0.0625)
    }
    GlobalShortcut {
        appid: "macos"
        name: "brightnessDown"
        description: "Brightness down"
        onPressed: Brightness.step(-0.0625)
    }

    // ── IPC: `qs -c macos ipc call <target> <function>` ─────────────────
    IpcHandler {
        target: "missionControl"
        function open(): void { ShellState.missionControl = true; }
        function close(): void { ShellState.missionControl = false; }
        function toggle(): void { ShellState.missionControl = !ShellState.missionControl; }
    }
    IpcHandler {
        target: "spotlight"
        function open(): void { ShellState.spotlight = true; }
        function toggle(): void { ShellState.spotlight = !ShellState.spotlight; }
        function apps(): void { ShellState.spotlightMode = "apps"; ShellState.spotlight = true; }
        function clipboard(): void { ShellState.spotlightMode = "clipboard"; ShellState.spotlight = true; }
    }
    IpcHandler {
        target: "desktop"
        function show(): void { Hypr.showDesktop(); }
    }
    IpcHandler {
        target: "controlCenter"
        function toggle(): void { shell.toggleRight("controlcenter"); }
    }
    IpcHandler {
        target: "notifications"
        function toggle(): void { shell.toggleRight("notifications"); }
        function clear(): void { Notifs.clearAll(); }
        function dnd(): void { Notifs.setDnd(!Config.doNotDisturb); }
    }
    // open any menu-bar popover, e.g. `qs -c macos ipc call popup open wifi 1700`
    IpcHandler {
        target: "popup"
        function open(name: string, x: int): void {
            const s = shell.focusedScreen();
            ShellState.toggle(name, s?.name ?? "", x);
        }
        function close(): void { ShellState.close(); }
    }
    IpcHandler {
        target: "brightness"
        function up(): void { Brightness.step(0.0625); }
        function down(): void { Brightness.step(-0.0625); }
    }
    IpcHandler {
        target: "power"
        function shutdown(): void { ShellState.powerDialog = "shutdown"; }
        function restart(): void { ShellState.powerDialog = "restart"; }
        function logout(): void { ShellState.powerDialog = "logout"; }
    }
    IpcHandler {
        target: "appearance"
        function toggle(): void { Theme.setDark(!Theme.dark); }
        function get(): string { return Theme.dark ? "dark" : "light"; }
    }
}
