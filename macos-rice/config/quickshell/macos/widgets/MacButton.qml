import QtQuick
import qs.common

// NSButton: "push" style; isDefault makes it the blue default button.
Item {
    id: root
    property string text: ""
    property bool isDefault: false
    property bool destructive: false
    property bool enabled: true
    signal clicked

    implicitWidth: Math.max(72, label.implicitWidth + 28)
    implicitHeight: 28
    opacity: enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.isDefault ? (root.destructive ? Theme.red : Theme.accent) : (Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.07))
        border.width: root.isDefault || Theme.dark ? 0 : 0.5
        border.color: Qt.rgba(0, 0, 0, 0.12)

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "black"
            opacity: area.pressed ? 0.15 : 0
        }
    }

    Label {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.isDefault ? "white" : Theme.label
        weightValue: Font.Medium
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
