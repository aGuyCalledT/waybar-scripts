pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

// Force Quit Applications (⌥⌘⎋)
DialogWindow {
    id: root
    open: ShellState.forceQuit
    cardWidth: 380
    onDismissed: ShellState.forceQuit = false
    property int current: 0
    readonly property var apps: Hypr.runningApps.slice().sort((a, b) => Apps.nameFor(a).localeCompare(Apps.nameFor(b)))

    function forceQuit() {
        const id = apps[current];
        if (!id)
            return;
        for (const w of Hypr.windowsOf(id))
            Hypr.killWindow(w);
    }

    Column {
        width: parent.width
        spacing: 10

        Label {
            text: "Force Quit Applications"
            bold: true
            size: Theme.textLg
        }
        Label {
            width: parent.width
            wrapMode: Text.Wrap
            text: "If an app doesn’t respond for a while, select its name and click Force Quit."
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
        Rectangle {
            width: parent.width
            height: 220
            radius: 10
            color: Theme.dark ? Qt.rgba(0, 0, 0, 0.25) : Qt.rgba(1, 1, 1, 0.8)
            border.width: 0.5
            border.color: Theme.separator
            clip: true
            ListView {
                anchors.fill: parent
                anchors.margins: 4
                model: root.apps
                currentIndex: root.current
                delegate: Rectangle {
                    id: row
                    required property string modelData
                    required property int index
                    width: ListView.view.width
                    height: 30
                    radius: 6
                    color: index === root.current ? Theme.accent : "transparent"
                    AppIcon {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        height: 20
                        appId: row.modelData
                    }
                    Label {
                        x: 36
                        anchors.verticalCenter: parent.verticalCenter
                        text: Apps.nameFor(row.modelData)
                        color: row.index === root.current ? "white" : Theme.label
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.current = row.index
                        onDoubleClicked: root.forceQuit()
                    }
                }
            }
        }
        Item {
            width: parent.width
            height: 28
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "You can open this window by pressing ⌥⌘⎋."
                size: Theme.textXs
                color: Theme.tertiaryLabel
            }
            MacButton {
                anchors.right: parent.right
                text: "Force Quit"
                isDefault: true
                enabled: root.apps.length > 0
                onClicked: root.forceQuit()
            }
        }
    }
    Item {
        focus: root.open
        Keys.onUpPressed: root.current = Math.max(0, root.current - 1)
        Keys.onDownPressed: root.current = Math.min(root.apps.length - 1, root.current + 1)
        Keys.onReturnPressed: root.forceQuit()
        Keys.onEscapePressed: ShellState.forceQuit = false
    }
}
