import QtQuick
import qs.common

// NSSwitch
Item {
    id: root
    property bool checked: false
    signal toggled(bool value)
    implicitWidth: 36
    implicitHeight: 21

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.fillStrong
        Behavior on color {
            ColorAnimation { duration: Theme.durFast }
        }

        Rectangle {
            id: knob
            width: parent.height - 4
            height: width
            radius: width / 2
            y: 2
            x: root.checked ? parent.width - width - 2 : 2
            color: "white"
            border.width: Theme.dark ? 0 : 0.5
            border.color: Qt.rgba(0, 0, 0, 0.08)
            Behavior on x {
                NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveSpring }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
