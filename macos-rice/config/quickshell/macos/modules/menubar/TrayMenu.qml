pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.widgets

// Renders a StatusNotifier (tray) menu with the native macOS menu look.
Popover {
    id: root
    name: ShellState.popup.startsWith("tray:") ? ShellState.popup : "tray:none"
    panelWidth: 250

    readonly property var trayItem: ShellState.popup.startsWith("tray:") ? ShellState.popupData : null

    QsMenuOpener {
        id: opener
        menu: root.trayItem?.menu ?? null
    }

    Column {
        width: root.panelWidth - root.padding * 2

        // Items without a menu: offer the basics
        MenuList {
            visible: !(root.trayItem?.hasMenu ?? false)
            items: root.trayItem ? [
                { header: true, text: root.trayItem.tooltipTitle || root.trayItem.title || root.trayItem.id },
                { text: "Open", action: () => root.trayItem.activate() },
                { text: "Secondary Action", action: () => root.trayItem.secondaryActivate() }
            ] : []
        }

        Repeater {
            model: opener.children
            delegate: TrayEntry {
                width: parent.width
            }
        }
    }

    component TrayEntry: Column {
        id: entry
        required property QsMenuEntry modelData
        property int depth: 0

        MenuList {
            width: parent.width
            items: [entry.modelData.isSeparator ? { separator: true } : entry.modelData.hasChildren ? { header: true, text: entry.modelData.text.replace(/_/g, "") } : {
                text: entry.modelData.text.replace(/_(?!_)/g, ""),
                enabled: entry.modelData.enabled,
                checked: entry.modelData.buttonType !== QsMenuButtonType.None ? entry.modelData.checkState === Qt.Checked : undefined,
                iconSource: entry.modelData.icon !== "" ? entry.modelData.icon : undefined,
                action: () => entry.modelData.triggered()
            }]
        }

        QsMenuOpener {
            id: sub
            menu: entry.modelData.hasChildren ? entry.modelData : null
        }
        Repeater {
            model: entry.modelData.hasChildren ? sub.children : null
            delegate: MenuList {
                required property QsMenuEntry modelData
                width: entry.width
                items: [modelData.isSeparator ? { separator: true } : {
                    text: "   " + modelData.text.replace(/_(?!_)/g, ""),
                    enabled: modelData.enabled,
                    checked: modelData.buttonType !== QsMenuButtonType.None ? modelData.checkState === Qt.Checked : undefined,
                    action: () => modelData.triggered()
                }]
            }
        }
    }
}
