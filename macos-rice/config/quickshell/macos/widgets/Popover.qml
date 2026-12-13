pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common

// A popover hanging from the menu bar: menus, Control Center, Wi-Fi…
// Only one is open at a time (ShellState.popup), clicking elsewhere closes it.
PanelWindow {
    id: root

    required property string name
    property var barWindow: null
    property real panelWidth: 260
    property string align: "left"          // left | right | center (relative to ShellState.popupX)
    property real radius: Theme.radiusMenu
    property color material: Theme.glassThick
    property real padding: 5
    property bool menuStyle: true          // menus appear instantly and fade out, panels pop
    property bool keyboard: false          // needs text input (Wi-Fi password…)
    default property alias content: body.data

    // captured once: binding to screen here loops (visible → screen → open)
    property string screenName: ""
    Component.onCompleted: screenName = screen?.name ?? ""
    readonly property bool open: ShellState.popup === name && ShellState.popupScreen === screenName
    readonly property Item contentChild: body.children.length > 0 ? body.children[0] : null
    readonly property real panelHeight: (contentChild?.implicitHeight ?? 0) + padding * 2
    readonly property real pad: 44

    readonly property real _desiredLeft: {
        const x = ShellState.popupX;
        let left = align === "right" ? x - panelWidth : align === "center" ? x - panelWidth / 2 : x;
        return Math.max(8, Math.min(left, (screen?.width ?? 1920) - panelWidth - 8));
    }
    readonly property real _windowLeft: Math.max(0, _desiredLeft - pad)

    visible: open || panel.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? (keyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None

    anchors.top: true
    anchors.left: true
    margins.top: Theme.menuBarHeight
    margins.left: _windowLeft
    implicitWidth: panelWidth + pad * 2
    implicitHeight: Theme.popoverGap + panelHeight + pad

    mask: Region { item: panel }
    BackgroundEffect.blurRegion: Region { item: panel; radius: root.radius }

    HyprlandFocusGrab {
        active: root.open && root.visible
        windows: root.barWindow ? [root, root.barWindow] : [root]
        onCleared: if (root.open) ShellState.close()
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.close()
    }

    Item {
        id: panel
        x: root._desiredLeft - root._windowLeft
        y: root.open ? Theme.popoverGap : Theme.popoverGap - (root.menuStyle ? 0 : 6)
        width: root.panelWidth
        height: root.panelHeight
        opacity: root.open ? 1 : 0
        scale: root.open || root.menuStyle ? 1 : 0.97
        transformOrigin: root.align === "right" ? Item.TopRight : root.align === "center" ? Item.Top : Item.TopLeft

        Behavior on opacity {
            NumberAnimation {
                duration: root.open ? (root.menuStyle ? 0 : Theme.durFast) : (root.menuStyle ? 180 : Theme.durFast)
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
        }
        Behavior on y {
            NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
        }
        Behavior on height {
            enabled: root.open && !root.menuStyle
            NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
        }

        GlassPanel {
            anchors.fill: parent
            radius: root.radius
            color: root.material
            shadowBlur: root.menuStyle ? 24 : 36
            shadowOffset: root.menuStyle ? 8 : 12
        }

        Item {
            id: body
            anchors.fill: parent
            anchors.margins: root.padding
            clip: true
        }
    }
}
