pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.widgets

// ⌘Tab: big app icons on a glass shelf in the middle of the screen. Keep ⌘
// held and press Tab / ⇧Tab (or the arrows) to move, release ⌘ to switch.
// Q quits the selected app, H hides it, Esc cancels.
PanelWindow {
    id: root

    readonly property bool open: ShellState.switcher
    property int current: 0
    property var apps: []

    function next(delta) {
        if (!open) {
            apps = Hypr.runningApps;
            if (apps.length === 0)
                return;
            current = apps.length > 1 ? (delta > 0 ? 1 : apps.length - 1) : 0;
            ShellState.switcher = true;
            return;
        }
        current = (current + delta + apps.length) % apps.length;
    }
    function commit() {
        const id = apps[current];
        ShellState.switcher = false;
        if (!id)
            return;
        const wins = Hypr.windowsOf(id);
        if (wins.length > 0 && wins.every(w => Hypr.isMinimized(w))) {
            for (const w of wins)
                Hypr.restore(w);
        } else {
            const w = Hypr.lastWindowOf(id);
            if (w)
                Hypr.focusWindow(w);
        }
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    mask: Region { item: shelf }
    BackgroundEffect.blurRegion: Region { item: shelf; radius: shelf.radius }

    // If the release of ⌘ never reaches us (focus race), don't stay up forever.
    Timer {
        running: root.open
        interval: 8000
        onTriggered: root.commit()
    }

    Item {
        anchors.fill: parent
        focus: root.open
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Meta || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R) {
                root.commit();
                event.accepted = true;
            }
        }
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Tab:
            case Qt.Key_Right:
                root.next(1);
                break;
            case Qt.Key_Backtab:
            case Qt.Key_Left:
                root.next(-1);
                break;
            case Qt.Key_Escape:
                ShellState.switcher = false;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                root.commit();
                break;
            case Qt.Key_Q:
                Hypr.quitApp(root.apps[root.current]);
                root.apps = root.apps.filter((_, i) => i !== root.current);
                root.current = Math.min(root.current, root.apps.length - 1);
                if (root.apps.length === 0)
                    ShellState.switcher = false;
                break;
            case Qt.Key_H:
                Hypr.hideApp(root.apps[root.current]);
                break;
            default:
                return;
            }
            event.accepted = true;
        }
    }

    Item {
        id: shelf
        readonly property real radius: 26
        readonly property real cell: Math.min(118, (root.width - 120) / Math.max(1, root.apps.length))
        anchors.centerIn: parent
        width: Math.max(1, root.apps.length) * cell + 24
        height: cell + 24 + 26
        scale: root.open ? 1 : 0.94
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        GlassPanel {
            anchors.fill: parent
            radius: shelf.radius
            color: Theme.glass
            shadowBlur: 40
            shadowOffset: 12
        }

        Row {
            x: 12
            y: 12
            Repeater {
                model: root.apps
                Item {
                    id: cellItem
                    required property string modelData
                    required property int index
                    readonly property bool selected: index === root.current
                    width: shelf.cell
                    height: shelf.cell
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: cellItem.selected ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)) : "transparent"
                    }
                    AppIcon {
                        anchors.centerIn: parent
                        width: shelf.cell * 0.78
                        height: width
                        implicitSize: 96
                        appId: cellItem.modelData
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.current = cellItem.index
                        onClicked: root.commit()
                    }
                }
            }
        }

        Label {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            x: 12 + root.current * shelf.cell + shelf.cell / 2 - width / 2
            text: Apps.nameFor(root.apps[root.current] ?? "")
            size: Theme.textMd
            color: Theme.label
            Behavior on x { NumberAnimation { duration: 90 } }
        }
    }
}
