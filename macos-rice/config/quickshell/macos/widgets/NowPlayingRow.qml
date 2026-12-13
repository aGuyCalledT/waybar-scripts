import QtQuick
import Quickshell.Widgets
import qs.common
import qs.services

// Album art, title/artist and transport controls.
Item {
    id: root
    property real artSize: height

    ClippingRectangle {
        id: art
        width: root.artSize
        height: root.artSize
        anchors.verticalCenter: parent.verticalCenter
        radius: 10
        color: Theme.fill
        Image {
            anchors.fill: parent
            source: Media.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 128
            sourceSize.height: 128
            visible: status === Image.Ready
        }
        Icon {
            anchors.centerIn: parent
            visible: Media.art === ""
            name: "music_note"
            size: root.artSize * 0.45
            color: Theme.secondaryLabel
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Media.raise()
        }
    }

    Column {
        anchors.left: art.right
        anchors.leftMargin: 10
        anchors.right: controls.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Label {
            width: parent.width
            text: Media.title || "Not Playing"
            bold: true
        }
        Label {
            width: parent.width
            text: Media.artist || Media.appName
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
            model: [
                { icon: "fast_rewind", act: () => Media.previous() },
                { icon: Media.playing ? "pause" : "play_arrow", act: () => Media.toggle() },
                { icon: "fast_forward", act: () => Media.next() }
            ]
            Item {
                required property var modelData
                width: 28
                height: 28
                Icon {
                    anchors.centerIn: parent
                    name: parent.modelData.icon
                    size: parent.modelData.icon === "pause" || parent.modelData.icon === "play_arrow" ? 26 : 22
                    fill: 1
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.modelData.act()
                }
            }
        }
    }
}
