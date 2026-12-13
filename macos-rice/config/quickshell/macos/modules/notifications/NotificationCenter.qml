pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.widgets

// Notification Center: slides in from the right edge when the clock is
// clicked. Grouped notifications on top, widgets (calendar, weather,
// battery & system, now playing) below; every card is its own glass pane.
PanelWindow {
    id: root

    property var barWindow: null
    // captured once: binding to screen here loops (visible → screen → open)
    property string screenName: ""
    Component.onCompleted: screenName = screen?.name ?? ""
    readonly property bool open: ShellState.popup === "notifications" && ShellState.popupScreen === screenName
    property real slide: open ? 0 : 1
    Behavior on slide {
        NumberAnimation { duration: Theme.durSlow; easing.type: Easing.BezierSpline; easing.bezierCurve: root.open ? [0.2, 0.9, 0.25, 1, 1, 1] : Theme.curveAccel }
    }

    visible: open || slide < 0.999
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors.top: true
    anchors.right: true
    anchors.bottom: true
    margins.top: Theme.menuBarHeight
    implicitWidth: 400

    mask: Region { item: flick }
    BackgroundEffect.blurRegion: Region {
        regions: column.children.filter(c => c.blur !== undefined && c.visible).map(c => c.blur)
    }

    HyprlandFocusGrab {
        active: root.open && root.visible
        windows: root.barWindow ? [root, root.barWindow] : [root]
        onCleared: if (root.open) ShellState.close()
    }

    Item {
        anchors.fill: parent
        focus: root.open
        Keys.onEscapePressed: ShellState.close()
    }

    Flickable {
        id: flick
        x: 20 + root.slide * 420
        y: 8
        width: 360
        height: Math.min(column.implicitHeight, parent.height - 16)
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.DragAndOvershootBounds
        clip: false
        opacity: 1 - root.slide * 0.6

        Column {
            id: column
            width: parent.width
            spacing: 10

            // ── Header ──────────────────────────────────────────────
            Item {
                width: parent.width
                height: Notifs.count > 0 ? 26 : 0
                visible: Notifs.count > 0
                Label {
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    size: Theme.textLg
                    bold: true
                    color: "white"
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.25)
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 24
                    width: clearLabel.implicitWidth + 22
                    radius: 12
                    color: clearHover.containsMouse ? Theme.glassThick : Theme.glass
                    border.width: 0.5
                    border.color: Theme.glassOutline
                    Label {
                        id: clearLabel
                        anchors.centerIn: parent
                        text: "Clear All"
                        size: Theme.textSm
                        bold: true
                        color: Theme.secondaryLabel
                    }
                    MouseArea {
                        id: clearHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.clearAll()
                    }
                }
            }

            // ── Grouped notifications ───────────────────────────────
            Repeater {
                model: ScriptModel {
                    values: Notifs.groups()
                    objectProp: "app"
                }
                delegate: NotificationGroup {
                    required property var modelData
                    width: column.width
                    app: modelData.app
                    items: modelData.items
                }
            }

            Item {
                width: parent.width
                height: 4
            }

            // ── Widgets ─────────────────────────────────────────────
            CalendarWidget {
                width: parent.width
            }
            WeatherWidget {
                width: parent.width
                visible: Weather.ready
            }
            SystemWidget {
                width: parent.width
            }
        }
    }
}
