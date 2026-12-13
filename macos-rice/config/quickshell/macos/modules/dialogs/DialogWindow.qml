pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.widgets

// Base for centered system dialogs (alerts, About, Force Quit, password).
// Pops in with a slight spring, like a macOS alert.
PanelWindow {
    id: root

    property bool open: false
    property real cardWidth: 280
    property real cardPadding: 20
    property bool dim: false
    default property alias content: body.data
    signal dismissed

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open || card.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-dialog"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    BackgroundEffect.blurRegion: Region { item: card; radius: Theme.radiusPanel }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.dim && root.open ? 0.25 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durMed } }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }

    Item {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * 0.08
        width: root.cardWidth
        height: (body.children.length > 0 ? body.children[0].implicitHeight : 0) + root.cardPadding * 2
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.9
        Behavior on opacity { NumberAnimation { duration: root.open ? 140 : 160 } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: root.open ? Theme.curveSpring : Theme.curveAccel } }

        MouseArea { anchors.fill: parent }

        GlassPanel {
            anchors.fill: parent
            radius: Theme.radiusPanel
            color: Theme.glassThick
            shadowBlur: 44
            shadowOffset: 16
        }
        Item {
            id: body
            anchors.fill: parent
            anchors.margins: root.cardPadding
            focus: root.open
            Keys.onEscapePressed: root.dismissed()
        }
    }
}
