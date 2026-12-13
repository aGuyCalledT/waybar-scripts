import QtQuick
import QtQuick.Shapes
import qs.common

// The macOS Wi-Fi fan: a dot and three arcs, lit according to strength.
Item {
    id: root
    property real strength: 1.0        // 0…1
    property bool connected: true
    property color color: Theme.menuBarText
    implicitWidth: 17
    implicitHeight: 13

    readonly property int bars: !connected ? 0 : strength > 0.66 ? 3 : strength > 0.33 ? 2 : 1
    readonly property real cx: width / 2
    readonly property real cy: height - 1.2

    Repeater {
        model: 3
        Shape {
            id: arc
            required property int index
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property real r: 4.2 + index * 4.1
            ShapePath {
                strokeWidth: 2.1
                strokeColor: arc.index < root.bars ? root.color : Theme.withAlpha(root.color, 0.3)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: root.cx
                    centerY: root.cy
                    radiusX: arc.r
                    radiusY: arc.r
                    startAngle: -135
                    sweepAngle: 90
                }
            }
        }
    }
    Rectangle {
        width: 3
        height: 3
        radius: 1.5
        x: root.cx - 1.5
        y: root.cy - 2
        color: root.connected ? root.color : Theme.withAlpha(root.color, 0.3)
    }
}
