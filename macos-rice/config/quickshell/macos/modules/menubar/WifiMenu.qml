import QtQuick
import qs.common
import qs.widgets
import qs.modules.controlcenter

Popover {
    id: root
    name: "wifi"
    panelWidth: 290
    menuStyle: true
    keyboard: true
    radius: Theme.radiusMenu + 2

    Item {
        width: root.panelWidth - root.padding * 2
        implicitHeight: page.implicitHeight
        WifiPage { id: page; width: parent.width; active: root.open }
    }
}
