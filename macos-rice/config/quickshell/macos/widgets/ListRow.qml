import QtQuick
import qs.common

// A row in Wi-Fi / Bluetooth / Sound lists: leading round symbol, title,
// subtitle, optional trailing content.
Item {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool busy: false
    property color activeColor: Theme.accent
    default property alias trailing: trailingBox.data
    signal clicked

    implicitHeight: subtitle !== "" ? 40 : 34
    implicitWidth: 260

    HoverArea {
        anchors.fill: parent
        radius: 8
        onClicked: root.clicked()
    }

    Rectangle {
        id: circle
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        radius: 13
        color: root.active ? root.activeColor : Theme.fill
        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 15
            fill: root.active ? 1 : 0
            color: root.active ? "white" : Theme.label
        }
        RotationAnimator on rotation {
            running: root.busy
            from: 0
            to: 360
            duration: 1000
            loops: Animation.Infinite
        }
    }

    Column {
        anchors.left: circle.right
        anchors.leftMargin: 9
        anchors.right: trailingBox.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Label {
            width: parent.width
            text: root.title
        }
        Label {
            width: parent.width
            visible: root.subtitle !== ""
            text: root.subtitle
            size: Theme.textXs
            color: Theme.secondaryLabel
        }
    }

    Item {
        id: trailingBox
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
