pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.widgets

// Volume / brightness / input source feedback. Like macOS 26 it drops down
// as a small glass module at the top right, under the menu bar.
PanelWindow {
    id: root

    property string kind: ""           // volume | brightness | layout
    property bool showing: false

    function show(k) {
        kind = k;
        showing = true;
        hideTimer.restart();
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: showing || card.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.top: true
    anchors.right: true
    margins.top: Theme.menuBarHeight
    implicitWidth: 330 + 40
    implicitHeight: 64 + 40
    mask: Region {}
    BackgroundEffect.blurRegion: Region { item: card; radius: card.radius }

    Connections {
        target: Audio
        function onChanged() { root.show("volume"); }
    }
    Connections {
        target: Brightness
        function onChanged() { root.show("brightness"); }
    }
    Connections {
        target: KbLayout
        function onNameChanged() {
            if (KbLayout.multiple && startup.done)
                root.show("layout");
        }
    }
    Timer {
        id: startup
        property bool done: false
        running: true
        interval: 3000
        onTriggered: done = true
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: root.showing = false
    }

    Item {
        id: card
        readonly property real radius: 20
        x: 20 + (root.showing ? 0 : 0)
        y: root.showing ? Theme.popoverGap : -10
        width: 330
        height: 58
        opacity: root.showing ? 1 : 0
        Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: root.showing ? [0.2, 1.2, 0.35, 1, 1, 1] : Theme.curveAccel } }
        Behavior on opacity { NumberAnimation { duration: root.showing ? 120 : 260 } }

        GlassPanel {
            anchors.fill: parent
            radius: card.radius
            color: Theme.glass
            shadowBlur: 28
            shadowOffset: 8
        }

        readonly property real value: root.kind === "volume" ? (Audio.muted ? 0 : Audio.volume) : Brightness.value
        readonly property string iconName: root.kind === "volume" ? Audio.volumeIcon(Audio.volume, Audio.muted) : root.kind === "brightness" ? (Brightness.value < 0.35 ? "brightness_low" : Brightness.value < 0.7 ? "brightness_medium" : "brightness_high") : "keyboard"
        readonly property string title: root.kind === "volume" ? (Audio.nameOf(Audio.sink) || "Sound") : root.kind === "brightness" ? "Display" : "Input Source"

        Column {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.topMargin: 9
            spacing: 6

            Label {
                text: card.title
                size: Theme.textSm
                bold: true
                elide: Text.ElideRight
                width: parent.width
            }

            Row {
                visible: root.kind !== "layout"
                width: parent.width
                spacing: 10
                Icon {
                    name: card.iconName
                    fill: 1
                    size: 17
                    color: Theme.label
                    anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    width: parent.width - 27 - 10 - pctLabel.width - 10
                    height: 6
                    radius: 3
                    color: Theme.fill
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle {
                        width: Math.max(height, parent.width * Math.min(1, card.value))
                        height: parent.height
                        radius: 3
                        color: Theme.dark ? "white" : Qt.rgba(0, 0, 0, 0.75)
                        Behavior on width { NumberAnimation { duration: 90 } }
                    }
                }
                Label {
                    id: pctLabel
                    width: 30
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(card.value * 100)
                    size: Theme.textSm
                    color: Theme.secondaryLabel
                    font.features: ({ "tnum": 1 })
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                visible: root.kind === "layout"
                spacing: 8
                Rectangle {
                    width: 26
                    height: 18
                    radius: 4
                    color: "transparent"
                    border.width: 1.2
                    border.color: Theme.label
                    anchors.verticalCenter: parent.verticalCenter
                    Label {
                        anchors.centerIn: parent
                        text: KbLayout.short
                        size: 9.5
                        bold: true
                    }
                }
                Label {
                    text: KbLayout.name
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
