pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Design tokens: Apple's system colours, materials, type and motion.
// Everything visual in the shell reads from here, so light/dark switches
// the whole desktop at once.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string stateDir: home + "/.config/macos-rice"
    readonly property string scripts: home + "/.config/hypr/scripts"

    // ── Appearance ────────────────────────────────────────────────────────
    // The state file is the single source of truth; the watcher below picks
    // up changes made by the script, the keyboard shortcut or the CLI.
    readonly property bool dark: appearanceFile.text().trim() !== "light"

    function setDark(value) {
        // the script themes GTK/Qt/kitty too; without it at least the shell switches
        Quickshell.execDetached(["sh", "-c", 's="$1/macos/appearance.sh"; if [ -x "$s" ]; then "$s" "$2"; else mkdir -p "$3" && echo "$2" > "$3/appearance"; fi',
            "sh", root.scripts, value ? "dark" : "light", root.stateDir]);
    }

    FileView {
        id: appearanceFile
        path: root.stateDir + "/appearance"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    // ── Type ──────────────────────────────────────────────────────────────
    // SF Pro if you installed it, otherwise Inter (the closest open design).
    readonly property var _families: Qt.fontFamilies()
    function _pick(candidates) {
        for (const f of candidates)
            if (root._families.indexOf(f) >= 0)
                return f;
        return candidates[candidates.length - 1];
    }
    readonly property string font: _pick(["SF Pro Text", "SF Pro", "Inter Variable", "Inter"])
    readonly property string fontDisplay: _pick(["SF Pro Display", "SF Pro", "Inter Display", "Inter Variable", "Inter"])
    readonly property string fontRounded: _pick(["SF Pro Rounded", "Nunito", "Inter Variable", "Inter"])
    readonly property string fontMono: _pick(["SF Mono", "JetBrains Mono", "monospace"])
    readonly property string iconFont: "Material Symbols Rounded"

    readonly property real textXs: 11
    readonly property real textSm: 12
    readonly property real textMd: 13       // macOS body / menu text
    readonly property real textLg: 15
    readonly property real textXl: 20
    readonly property real textHuge: 28

    // ── Apple system colours (light / dark variants) ──────────────────────
    readonly property color blue:   dark ? "#0A84FF" : "#007AFF"
    readonly property color red:    dark ? "#FF453A" : "#FF3B30"
    readonly property color orange: dark ? "#FF9F0A" : "#FF9500"
    readonly property color yellow: dark ? "#FFD60A" : "#FFCC00"
    readonly property color green:  dark ? "#30D158" : "#34C759"
    readonly property color mint:   dark ? "#63E6E2" : "#00C7BE"
    readonly property color teal:   dark ? "#40C8E0" : "#30B0C7"
    readonly property color indigo: dark ? "#5E5CE6" : "#5856D6"
    readonly property color purple: dark ? "#BF5AF2" : "#AF52DE"
    readonly property color pink:   dark ? "#FF375F" : "#FF2D55"
    readonly property color gray:   dark ? "#98989D" : "#8E8E93"
    readonly property color brown:  dark ? "#AC8E68" : "#A2845E"
    readonly property color accent: blue

    // Window controls (traffic lights)
    readonly property color trafficRed:    "#FF5F57"
    readonly property color trafficYellow: "#FEBC2E"
    readonly property color trafficGreen:  "#28C840"

    // ── Labels ────────────────────────────────────────────────────────────
    readonly property color label:          dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.86)
    readonly property color secondaryLabel: dark ? Qt.rgba(235/255, 235/255, 245/255, 0.62) : Qt.rgba(60/255, 60/255, 67/255, 0.66)
    readonly property color tertiaryLabel:  dark ? Qt.rgba(235/255, 235/255, 245/255, 0.32) : Qt.rgba(60/255, 60/255, 67/255, 0.32)
    readonly property color separator:      dark ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(0, 0, 0, 0.10)

    // ── Materials ─────────────────────────────────────────────────────────
    // The compositor blurs what is behind; these tints sit on top of it,
    // the way NSVisualEffectView's materials do.
    readonly property color glass:        dark ? Qt.rgba(28/255, 28/255, 30/255, 0.52) : Qt.rgba(246/255, 246/255, 248/255, 0.58)   // popovers, Control Center
    readonly property color glassThick:   dark ? Qt.rgba(34/255, 34/255, 36/255, 0.74) : Qt.rgba(250/255, 250/255, 252/255, 0.78)   // menus, Spotlight, alerts
    readonly property color glassThin:    dark ? Qt.rgba(40/255, 40/255, 42/255, 0.34) : Qt.rgba(255/255, 255/255, 255/255, 0.34)   // Dock
    readonly property color glassRim:     dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.70)     // inner top highlight
    readonly property color glassOutline: dark ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(0, 0, 0, 0.13)    // hairline outside
    readonly property color tile:         dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.52)     // Control Center modules
    readonly property color tileHover:    dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.75)
    readonly property color fill:         dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08)     // slider tracks, inactive buttons
    readonly property color fillStrong:   dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.14)
    readonly property color hover:        dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color pressed:      dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.11)
    readonly property color shadow:       Qt.rgba(0, 0, 0, dark ? 0.45 : 0.22)
    readonly property color selection:    accent   // menu highlight is the accent colour, like macOS

    // The menu bar sits directly on the wallpaper (macOS 26 removes its
    // background), so like macOS its text follows the brightness of the
    // wallpaper behind it. Wallpaper.qml measures the top strip and sets
    // wallpaperTone (-1 unknown, 0 light, 1 dark).
    property int wallpaperTone: -1
    readonly property bool menuBarDark: wallpaperTone === -1 ? dark : wallpaperTone === 1
    readonly property color menuBarText:  menuBarDark ? "#FFFFFF" : Qt.rgba(0, 0, 0, 0.88)
    readonly property color menuBarPill:  menuBarDark ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(0, 0, 0, 0.10)

    // ── Shape ─────────────────────────────────────────────────────────────
    readonly property int menuBarHeight: 30
    readonly property int radiusSmall: 6
    readonly property int radiusMenu: 12
    readonly property int radiusTile: 18
    readonly property int radiusPanel: 24
    readonly property int radiusNotification: 22
    readonly property int radiusDock: 24
    readonly property int radiusSpotlight: 26
    readonly property int popoverGap: 6        // space between menu bar and a popover

    // ── Motion ────────────────────────────────────────────────────────────
    readonly property int durFast: 140
    readonly property int durMed: 260
    readonly property int durSlow: 420
    // UIKit's default ease-out curve, and a gentle overshoot for "spring" pops
    readonly property list<real> curveStandard: [0.32, 0.72, 0, 1, 1, 1]
    readonly property list<real> curveDecel:    [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property list<real> curveAccel:    [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property list<real> curveSpring:   [0.34, 1.36, 0.64, 1, 1, 1]

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
