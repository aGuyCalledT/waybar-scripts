import QtQuick
import qs.common
import qs.widgets

// One clickable thing in the menu bar. Shows the macOS 26 pill highlight
// while its popover is open or while pressed.
Item {
    id: root
    property string popupName: ""
    property var screenName: ""
    property string align: "left"          // where the popover anchors
    property bool menu: false              // participates in hover-switching
    property real hPadding: 8
    property var popupData: null
    default property alias content: row.data
    signal clicked(var mouse)

    readonly property bool isOpen: popupName !== "" && ShellState.popup === popupName && ShellState.popupScreen === screenName

    implicitWidth: row.implicitWidth + hPadding * 2
    implicitHeight: Theme.menuBarHeight

    function anchorX() {
        const p = root.mapToItem(null, root.align === "right" ? root.width : 0, 0);
        return p.x;
    }

    function open() {
        ShellState.toggle(root.popupName, root.screenName, root.anchorX(), root.popupData);
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Theme.menuBarHeight - 6
        radius: height / 2
        color: Theme.menuBarPill
        opacity: root.isOpen || area.pressed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 90 } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: mouse => {
            if (root.popupName !== "" && mouse.button === Qt.LeftButton)
                root.open();
        }
        onClicked: mouse => root.clicked(mouse)
        onContainsMouseChanged: {
            if (containsMouse && root.menu && root.popupName !== "")
                ShellState.hoverSwitch(root.popupName, root.screenName, root.anchorX(), root.popupData);
        }
    }
}
