import QtQuick
import qs.common

// Control Center slider (macOS 26): a thick pill, white fill, the symbol
// riding inside the track on the left.
Item {
    id: root
    property real value: 0.5
    property string icon: ""
    property real trackHeight: 26
    property bool interactive: true
    signal moved(real value)

    implicitHeight: trackHeight
    implicitWidth: 200

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.trackHeight
        radius: height / 2
        color: Theme.fill
        clip: true

        Rectangle {
            id: fill
            height: parent.height
            width: Math.max(parent.height, parent.width * root.value)
            radius: height / 2
            color: Theme.dark ? Qt.rgba(1, 1, 1, 0.92) : "white"
            Behavior on width {
                enabled: !drag.pressed
                NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutCubic }
            }
        }

        // knob edge shading on light mode for contrast
        Rectangle {
            visible: !Theme.dark
            x: fill.width - height
            width: height
            height: parent.height
            radius: height / 2
            color: "transparent"
            border.width: 0.5
            border.color: Qt.rgba(0, 0, 0, 0.12)
        }

        Icon {
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            size: root.trackHeight * 0.62
            fill: 1
            color: Qt.rgba(0, 0, 0, 0.55)
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function update(mx) {
            root.moved(Math.max(0, Math.min(1, mx / width)));
        }
        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x); }
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
