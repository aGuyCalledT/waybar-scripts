pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common

// System actions offered by Spotlight ("Actions" mode) and the menus.
Singleton {
    id: root

    function sh(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    readonly property var list: [
        { name: "Lock Screen", icon: "lock", keywords: "lock away", run: () => sh("loginctl lock-session") },
        { name: "Sleep", icon: "bedtime", keywords: "suspend sleep", run: () => ShellState.powerDialog = "sleep" },
        { name: "Restart…", icon: "restart_alt", keywords: "reboot restart", run: () => ShellState.powerDialog = "restart" },
        { name: "Shut Down…", icon: "power_settings_new", keywords: "poweroff shutdown halt", run: () => ShellState.powerDialog = "shutdown" },
        { name: "Log Out…", icon: "logout", keywords: "logout exit quit session", run: () => ShellState.powerDialog = "logout" },
        { name: Theme.dark ? "Switch to Light Mode" : "Switch to Dark Mode", icon: "contrast", keywords: "appearance dark light theme mode", run: () => Theme.setDark(!Theme.dark) },
        { name: Net.wifiEnabled ? "Turn Wi-Fi Off" : "Turn Wi-Fi On", icon: "wifi", keywords: "wifi wireless network", run: () => Net.setWifi(!Net.wifiEnabled) },
        { name: Bt.enabled ? "Turn Bluetooth Off" : "Turn Bluetooth On", icon: "bluetooth", keywords: "bluetooth", run: () => Bt.setEnabled(!Bt.enabled) },
        { name: Config.doNotDisturb ? "Turn Do Not Disturb Off" : "Turn Do Not Disturb On", icon: "do_not_disturb_on", keywords: "focus dnd do not disturb notifications", run: () => Notifs.setDnd(!Config.doNotDisturb) },
        { name: NightShift.enabled ? "Turn Night Shift Off" : "Turn Night Shift On", icon: "nightlight", keywords: "night shift warm blue light", run: () => NightShift.toggle() },
        { name: KeepAwake.enabled ? "Allow Sleep" : "Keep Awake", icon: "coffee", keywords: "caffeine awake inhibit", run: () => KeepAwake.toggle() },
        { name: "Take Screenshot", icon: "screenshot_monitor", keywords: "screenshot capture screen", run: () => sh(Theme.scripts + "/macos/screenshot.sh screen") },
        { name: "Screenshot Selection", icon: "screenshot_region", keywords: "screenshot capture area region", run: () => sh(Theme.scripts + "/macos/screenshot.sh area") },
        { name: "Mission Control", icon: "view_quilt", keywords: "mission control expose overview windows", run: () => ShellState.missionControl = true },
        { name: "Show Desktop", icon: "desktop_windows", keywords: "desktop hide windows", run: () => Hypr.showDesktop() },
        { name: "Empty Trash", icon: "delete", keywords: "trash bin empty", run: () => sh("gio trash --empty") },
        { name: "Force Quit Applications…", icon: "cancel", keywords: "kill force quit", run: () => ShellState.forceQuit = true },
        { name: "About This Computer", icon: "info", keywords: "about system info", run: () => ShellState.aboutThisPc = true },
        { name: "Keyboard Shortcuts", icon: "keyboard", keywords: "help shortcuts keys", run: () => ShellState.shortcuts = true },
        { name: "Change Wallpaper…", icon: "wallpaper", keywords: "wallpaper background desktop picture", run: () => sh("f=$(zenity --file-selection --file-filter='Images | *.png *.jpg *.jpeg *.webp' 2>/dev/null) && " + Theme.scripts + "/macos/appearance.sh wallpaper \"$f\"") },
        { name: "Reload Hyprland", icon: "refresh", keywords: "reload hyprland config", run: () => sh("hyprctl reload") },
        { name: "Clipboard History", icon: "content_paste", keywords: "clipboard paste history", run: () => { ShellState.spotlightMode = "clipboard"; ShellState.spotlight = true; } }
    ]

    function search(q, limit) {
        q = q.trim().toLowerCase();
        if (!q)
            return [];
        return root.list
            .map(a => {
                const n = a.name.toLowerCase();
                const s = n.startsWith(q) ? 3 : n.split(/\s+/).some(w => w.startsWith(q)) ? 2 : (n.includes(q) || a.keywords.includes(q)) ? 1 : 0;
                return { a, s };
            })
            .filter(r => r.s > 0)
            .sort((x, y) => y.s - x.s)
            .slice(0, limit ?? 5)
            .map(r => r.a);
    }
}
