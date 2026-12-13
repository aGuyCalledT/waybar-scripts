import QtQuick
import qs.common
import qs.widgets
import qs.modules.controlcenter

Popover {
    id: root
    name: "bluetooth"
    panelWidth: 290
    menuStyle: true
    keyboard: false
    radius: Theme.radiusMenu + 2

    Item {
        width: root.panelWidth - root.padding * 2
        implicitHeight: page.implicitHeight
        BluetoothPage { id: page; width: parent.width }
    }
}
