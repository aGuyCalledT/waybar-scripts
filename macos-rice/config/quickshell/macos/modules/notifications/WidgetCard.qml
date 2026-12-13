import QtQuick
import Quickshell
import qs.common
import qs.widgets

// A Notification Center widget: rounded glass square with a small caption.
Item {
    id: root
    default property alias content: body.data
    property alias background: bg.data
    property real padding: 14
    property Region blur: Region { item: root; radius: Theme.radiusNotification }
    implicitHeight: (body.children.length > 0 ? body.children[0].implicitHeight : 0) + padding * 2

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radiusNotification
        color: Theme.glass
        shadow: false
    }
    Item {
        id: bg
        anchors.fill: parent
    }
    Item {
        id: body
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
