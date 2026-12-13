import QtQuick
import qs.common

Text {
    property real size: Theme.textMd
    property bool bold: false
    property int weightValue: bold ? Font.DemiBold : Font.Normal

    color: Theme.label
    font.family: Theme.font
    font.pixelSize: size
    font.weight: weightValue
    font.letterSpacing: size >= 20 ? -0.4 : (size >= 15 ? -0.2 : 0)
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    renderType: Text.QtRendering

    Behavior on color {
        ColorAnimation { duration: Theme.durFast }
    }
}
