import QtQuick
import qs.common
import qs.widgets

// "Wi-Fi Settings…" style footer action
Item {
    id: root
    property string text: ""
    signal clicked
    implicitHeight: 26
    implicitWidth: 200
    HoverArea {
        anchors.fill: parent
        radius: 6
        onClicked: root.clicked()
    }
    Label {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
    }
}
