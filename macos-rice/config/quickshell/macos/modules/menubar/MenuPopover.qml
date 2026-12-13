import QtQuick
import qs.common
import qs.widgets

Popover {
    id: root
    property var items: []
    panelWidth: 230
    radius: Theme.radiusMenu

    MenuList {
        width: root.panelWidth - root.padding * 2
        items: root.items
    }
}
