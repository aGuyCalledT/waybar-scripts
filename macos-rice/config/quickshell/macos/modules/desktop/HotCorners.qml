pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// Hot Corners (System Settings ▸ Desktop & Dock ▸ Hot Corners on a Mac).
// top-left: Mission Control · top-right: Notification Center
// bottom-left: Show Desktop · bottom-right: Apps
Variants {
    model: Config.general.hotCorners ? Quickshell.screens : []

    Scope {
        id: scope
        required property ShellScreen modelData

        component Corner: PanelWindow {
            id: corner
            property bool top: true
            property bool left: true
            signal triggered
            screen: scope.modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "macos-hotcorner"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors.top: top
            anchors.bottom: !top
            anchors.left: left
            anchors.right: !left
            implicitWidth: 2
            implicitHeight: 2
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: dwell.restart()
                onExited: dwell.stop()
            }
            Timer {
                id: dwell
                interval: 220
                onTriggered: corner.triggered()
            }
        }

        Corner {
            top: true
            left: true
            onTriggered: ShellState.missionControl = !ShellState.missionControl
        }
        Corner {
            top: true
            left: false
            onTriggered: ShellState.toggle("notifications", scope.modelData.name, scope.modelData.width - 10)
        }
        Corner {
            top: false
            left: true
            onTriggered: Hypr.showDesktop()
        }
        Corner {
            top: false
            left: false
            onTriggered: {
                ShellState.spotlightMode = "apps";
                ShellState.spotlight = true;
            }
        }
    }
}
