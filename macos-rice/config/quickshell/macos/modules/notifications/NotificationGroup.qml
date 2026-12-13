pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

// A stack of notifications from one app. Collapsed it shows the newest card
// with the next ones peeking out underneath (like macOS); click to expand.
Item {
    id: root

    required property string app
    required property var items
    property bool expanded: items.length === 1
    // a single blur region covering the whole stack
    property Region blur: Region {
        item: root.expanded ? stackCol : front
        radius: Theme.radiusNotification
    }

    implicitHeight: expanded ? header.height + stackCol.implicitHeight : front.implicitHeight + Math.min(root.items.length - 1, 2) * 8

    Behavior on implicitHeight {
        NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard }
    }

    // Header (expanded, more than one): app name + "Show Less" + clear
    Item {
        id: header
        width: parent.width
        height: root.expanded && root.items.length > 1 ? 30 : 0
        visible: height > 0
        Label {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.app
            size: Theme.textLg
            bold: true
            color: "white"
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.25)
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: [
                    { text: "Show Less", act: () => root.expanded = false },
                    { text: "✕", act: () => Notifs.clearApp(root.app) }
                ]
                Rectangle {
                    required property var modelData
                    height: 24
                    width: Math.max(24, t.implicitWidth + 20)
                    radius: 12
                    color: m.containsMouse ? Theme.glassThick : Theme.glass
                    border.width: 0.5
                    border.color: Theme.glassOutline
                    Label {
                        id: t
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        size: Theme.textSm
                        bold: true
                        color: Theme.secondaryLabel
                    }
                    MouseArea {
                        id: m
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.modelData.act()
                    }
                }
            }
        }
    }

    // Collapsed: peeking cards behind the front one
    Repeater {
        model: root.expanded ? 0 : Math.min(root.items.length - 1, 2)
        Rectangle {
            required property int index
            z: -1 - index
            x: 10 * (index + 1)
            width: root.width - 20 * (index + 1)
            y: front.height - 30 + 8 * (index + 1)
            height: 30
            radius: Theme.radiusNotification - 4
            color: Theme.withAlpha(Theme.glassThick, 0.62 - index * 0.18)
            border.width: 0.5
            border.color: Theme.glassOutline
        }
    }

    NotificationCard {
        id: front
        visible: !root.expanded
        width: parent.width
        notification: root.items[0]
        showShadow: false
        interceptClick: root.items.length > 1
        onIntercepted: root.expanded = true
    }

    Column {
        id: stackCol
        y: header.height
        width: parent.width
        spacing: 8
        visible: root.expanded
        Repeater {
            model: root.expanded ? root.items : []
            NotificationCard {
                required property var modelData
                width: stackCol.width
                notification: modelData
                showShadow: false
            }
        }
    }
}
