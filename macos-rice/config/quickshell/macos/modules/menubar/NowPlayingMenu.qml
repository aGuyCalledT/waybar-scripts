import QtQuick
import qs.common
import qs.services
import qs.widgets

Popover {
    id: root
    name: "nowplaying"
    panelWidth: 320
    radius: Theme.radiusPanel - 4
    material: Theme.glass
    padding: 12
    menuStyle: false

    NowPlayingRow {
        width: root.panelWidth - root.padding * 2
        height: 56
        implicitHeight: 56
    }
}
