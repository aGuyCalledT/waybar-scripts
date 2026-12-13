import QtQuick
import qs.common

// The Control Center menu bar symbol: two stacked toggle switches.
Item {
    id: root
    property color color: Theme.menuBarText
    implicitWidth: 16
    implicitHeight: 14

    Repeater {
        model: 2
        Item {
            required property int index
            width: root.width
            height: 6
            y: index * 8
            Rectangle {
                anchors.fill: parent
                radius: 3
                color: "transparent"
                border.width: 1.3
                border.color: root.color
            }
            Rectangle {
                width: 6
                height: 6
                radius: 3
                x: parent.index === 0 ? parent.width - 6 : 0
                color: root.color
            }
        }
    }
}
