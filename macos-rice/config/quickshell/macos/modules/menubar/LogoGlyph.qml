import QtQuick
import QtQuick.Shapes
import qs.common

// The system menu mark: a rounded hexagon "chip" (nodding to CachyOS'
// hexagon) drawn as a monochrome template symbol, like the Apple menu.
Item {
    id: root
    property color color: Theme.menuBarText
    implicitWidth: 16
    implicitHeight: 16

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill
            // rounded hexagon, with a "C" and a dot cut out of it
            PathSvg {
                path: "M6.9 0.8 Q8 0.2 9.1 0.8 L14.1 3.7 Q15.2 4.3 15.2 5.6 L15.2 10.4 Q15.2 11.7 14.1 12.3 L9.1 15.2 Q8 15.8 6.9 15.2 L1.9 12.3 Q0.8 11.7 0.8 10.4 L0.8 5.6 Q0.8 4.3 1.9 3.7 Z "
                    + "M10.9 5.6 Q9.8 4.5 8.1 4.5 Q4.6 4.5 4.6 8 Q4.6 11.5 8.1 11.5 Q9.8 11.5 10.9 10.4 L9.7 9.3 Q9.1 9.9 8.1 9.9 Q6.3 9.9 6.3 8 Q6.3 6.1 8.1 6.1 Q9.1 6.1 9.7 6.7 Z "
                    + "M11.3 7.2 L12.9 7.2 L12.9 8.8 L11.3 8.8 Z"
            }
        }
    }
}
