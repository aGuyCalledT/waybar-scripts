import QtQuick
import qs.common
import qs.widgets

// "Wi-Fi ............ (switch)" header used by detail pages and menus.
Item {
    id: root
    property string title: ""
    property bool showSwitch: true
    property bool checked: false
    property bool showBack: false
    signal toggled(bool value)
    signal back

    implicitHeight: 34
    implicitWidth: 260

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Icon {
            visible: root.showBack
            name: "chevron_left"
            size: 20
            color: Theme.secondaryLabel
            anchors.verticalCenter: parent.verticalCenter
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: root.back()
            }
        }
        Label {
            text: root.title
            bold: true
            size: Theme.textMd + 0.5
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MacSwitch {
        visible: root.showSwitch
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        checked: root.checked
        onToggled: value => root.toggled(value)
    }
}
