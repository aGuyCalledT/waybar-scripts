pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.common
import qs.services
import qs.widgets
import qs.modules.controlcenter

// The battery menu: level, power source, Energy Mode, apps using power.
Popover {
    id: root
    name: "battery"
    panelWidth: 270
    radius: Theme.radiusMenu + 2

    Column {
        width: root.panelWidth - root.padding * 2
        spacing: 2

        Item {
            width: parent.width
            height: 34
            Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "Battery"; bold: true; size: Theme.textMd + 0.5 }
            Label { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: Battery.percent + "%"; color: Theme.secondaryLabel }
        }
        Label {
            leftPadding: 8
            text: Battery.full ? "Power Source: Power Adapter · Fully Charged" : Battery.charging ? "Power Source: Power Adapter" : "Power Source: Battery"
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
        Label {
            leftPadding: 8
            bottomPadding: 4
            visible: Battery.timeText !== ""
            text: Battery.timeText
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
        Separator { width: parent.width - 16; x: 8 }
        SectionLabel { text: "Energy Mode" }
        MenuList {
            width: parent.width
            items: [
                { text: "Low Power", checked: Battery.profile === PowerProfile.PowerSaver, keepOpen: true, action: () => Battery.setProfile(PowerProfile.PowerSaver) },
                { text: "Automatic", checked: Battery.profile === PowerProfile.Balanced, keepOpen: true, action: () => Battery.setProfile(PowerProfile.Balanced) },
                { text: "High Power", checked: Battery.profile === PowerProfile.Performance, keepOpen: true, enabled: PowerProfiles.hasPerformanceProfile, action: () => Battery.setProfile(PowerProfile.Performance) },
                { separator: true },
                { text: "Battery Settings…", action: () => Quickshell.execDetached(["sh", "-c", "gnome-power-statistics || " + Config.general.terminal + " -e upower -d"]) }
            ]
        }
    }
}
