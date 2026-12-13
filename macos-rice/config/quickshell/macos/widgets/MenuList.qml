pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common

// A macOS menu: rows of text + shortcut, rounded accent highlight,
// separators and section headers. Items are plain JS objects:
//   { text, shortcut, icon, iconSource, enabled, checked, separator, header, action, keepOpen }
Column {
    id: root
    property var items: []
    property real minWidth: 220
    readonly property bool hasChecks: items.some(i => i && i.checked !== undefined)
    readonly property bool hasIcons: items.some(i => i && (i.icon || i.iconSource))
    signal triggered

    width: parent ? parent.width : minWidth
    spacing: 0

    Repeater {
        model: root.items

        delegate: Item {
            id: row
            required property var modelData
            readonly property bool isSep: modelData.separator === true
            readonly property bool isHeader: modelData.header === true
            readonly property bool enabled: !isSep && !isHeader && modelData.enabled !== false
            width: root.width
            height: isSep ? 11 : (isHeader ? 22 : 24)

            Rectangle {
                visible: row.isSep
                anchors.verticalCenter: parent.verticalCenter
                x: 9
                width: parent.width - 18
                height: 1
                color: Theme.separator
            }

            Rectangle {
                id: hl
                anchors.fill: parent
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                radius: 6
                visible: !row.isSep && !row.isHeader
                color: area.containsMouse && row.enabled ? Theme.selection : "transparent"
            }

            Text {
                id: check
                visible: root.hasChecks && !row.isSep
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.checked ? "✓" : ""
                color: area.containsMouse && row.enabled ? "white" : Theme.label
                font.family: Theme.font
                font.pixelSize: Theme.textMd
                font.weight: Font.DemiBold
            }

            Loader {
                id: iconLoader
                active: root.hasIcons && !row.isSep && !row.isHeader
                x: root.hasChecks ? 24 : 9
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                sourceComponent: row.modelData.iconSource ? imgIcon : symIcon
                Component {
                    id: symIcon
                    Icon {
                        name: row.modelData.icon ?? ""
                        size: 15
                        color: area.containsMouse && row.enabled ? "white" : (row.enabled ? Theme.label : Theme.tertiaryLabel)
                    }
                }
                Component {
                    id: imgIcon
                    AppIcon {
                        iconName: row.modelData.iconSource ?? ""
                        implicitSize: 16
                    }
                }
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: (root.hasChecks ? 24 : 9) + (root.hasIcons ? 22 : 0)
                width: parent.width - x - shortcut.implicitWidth - 18
                text: row.modelData.text ?? ""
                size: row.isHeader ? Theme.textSm : Theme.textMd
                bold: row.isHeader
                color: row.isHeader ? Theme.secondaryLabel : (area.containsMouse && row.enabled ? "white" : (row.enabled ? Theme.label : Theme.tertiaryLabel))
                visible: !row.isSep
            }

            Label {
                id: shortcut
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 10
                text: row.modelData.shortcut ?? ""
                visible: !row.isSep && text !== ""
                color: area.containsMouse && row.enabled ? Qt.rgba(1, 1, 1, 0.8) : Theme.tertiaryLabel
                font.letterSpacing: 1
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                enabled: row.enabled
                onClicked: {
                    const keep = row.modelData.keepOpen === true;
                    if (!keep)
                        ShellState.close();
                    if (row.modelData.action)
                        row.modelData.action();
                    root.triggered();
                }
            }
        }
    }
}
