pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.widgets

// The Dock: pinned apps, running apps, a separator, minimized windows and
// the Trash. Magnification, running dots, bouncing launches, name tooltips,
// right-click menus and optional auto-hide.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: dock
        required property ShellScreen modelData
        screen: modelData

        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool fullscreenHere: monitor?.activeWorkspace?.hasFullscreen ?? false
        readonly property real base: Config.dock.iconSize
        readonly property real big: Config.dock.magnification ? Math.max(Config.dock.magnifiedSize, base) : base
        readonly property real pad: 5          // inside the glass shelf
        readonly property real bottomGap: 6    // shelf to screen edge
        readonly property real shelfHeight: base + pad * 2
        readonly property bool autohide: Config.dock.autohide || fullscreenHere
        property bool hovered: false
        property string menuFor: ""            // key of the item whose context menu is open
        readonly property bool shown: !ShellState.missionControl && !ShellState.overlayActive
            && (!autohide || hovered || menuFor !== "" || reveal.containsMouse)
        property real hideProgress: shown ? 0 : 1
        Behavior on hideProgress {
            NumberAnimation { duration: dock.shown ? 320 : 260; easing.type: Easing.BezierSpline; easing.bezierCurve: dock.shown ? [0.2, 0.9, 0.3, 1, 1, 1] : Theme.curveAccel }
        }

        // mouse x in window coordinates while over the dock; -1 = none
        property real mouseX: -1

        // ── Model ──────────────────────────────────────────────────────
        readonly property var running: {
            const seen = {};
            const out = [];
            for (const t of Hypr.toplevels) {
                const id = Hypr.appIdOf(t);
                if (!id)
                    continue;
                const k = id.toLowerCase();
                if (!seen[k]) {
                    seen[k] = true;
                    out.push(id);
                }
            }
            return out;
        }
        readonly property var items: {
            // pinned apps that are not installed are skipped (but kept in the config)
            const pinned = Config.pinned.filter(id => Apps.entryFor(id) !== null || dock.running.some(r => r.toLowerCase() === id.toLowerCase())).map(id => ({ kind: "app", key: "app:" + id, appId: id, pinned: true }));
            const pinnedKeys = Config.pinned.map(id => id.toLowerCase());
            const isPinned = id => pinnedKeys.includes(id.toLowerCase()) || pinnedKeys.includes((Apps.entryFor(id)?.id ?? "").toLowerCase());
            const extra = dock.running.filter(id => !isPinned(id)).map(id => ({ kind: "app", key: "app:" + id, appId: id, pinned: false }));
            const minimized = Config.dock.minimizeIntoApp ? [] : Hypr.toplevels.filter(t => Hypr.isMinimized(t)).map(t => ({ kind: "window", key: "win:" + t.address, toplevel: t }));
            return [
                { kind: "launchpad", key: "launchpad" },
                ...pinned,
                ...extra,
                { kind: "separator", key: "sep" },
                ...minimized,
                { kind: "trash", key: "trash" }
            ];
        }

        // ── Window ─────────────────────────────────────────────────────
        visible: true
        color: "transparent"
        WlrLayershell.namespace: "macos-dock"
        WlrLayershell.layer: WlrLayer.Top
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusiveZone: autohide ? 0 : shelfHeight + bottomGap
        implicitHeight: menuFor !== "" ? 420 : big + 70

        mask: Region {
            Region { item: hoverZone }
            Region { item: reveal }
            Region { item: menuLoader.item ?? null }
        }
        BackgroundEffect.blurRegion: Region {
            Region { item: shelf; radius: Theme.radiusDock }
            Region { item: tooltip.visible ? tooltip : null; radius: tooltip.height / 2 }
            Region { item: menuLoader.item ?? null; radius: Theme.radiusMenu }
        }

        // a thin strip at the screen edge that reveals an auto-hidden dock
        MouseArea {
            id: reveal
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: shelf.width
            height: dock.autohide && !dock.fullscreenHere ? 3 : 0
            hoverEnabled: true
        }

        // where the pointer counts as "over the dock" (icons + magnified area)
        MouseArea {
            id: hoverZone
            x: shelf.x - 20
            width: shelf.width + 40
            y: dock.height - dock.bottomGap - dock.shelfHeight - (dock.mouseX >= 0 ? dock.big - dock.base : 0) + dock.hideProgress * (dock.shelfHeight + dock.bottomGap + 4)
            height: dock.height - y
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: mouse => dock.mouseX = mouse.x + x
            onContainsMouseChanged: {
                dock.hovered = containsMouse;
                if (!containsMouse)
                    dock.mouseX = -1;
            }
        }

        // ── Shelf ──────────────────────────────────────────────────────
        // unmagnified layout, used to compute magnification from the cursor
        readonly property real unitW: base + 4
        readonly property real sepW: 17
        readonly property real baseWidth: items.reduce((w, it) => w + (it.kind === "separator" ? sepW : unitW), 0)
        readonly property real baseLeft: (width - baseWidth) / 2

        function baseCenter(index) {
            let x = baseLeft;
            for (let i = 0; i < index; i++)
                x += items[i].kind === "separator" ? sepW : unitW;
            return x + (items[index].kind === "separator" ? sepW : unitW) / 2;
        }
        function sizeFor(index) {
            if (mouseX < 0 || big === base)
                return base;
            const d = Math.abs(mouseX - baseCenter(index));
            const range = base * 2.6;
            if (d > range)
                return base;
            const t = Math.cos(d / range * Math.PI / 2);
            return base + (big - base) * t * t;
        }

        GlassPanel {
            id: shelf
            width: row.width + dock.pad * 2
            height: dock.shelfHeight
            anchors.horizontalCenter: parent.horizontalCenter
            y: dock.height - dock.bottomGap - height + dock.hideProgress * (height + dock.bottomGap + 8)
            radius: Theme.radiusDock
            color: Theme.glassThin
            shadowBlur: 30
            shadowOffset: 6
            Behavior on width {
                enabled: dock.mouseX < 0
                NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
            }
        }

        Row {
            id: row
            anchors.horizontalCenter: shelf.horizontalCenter
            anchors.bottom: shelf.bottom
            anchors.bottomMargin: dock.pad
            spacing: 0

            Repeater {
                model: ScriptModel {
                    values: dock.items
                    objectProp: "key"
                }
                delegate: DockItem {
                    required property var modelData
                    required property int index
                    dock: dock
                    data_: modelData
                    size: modelData.kind === "separator" ? dock.base : dock.sizeFor(index)
                    width: modelData.kind === "separator" ? dock.sepW : size + 4
                    onShowTooltip: (item, text) => tooltip.show(item, text)
                    onHideTooltip: tooltip.hide()
                    onOpenMenu: (item, d) => menuLoader.openFor(item, d)
                }
            }
        }

        // ── Tooltip ────────────────────────────────────────────────────
        Rectangle {
            id: tooltip
            property Item target: null
            property string text: ""
            function show(item, t) {
                target = item;
                text = t;
            }
            function hide() {
                target = null;
            }
            visible: target !== null && dock.menuFor === "" && dock.shown
            readonly property point anchorPt: target ? target.mapToItem(dock.contentItem, target.width / 2, 0) : Qt.point(0, 0)
            x: Math.round(anchorPt.x - width / 2)
            y: Math.round(anchorPt.y - height - 12)
            width: tipLabel.implicitWidth + 22
            height: 26
            radius: 13
            color: Theme.glassThick
            border.width: 0.5
            border.color: Theme.glassOutline
            Label {
                id: tipLabel
                anchors.centerIn: parent
                text: tooltip.text
                size: Theme.textMd
            }
        }

        // ── Context menu ───────────────────────────────────────────────
        Loader {
            id: menuLoader
            active: dock.menuFor !== ""
            property Item target: null
            property var entry: null
            function openFor(item, d) {
                target = item;
                entry = d;
                dock.menuFor = d.key;
            }
            sourceComponent: DockMenu {
                dock: dock
                entry: menuLoader.entry
                readonly property point anchorPt: menuLoader.target ? menuLoader.target.mapToItem(dock.contentItem, menuLoader.target.width / 2, 0) : Qt.point(0, 0)
                x: Math.max(8, Math.min(dock.width - width - 8, Math.round(anchorPt.x - width / 2)))
                y: Math.round(anchorPt.y - height - 10)
                onClosed: dock.menuFor = ""
            }
        }

        HyprlandFocusGrab {
            active: dock.menuFor !== ""
            windows: [dock]
            onCleared: dock.menuFor = ""
        }
    }
}
