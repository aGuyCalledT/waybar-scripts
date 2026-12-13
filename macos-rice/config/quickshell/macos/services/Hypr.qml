pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Thin helpers over Hyprland IPC. Hyprland ≥ 0.55 only takes Lua dispatchers
// over the socket ("dispatch hl.dsp.…"), so everything is phrased that way.
Singleton {
    id: root

    readonly property var toplevels: Hyprland.toplevels.values
    readonly property var workspaces: Hyprland.workspaces.values.filter(w => w.id > 0)
    readonly property HyprlandToplevel active: Hyprland.activeToplevel
    readonly property HyprlandWorkspace focusedWorkspace: Hyprland.focusedWorkspace
    readonly property HyprlandMonitor focusedMonitor: Hyprland.focusedMonitor

    // The frontmost app: macOS keeps showing the last app even when you
    // click the desktop, so remember it.
    property string frontAppId: ""
    readonly property string activeAppId: root.appIdOf(root.active)
    onActiveAppIdChanged: if (activeAppId !== "") frontAppId = activeAppId

    // Most-recently-used order of apps and windows (for ⌘Tab)
    property var appMru: []
    property var windowMru: []
    onActiveChanged: {
        if (!root.active)
            return;
        const id = root.appIdOf(root.active);
        if (id)
            root.appMru = [id, ...root.appMru.filter(a => a !== id)];
        const addr = root.active.address;
        root.windowMru = [addr, ...root.windowMru.filter(a => a !== addr)];
    }
    // apps with at least one window, most recently used first
    readonly property var runningApps: {
        const ids = [];
        for (const t of root.toplevels) {
            const id = root.appIdOf(t);
            if (id && !ids.includes(id))
                ids.push(id);
        }
        return ids.sort((a, b) => {
            const ia = root.appMru.indexOf(a), ib = root.appMru.indexOf(b);
            return (ia < 0 ? 1e6 : ia) - (ib < 0 ? 1e6 : ib);
        });
    }
    // the window of an app that was used last
    function lastWindowOf(appId) {
        const wins = root.windowsOf(appId);
        return wins.sort((a, b) => {
            const ia = root.windowMru.indexOf(a.address), ib = root.windowMru.indexOf(b.address);
            return (ia < 0 ? 1e6 : ia) - (ib < 0 ? 1e6 : ib);
        })[0] ?? null;
    }

    function dispatch(lua) {
        Hyprland.dispatch(lua);
    }

    function exec(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function sel(t) {
        return "address:0x" + (typeof t === "string" ? t : t.address);
    }

    function appIdOf(t) {
        if (!t)
            return "";
        return t.wayland?.appId || t.lastIpcObject?.class || "";
    }

    function titleOf(t) {
        return t?.wayland?.title || t?.title || "";
    }

    function isMinimized(t) {
        return t?.workspace?.name === "special:minimized";
    }

    function windowsOf(appId) {
        return root.toplevels.filter(t => root.appIdOf(t).toLowerCase() === appId.toLowerCase());
    }

    function focusWorkspace(id) {
        dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    function focusWindow(t) {
        if (root.isMinimized(t)) {
            root.restore(t);
            return;
        }
        dispatch(`hl.dsp.focus({ window = "${sel(t)}" })`);
    }

    function closeWindow(t) {
        dispatch(`hl.dsp.window.close({ window = "${sel(t)}" })`);
    }

    function killWindow(t) {
        dispatch(`hl.dsp.window.kill({ window = "${sel(t)}" })`);
    }

    function quitApp(appId) {
        for (const t of root.windowsOf(appId))
            closeWindow(t);
    }

    function minimize(t) {
        dispatch(`hl.dsp.window.move({ window = "${sel(t)}", workspace = "special:minimized", follow = false })`);
    }

    function restore(t) {
        const ws = root.focusedWorkspace?.id ?? 1;
        dispatch(`hl.dsp.window.move({ window = "${sel(t)}", workspace = ${ws}, follow = true })`);
        dispatch(`hl.dsp.focus({ window = "${sel(t)}" })`);
    }

    function hideApp(appId) {
        for (const t of root.windowsOf(appId))
            if (!root.isMinimized(t))
                minimize(t);
    }

    function hideOthers(appId) {
        const ws = root.focusedWorkspace?.id;
        for (const t of root.toplevels)
            if (root.appIdOf(t) !== appId && t.workspace?.id === ws)
                minimize(t);
    }

    function showAll() {
        for (const t of root.toplevels)
            if (root.isMinimized(t))
                restore(t);
    }

    function moveToWorkspace(t, ws) {
        dispatch(`hl.dsp.window.move({ window = "${sel(t)}", workspace = ${ws}, follow = false })`);
    }

    function toggleFloating(t) {
        dispatch(`hl.dsp.window.float({ window = "${sel(t)}", action = "toggle" })`);
    }

    function fullscreen(t, mode) {
        dispatch(`hl.dsp.window.fullscreen({ window = "${sel(t)}", mode = "${mode ?? "fullscreen"}" })`);
    }

    function pin(t) {
        dispatch(`hl.dsp.window.pin({ window = "${sel(t)}" })`);
    }

    function center(t) {
        dispatch(`hl.dsp.window.center({ window = "${sel(t)}" })`);
    }

    function nextWorkspace(delta) {
        dispatch(`hl.dsp.focus({ workspace = "m${delta > 0 ? "+" : "-"}1" })`);
    }

    function newWorkspace() {
        dispatch(`hl.dsp.focus({ workspace = "emptym" })`);
    }

    function switchLayout() {
        exec("hyprctl switchxkblayout all next");
    }

    // Show Desktop: park every window of the current space in a special
    // workspace and bring them back on the next call (like F11 on a Mac).
    property var _parked: []
    function showDesktop() {
        const ws = root.focusedWorkspace?.id ?? 1;
        if (root._parked.length > 0) {
            for (const addr of root._parked)
                dispatch(`hl.dsp.window.move({ window = "address:0x${addr}", workspace = ${ws}, follow = false })`);
            root._parked = [];
            return;
        }
        const wins = root.toplevels.filter(t => t.workspace?.id === ws);
        for (const t of wins)
            dispatch(`hl.dsp.window.move({ window = "${sel(t)}", workspace = "special:desktop", follow = false })`);
        root._parked = wins.map(t => t.address);
    }
}
