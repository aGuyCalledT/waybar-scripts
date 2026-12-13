import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services

// App icon by window class / desktop id, or an explicit icon name/path.
IconImage {
    id: root
    property string appId: ""
    property string iconName: ""
    implicitSize: 32
    source: root.iconName !== "" ? Apps.icon(root.iconName) : Apps.iconFor(root.appId)
    asynchronous: true
    mipmap: true
}
