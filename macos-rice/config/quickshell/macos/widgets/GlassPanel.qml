import QtQuick
import qs.common

// The macOS material: compositor blur behind (requested by the window),
// a translucent tint, a hairline outline and a bright inner rim.
Item {
    id: root
    property real radius: Theme.radiusPanel
    property color color: Theme.glass
    property bool shadow: true
    property real shadowBlur: 34
    property real shadowOffset: 10
    property color shadowColor: Theme.shadow
    property bool rim: true
    property bool outline: true

    OuterShadow {
        anchors.fill: parent
        visible: root.shadow
        radius: root.radius
        blur: root.shadowBlur
        offsetY: root.shadowOffset
        color: root.shadowColor
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.color
        border.width: root.outline ? 1 : 0
        border.color: Theme.glassOutline
        Behavior on color {
            ColorAnimation { duration: Theme.durMed }
        }
    }

    // Inner highlight: brighter along the top edge, like light catching glass
    Rectangle {
        anchors.fill: parent
        anchors.margins: root.outline ? 1 : 0
        visible: root.rim
        radius: Math.max(0, root.radius - 1)
        color: "transparent"
        border.width: 1
        border.color: Theme.glassRim
        opacity: 0.55
    }
    Rectangle {
        visible: root.rim
        anchors.top: parent.top
        anchors.topMargin: root.outline ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - root.radius * 2
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.glassRim }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
