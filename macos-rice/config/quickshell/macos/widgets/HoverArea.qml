import QtQuick
import qs.common

// Rounded hover/press highlight with a MouseArea, used by list rows,
// menu bar items and buttons.
MouseArea {
    id: root
    property real radius: Theme.radiusSmall
    property color hoverColor: Theme.hover
    property color pressColor: Theme.pressed
    property bool highlighted: false
    property color highlightColor: Theme.hover

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.pressed ? root.pressColor : (root.highlighted ? root.highlightColor : (root.containsMouse ? root.hoverColor : "transparent"))
        Behavior on color {
            ColorAnimation { duration: 90 }
        }
    }
}
