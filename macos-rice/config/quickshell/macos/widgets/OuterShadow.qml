import QtQuick
import QtQuick.Effects
import qs.common

// A soft drop shadow that is only drawn *outside* its rounded rectangle,
// so it never darkens the translucent glass on top of it.
Item {
    id: root
    property real radius: Theme.radiusPanel
    property real blur: 36
    property real offsetY: 10
    property color color: Theme.shadow
    readonly property real pad: blur + Math.abs(offsetY) + 4

    Item {
        id: source
        x: -root.pad
        y: -root.pad
        width: root.width + root.pad * 2
        height: root.height + root.pad * 2
        visible: false
        layer.enabled: true

        Rectangle {
            x: root.pad
            y: root.pad
            width: root.width
            height: root.height
            radius: root.radius
            color: "black"
        }
    }

    MultiEffect {
        x: source.x
        y: source.y
        width: source.width
        height: source.height
        source: source
        autoPaddingEnabled: false
        shadowEnabled: true
        shadowColor: root.color
        shadowBlur: 1.0
        blurMax: Math.round(root.blur)
        shadowVerticalOffset: root.offsetY
        shadowHorizontalOffset: 0
        maskEnabled: true
        maskInverted: true
        maskSource: source
        maskThresholdMin: 0.4
        maskSpreadAtMin: 0.2
    }
}
