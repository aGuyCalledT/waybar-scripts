pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.widgets

// Mission Control: the desktop zooms out, every window of the current space
// flies to a tidy grid of live thumbnails, and the Spaces bar slides down
// from the top. Click a window to focus it, drag it onto a space to move it,
// click a space to switch, "+" adds one. Esc / swipe down / empty click exits.
PanelWindow {
    id: root

    readonly property bool open: ShellState.missionControl
    property real progress: open ? 1 : 0
    Behavior on progress {
        NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
    }

    readonly property HyprlandMonitor monitor: Hyprland.focusedMonitor
    screen: Quickshell.screens.find(s => s.name === monitor?.name) ?? Quickshell.screens[0]
    readonly property int activeWs: monitor?.activeWorkspace?.id ?? 1
    readonly property var spaces: {
        const ids = Hypr.workspaces.filter(w => !w.monitor || w.monitor === root.monitor).map(w => w.id);
        if (!ids.includes(activeWs))
            ids.push(activeWs);
        return ids.sort((a, b) => a - b);
    }
    readonly property var windows: Hypr.toplevels.filter(t => t.workspace?.id === root.activeWs && t.wayland)

    visible: open || progress > 0.001
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-mission"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    onOpenChanged: if (open) Hyprland.refreshToplevels()

    // darkened, blurred desktop
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.30 * root.progress
    }
    Image {
        id: wall
        anchors.fill: parent
        source: "file://" + Theme.stateDir + "/wallpaper/current"
        fillMode: Image.PreserveAspectCrop
        visible: false
        cache: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 1
        blurMax: 48
        brightness: -0.12
        opacity: root.progress
    }

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.missionControl = false
    }

    Item {
        anchors.fill: parent
        focus: root.open
        Keys.onEscapePressed: ShellState.missionControl = false
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left)
                Hypr.nextWorkspace(-1);
            else if (event.key === Qt.Key_Right)
                Hypr.nextWorkspace(1);
        }
    }

    // ── Spaces bar ─────────────────────────────────────────────────────
    readonly property real thumbH: 86
    readonly property real thumbW: thumbH * (root.width / Math.max(1, root.height))

    Item {
        id: spacesBar
        width: parent.width
        height: root.thumbH + 50
        y: -height + (height + 0) * root.progress
        opacity: root.progress

        Row {
            id: spacesRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: 18
            spacing: 22
            Repeater {
                model: root.spaces
                Column {
                    id: space
                    required property int modelData
                    readonly property bool current: modelData === root.activeWs
                    spacing: 6
                    DropArea {
                        width: root.thumbW
                        height: root.thumbH
                        keys: ["window"]
                        onDropped: drop => Hypr.moveToWorkspace(drop.source.toplevel, space.modelData)
                        Rectangle {
                            id: frame
                            anchors.fill: parent
                            radius: 10
                            color: Qt.rgba(0, 0, 0, 0.2)
                            border.width: space.current || parent.containsDrag ? 3 : 1
                            border.color: space.current || parent.containsDrag ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(1, 1, 1, 0.25)
                            clip: true
                            Image {
                                anchors.fill: parent
                                anchors.margins: 1
                                source: wall.source
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 320
                                cache: false
                            }
                            // miniature windows
                            Repeater {
                                model: root.open ? Hypr.toplevels.filter(t => t.workspace?.id === space.modelData && t.wayland) : []
                                ScreencopyView {
                                    required property var modelData
                                    readonly property var at: modelData.lastIpcObject?.at ?? [0, 0]
                                    readonly property var sz: modelData.lastIpcObject?.size ?? [root.width / 2, root.height / 2]
                                    readonly property real k: frame.width / root.width
                                    x: (at[0] - (root.monitor?.x ?? 0)) * k
                                    y: (at[1] - (root.monitor?.y ?? 0)) * k
                                    width: sz[0] * k
                                    height: sz[1] * k
                                    captureSource: modelData.wayland
                                    live: false
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: Hypr.focusWorkspace(space.modelData)
                            }
                        }
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Desktop " + space.modelData
                        size: Theme.textSm
                        bold: space.current
                        color: "white"
                        style: Text.Raised
                        styleColor: Qt.rgba(0, 0, 0, 0.35)
                    }
                }
            }
        }

        // add a space
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 24
            y: 18 + root.thumbH / 2 - height / 2
            width: 44
            height: 44
            radius: 22
            color: addArea.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.16)
            Icon {
                anchors.centerIn: parent
                name: "add"
                size: 26
                color: "white"
            }
            MouseArea {
                id: addArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Hypr.newWorkspace()
            }
        }
    }

    // ── Window grid ───────────────────────────────────────────────────
    Item {
        id: stage
        x: 60
        y: spacesBar.height + 30
        width: root.width - 120
        height: root.height - y - 70

        readonly property int n: root.windows.length
        readonly property int cols: Math.max(1, Math.ceil(Math.sqrt(n * stage.width / stage.height / (16 / 10))))
        readonly property int rows: Math.max(1, Math.ceil(n / cols))
        readonly property real cellW: width / cols
        readonly property real cellH: height / rows

        Repeater {
            model: root.windows
            Item {
                id: win
                required property var modelData
                required property int index
                readonly property var toplevel: modelData
                readonly property var at: modelData.lastIpcObject?.at ?? [0, 0]
                readonly property var sz: modelData.lastIpcObject?.size ?? [800, 600]
                // real position in stage coordinates
                readonly property real realX: at[0] - (root.monitor?.x ?? 0) - stage.x
                readonly property real realY: at[1] - (root.monitor?.y ?? 0) - stage.y
                // grid slot (rows centered when the last one is short)
                readonly property int r: Math.floor(index / stage.cols)
                readonly property int c: index % stage.cols
                readonly property int inRow: r === stage.rows - 1 ? stage.n - r * stage.cols : stage.cols
                readonly property real k: Math.min((stage.cellW - 40) / sz[0], (stage.cellH - 56) / sz[1], 1)
                readonly property real gridW: sz[0] * k
                readonly property real gridH: sz[1] * k
                readonly property real gridX: (stage.width - inRow * stage.cellW) / 2 + c * stage.cellW + (stage.cellW - gridW) / 2
                readonly property real gridY: r * stage.cellH + (stage.cellH - gridH) / 2 - 10
                readonly property real p: root.progress

                x: realX + (gridX - realX) * p
                y: realY + (gridY - realY) * p
                width: sz[0] + (gridW - sz[0]) * p
                height: sz[1] + (gridH - sz[1]) * p
                z: area.drag.active ? 10 : 0

                Drag.active: area.drag.active
                Drag.keys: ["window"]
                Drag.source: win
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -4
                    radius: 14
                    color: "transparent"
                    border.width: 3
                    border.color: Theme.accent
                    visible: area.containsMouse && root.open
                }
                ScreencopyView {
                    id: shot
                    anchors.fill: parent
                    captureSource: win.modelData.wayland
                    live: root.open
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.8
                        shadowOpacity: 0.45
                        shadowVerticalOffset: 8
                    }
                }
                // title pill under the hovered window
                Rectangle {
                    visible: area.containsMouse && root.open
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.bottom
                    anchors.topMargin: 10
                    width: Math.min(titleLabel.implicitWidth + 20, stage.cellW)
                    height: 24
                    radius: 12
                    color: Qt.rgba(0, 0, 0, 0.5)
                    Label {
                        id: titleLabel
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 20)
                        text: Hypr.titleOf(win.modelData) || Apps.nameFor(Hypr.appIdOf(win.modelData))
                        size: Theme.textSm
                        color: "white"
                        elide: Text.ElideRight
                    }
                }
                AppIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.bottom
                    width: 44
                    height: 44
                    implicitSize: 64
                    appId: Hypr.appIdOf(win.modelData)
                    opacity: root.progress
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    drag.target: win
                    drag.threshold: 8
                    onReleased: {
                        if (drag.active)
                            win.Drag.drop();
                        // snap back to the grid (the binding was broken by dragging)
                        win.x = Qt.binding(() => win.realX + (win.gridX - win.realX) * win.p);
                        win.y = Qt.binding(() => win.realY + (win.gridY - win.realY) * win.p);
                    }
                    onClicked: {
                        ShellState.missionControl = false;
                        Hypr.focusWindow(win.modelData);
                    }
                }
            }
        }
    }
}
