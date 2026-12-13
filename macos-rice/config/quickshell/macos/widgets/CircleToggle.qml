import QtQuick
import qs.common

// Round Control Center toggle: accent-filled with a white symbol when on.
Item {
    id: root
    property bool active: false
    property string icon: ""
    property real diameter: 30
    property color activeColor: Theme.accent
    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.active ? root.activeColor : Theme.fill
        scale: area.pressed ? 0.92 : 1
        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: root.diameter * 0.56
            fill: root.active ? 1 : 0
            color: root.active ? "white" : Theme.label
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
