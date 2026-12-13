import QtQuick
import qs.common

// SF-Symbols stand-in: Material Symbols Rounded (variable font).
Text {
    id: root
    property string name: ""
    property real size: 16
    property real fill: 0
    property int weight: 400

    text: root.name
    color: Theme.label
    font.family: Theme.iconFont
    font.pixelSize: Math.round(root.size)
    font.variableAxes: ({ "FILL": root.fill, "wght": root.weight, "opsz": Math.max(20, Math.min(48, root.size)), "GRAD": 0 })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering

    Behavior on color {
        ColorAnimation { duration: Theme.durFast }
    }
}
