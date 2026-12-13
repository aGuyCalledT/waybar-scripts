pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.common
import qs.services
import qs.widgets

// A macOS notification: app icon, bold title, body, relative time, optional
// image; on hover a close button and the actions appear.
Item {
    id: root
    required property var notification
    property bool banner: false
    property bool showShadow: true
    readonly property bool hovered: hover.hovered
    property bool interceptClick: false
    signal dismissed
    signal intercepted

    implicitWidth: 360
    implicitHeight: content.implicitHeight + 24

    HoverHandler { id: hover }

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radiusNotification
        color: Theme.glassThick
        shadow: root.showShadow
        shadowBlur: 26
        shadowOffset: 8
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.interceptClick) {
                root.intercepted();
                return;
            }
            const def = root.notification.actions.find(a => a.identifier === "default");
            if (def)
                def.invoke();
            else {
                const app = root.notification.desktopEntry || root.notification.appName;
                const wins = Hypr.windowsOf(app);
                if (wins.length > 0)
                    Hypr.focusWindow(wins[0]);
            }
            if (!root.notification.resident)
                Notifs.dismiss(root.notification);
            root.dismissed();
        }
    }

    Item {
        id: content
        x: 12
        y: 12
        width: parent.width - 24
        implicitHeight: Math.max(textCol.implicitHeight, 38) + (actionsRow.visible ? actionsRow.height + 8 : 0)

        AppIcon {
            id: icon
            width: 38
            height: 38
            iconName: root.notification.appIcon || root.notification.desktopEntry || root.notification.appName
        }

        Column {
            id: textCol
            anchors.left: icon.right
            anchors.leftMargin: 10
            anchors.right: thumb.visible ? thumb.left : parent.right
            anchors.rightMargin: thumb.visible ? 8 : 0
            spacing: 1

            Item {
                width: parent.width
                height: titleLabel.implicitHeight
                Label {
                    id: titleLabel
                    width: parent.width - time.implicitWidth - 6
                    text: root.notification.summary || root.notification.appName
                    bold: true
                }
                Label {
                    id: time
                    anchors.right: parent.right
                    text: Notifs.relativeTime(root.notification, Time.now)
                    size: Theme.textXs
                    color: Theme.secondaryLabel
                }
            }
            Label {
                width: parent.width
                visible: text !== ""
                text: root.notification.body
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: root.banner ? 3 : 5
                color: Theme.label
                size: Theme.textMd - 0.5
                onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
            }
        }

        ClippingRectangle {
            id: thumb
            anchors.right: parent.right
            anchors.top: parent.top
            width: 38
            height: 38
            radius: 8
            color: "transparent"
            // only real pictures (album art, screenshots…), not the app icon again
            visible: root.notification.image !== "" && !root.notification.image.startsWith("image://icon/")
            Image {
                anchors.fill: parent
                source: root.notification.image
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 96
                sourceSize.height: 96
                asynchronous: true
            }
        }

        Row {
            id: actionsRow
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            spacing: 6
            height: 26
            visible: root.hovered && root.notification.actions.filter(a => a.identifier !== "default").length > 0
            Repeater {
                model: root.notification.actions.filter(a => a.identifier !== "default")
                MacButton {
                    required property var modelData
                    height: 26
                    text: modelData.text
                    onClicked: {
                        modelData.invoke();
                        if (!root.notification.resident)
                            Notifs.dismiss(root.notification);
                    }
                }
            }
        }
    }

    // Close button: top-left, appears on hover (macOS)
    Rectangle {
        x: -6
        y: -6
        width: 20
        height: 20
        radius: 10
        opacity: root.hovered ? 1 : 0
        visible: opacity > 0
        color: Theme.dark ? Qt.rgba(0.25, 0.25, 0.27, 0.95) : Qt.rgba(0.97, 0.97, 0.98, 0.98)
        border.width: 0.5
        border.color: Theme.glassOutline
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        Icon {
            anchors.centerIn: parent
            name: "close"
            size: 13
            weight: 600
            color: Theme.secondaryLabel
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                Notifs.dismiss(root.notification);
                root.dismissed();
            }
        }
    }
}
