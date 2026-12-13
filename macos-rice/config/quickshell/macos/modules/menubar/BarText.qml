import QtQuick
import qs.common
import qs.widgets

Label {
    color: Theme.menuBarText
    size: Theme.textMd + 0.5
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    style: Theme.dark ? Text.Normal : Text.Normal
}
