pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.widgets

// Keyboard shortcuts overview (Help ▸ Keyboard Shortcuts, ⌘/).
DialogWindow {
    id: root
    open: ShellState.shortcuts
    cardWidth: 760
    cardPadding: 26
    onDismissed: ShellState.shortcuts = false

    readonly property var groups: [
        { title: "System", rows: [
            ["⌘ Space", "Spotlight"], ["⌘ Tab", "Switch apps"], ["⌃⌘ ↑ / F3", "Mission Control"],
            ["⌘ N", "Notification Center"], ["⌘ A", "Control Center"], ["⌥⌘ ⎋", "Force Quit"],
            ["⌃⌘ Q / ⌘ L", "Lock Screen"], ["⌥⌃⌘ A", "Toggle Dark Mode"], ["⌘ /", "This overview"], ["⌃⌥ Space", "Next input source"]
        ] },
        { title: "Windows", rows: [
            ["⌘ Q", "Quit app"], ["⌘ W", "Close window"], ["⌘ M", "Minimize"], ["⌘ H", "Hide app"],
            ["⌥⌘ H", "Hide others"], ["⌘ F", "Maximize"], ["⌃⌘ F", "Full screen"], ["⌘ T", "Float / tile"],
            ["⌘ ← → ↑ ↓", "Focus window"], ["⇧⌘ ← → ↑ ↓", "Move window"]
        ] },
        { title: "Spaces & Screenshots", rows: [
            ["⌘ 1 … 0", "Go to desktop"], ["⌃⌘ 1 … 0", "Move window to desktop"], ["⌃⌘ ← →", "Previous / next desktop"],
            ["3-finger swipe", "Switch desktop"], ["⇧⌘ 3", "Screenshot"], ["⇧⌘ 4", "Screenshot area"],
            ["⇧⌘ 5", "Screenshot window"], ["⇧⌘ 6", "Area → editor"], ["⌘ ⏎", "Terminal"], ["⌘ E", "Files"]
        ] }
    ]

    Column {
        width: parent.width
        spacing: 16
        Label {
            text: "Keyboard Shortcuts"
            bold: true
            size: Theme.textXl
            font.family: Theme.fontDisplay
        }
        Row {
            width: parent.width
            spacing: 24
            Repeater {
                model: root.groups
                Column {
                    id: group
                    required property var modelData
                    width: (parent.width - 48) / 3
                    spacing: 5
                    Label {
                        text: group.modelData.title
                        bold: true
                        size: Theme.textSm
                        color: Theme.secondaryLabel
                    }
                    Repeater {
                        model: group.modelData.rows
                        Item {
                            required property var modelData
                            width: group.width
                            height: 22
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: parent.modelData[1]
                                size: Theme.textSm
                            }
                            Rectangle {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: 20
                                width: k.implicitWidth + 12
                                radius: 5
                                color: Theme.fill
                                Label {
                                    id: k
                                    anchors.centerIn: parent
                                    text: parent.parent.modelData[0]
                                    size: Theme.textXs
                                    bold: true
                                    color: Theme.secondaryLabel
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
