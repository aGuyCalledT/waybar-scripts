pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Desktop entries: lookup by window class, icons, fuzzy search and
// launching (with a small usage history so Spotlight ranks like macOS).
Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    property var usage: ({})

    // Explicit window-class → desktop-id mappings for apps whose classes
    // don't match their .desktop file.
    readonly property var aliases: ({
        "code-oss": "code-oss",
        "code-url-handler": "code",
        "Code": "code",
        "jetbrains-idea": "jetbrains-idea",
        "org.wezfurlong.wezterm": "org.wezfurlong.wezterm",
        "steam": "steam",
        "Spotify": "spotify",
        "obsidian": "obsidian",
        "discord": "discord",
        "vesktop": "vesktop",
        "kitty": "kitty",
        "firefox": "firefox",
        "zen": "zen",
        "brave-browser": "brave-browser",
        "google-chrome": "google-chrome",
        "thunar": "thunar",
        "org.kde.dolphin": "org.kde.dolphin",
        "nautilus": "org.gnome.Nautilus"
    })

    function entryFor(appId) {
        if (!appId)
            return null;
        const id = root.aliases[appId] ?? appId;
        return DesktopEntries.byId(id) ?? DesktopEntries.byId(id.toLowerCase()) ?? DesktopEntries.heuristicLookup(appId);
    }

    function nameFor(appId) {
        const e = entryFor(appId);
        if (e?.name)
            return e.name;
        if (!appId)
            return "Desktop";
        // org.gnome.TextEditor → Text Editor
        const last = appId.split(".").pop();
        return last.charAt(0).toUpperCase() + last.slice(1).replace(/([a-z])([A-Z])/g, "$1 $2");
    }

    function iconFor(appId) {
        const e = entryFor(appId);
        return root.icon(e?.icon || appId);
    }

    function icon(name) {
        if (!name)
            return Quickshell.iconPath("application-x-executable", true);
        if (name.startsWith("/") || name.startsWith("file:"))
            return name.startsWith("/") ? "file://" + name : name;
        // Never show the "missing" checkerboard: try the name, a lowercase
        // variant, then the generic executable icon.
        return Quickshell.iconPath(name, true) || Quickshell.iconPath(name.toLowerCase(), true)
            || Quickshell.iconPath("application-x-executable", true) || Quickshell.iconPath("application-default-icon", true);
    }

    function launch(entry) {
        if (!entry)
            return;
        bump(entry.id);
        if (entry.runInTerminal) {
            Quickshell.execDetached([Config.general.terminal, "-e", ...entry.command]);
            return;
        }
        entry.execute();
    }

    function launchId(id) {
        const e = DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
        if (e)
            launch(e);
        else
            Quickshell.execDetached(["sh", "-c", id]);
    }

    function bump(id) {
        const u = Object.assign({}, root.usage);
        u[id] = (u[id] ?? 0) + 1;
        root.usage = u;
        usageFile.setText(JSON.stringify(u));
    }

    // ── Search ────────────────────────────────────────────────────────────
    // Prefix > word-start > subsequence, weighted by how often you launch it.
    function score(entry, q) {
        const name = entry.name.toLowerCase();
        const generic = (entry.genericName ?? "").toLowerCase();
        const kw = (entry.keywords ?? []).join(" ").toLowerCase();
        let s = 0;
        if (name === q)
            s = 1000;
        else if (name.startsWith(q))
            s = 800 - name.length;
        else if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
            s = 600 - name.length;
        else if (name.includes(q))
            s = 450 - name.indexOf(q);
        else if (generic.includes(q) || kw.includes(q) || entry.id.toLowerCase().includes(q))
            s = 300;
        else {
            // subsequence ("vsc" → Visual Studio Code)
            let i = 0;
            for (const ch of name)
                if (ch === q[i])
                    i++;
            if (i === q.length)
                s = 150 - name.length;
        }
        if (s > 0)
            s += Math.min(200, (root.usage[entry.id] ?? 0) * 12);
        return s;
    }

    function search(query, limit) {
        const q = query.trim().toLowerCase();
        if (q.length === 0)
            return [];
        return root.all
            .map(e => ({ entry: e, score: root.score(e, q) }))
            .filter(r => r.score > 0)
            .sort((a, b) => b.score - a.score)
            .slice(0, limit ?? 8)
            .map(r => r.entry);
    }

    function frequent(limit) {
        return root.all
            .filter(e => (root.usage[e.id] ?? 0) > 0)
            .sort((a, b) => (root.usage[b.id] ?? 0) - (root.usage[a.id] ?? 0))
            .slice(0, limit ?? 8);
    }

    FileView {
        id: usageFile
        path: Theme.stateDir + "/app-usage.json"
        printErrors: false
        onLoaded: {
            try {
                root.usage = JSON.parse(text());
            } catch (e) {
                root.usage = {};
            }
        }
    }
}
