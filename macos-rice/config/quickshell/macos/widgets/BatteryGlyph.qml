import QtQuick
import qs.common

// The macOS battery: rounded outline, proportional fill, nub, bolt when charging.
Item {
    id: root
    property real level: 1.0
    property bool charging: false
    property bool low: false
    property color color: Theme.menuBarText
    implicitWidth: 25
    implicitHeight: 12

    Rectangle {
        id: body
        width: parent.width - 3
        height: parent.height
        radius: 3.5
        color: "transparent"
        border.width: 1
        border.color: Theme.withAlpha(root.color, 0.45)

        Rectangle {
            x: 2
            y: 2
            height: parent.height - 4
            width: Math.max(1.5, (parent.width - 4) * Math.max(0, Math.min(1, root.level)))
            radius: 1.8
            color: root.charging ? Theme.green : (root.low ? Theme.red : root.color)
        }
    }
    Rectangle {
        anchors.left: body.right
        anchors.leftMargin: 1
        anchors.verticalCenter: body.verticalCenter
        width: 1.5
        height: 4
        radius: 1
        color: Theme.withAlpha(root.color, 0.45)
    }
    Icon {
        visible: root.charging
        anchors.centerIn: body
        name: "bolt"
        fill: 1
        size: 12
        color: root.color
        style: Text.Outline
        styleColor: Theme.withAlpha(Theme.menuBarDark ? "black" : "white", 0.4)
    }
}
