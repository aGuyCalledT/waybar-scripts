pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.common
import qs.services
import qs.widgets

// Banners: top right of the focused display, sliding in from the edge.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // stays mapped a moment after the last banner so it can slide out
    property bool hasBanners: Notifs.popups.length > 0
    // step aside while a status-area popover (Control Center, Wi-Fi…) is open
    visible: (hasBanners || linger.running) && (ShellState.popup === "" || ShellState.popup.startsWith("menu:"))
    onHasBannersChanged: if (!hasBanners) linger.restart()
    Timer {
        id: linger
        interval: 400
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.top: true
    anchors.right: true
    margins.top: Theme.menuBarHeight
    implicitWidth: 360 + 60
    implicitHeight: Math.max(200, Math.min(bannerList.contentHeight + 60, (screen?.height ?? 1080) - 120))

    mask: Region { item: bannerList.contentItem }
    BackgroundEffect.blurRegion: Region {
        regions: bannerList.contentItem.children.filter(c => c.blur !== undefined).map(c => c.blur)
    }

    ListView {
        id: bannerList
        x: 30
        y: 10
        width: 360
        height: parent.height - 10
        spacing: 8
        interactive: false
        model: ScriptModel { values: Notifs.popups }

        delegate: Item {
            id: wrap
            required property var modelData
            property Region blur: Region { item: card; radius: Theme.radiusNotification }
            width: 360
            height: card.implicitHeight

            NotificationCard {
                id: card
                width: parent.width
                notification: wrap.modelData
                banner: true
            }

            Timer {
                running: !card.hovered && wrap.modelData.urgency !== NotificationUrgency.Critical
                interval: wrap.modelData.expireTimeout > 0 ? Math.max(3000, wrap.modelData.expireTimeout) : 5500
                onTriggered: Notifs.hidePopup(wrap.modelData)
            }
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: 400; to: 0; duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 1.1, 0.3, 1, 1, 1] }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; to: 400; duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveAccel }
                NumberAnimation { property: "opacity"; to: 0; duration: 260 }
            }
        }
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
        }
    }
}
