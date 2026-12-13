pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common
import qs.services
import qs.widgets

Column {
    id: root
    property bool showBack: false
    signal back
    spacing: 2
    width: parent ? parent.width : 280

    PageHeader {
        width: parent.width
        title: "Bluetooth"
        showBack: root.showBack
        checked: Bt.enabled
        onToggled: value => Bt.setEnabled(value)
        onBack: root.back()
    }
    Separator { width: parent.width - 16; x: 8 }

    SectionLabel {
        visible: Bt.enabled && Bt.devices.length > 0
        text: "Devices"
    }

    Repeater {
        model: Bt.enabled ? Bt.devices : []
        delegate: ListRow {
            required property var modelData
            width: root.width
            icon: Bt.iconOf(modelData)
            title: modelData.name || modelData.deviceName
            subtitle: modelData.connected ? (modelData.batteryAvailable ? "Connected · " + Math.round(modelData.battery * 100) + "%" : "Connected") : ""
            active: modelData.connected
            busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
            onClicked: Bt.toggleDevice(modelData)
        }
    }

    Label {
        visible: Bt.enabled && Bt.devices.length === 0
        leftPadding: 8
        topPadding: 6
        bottomPadding: 6
        text: "No paired devices"
        color: Theme.secondaryLabel
    }

    Separator { width: parent.width - 16; x: 8 }
    LinkRow {
        width: parent.width
        text: "Bluetooth Settings…"
        onClicked: {
            ShellState.close();
            Quickshell.execDetached(["sh", "-c", "blueman-manager || overskride || " + Config.general.terminal + " -e bluetoothctl"]);
        }
    }
}
