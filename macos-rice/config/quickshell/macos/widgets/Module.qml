import QtQuick
import qs.common

// A Control Center module: a lighter glass tile.
Rectangle {
    id: root
    property bool hoverable: false
    default property alias content: inner.data
    property real padding: 10

    radius: Theme.radiusTile
    color: hoverable && hover.hovered ? Theme.tileHover : Theme.tile
    border.width: Theme.dark ? 0 : 0.5
    border.color: Qt.rgba(0, 0, 0, 0.06)
    Behavior on color { ColorAnimation { duration: Theme.durFast } }

    HoverHandler { id: hover }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
