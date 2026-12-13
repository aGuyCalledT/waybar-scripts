pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking
import qs.common
import qs.services
import qs.widgets

// The Wi-Fi menu (menu bar and Control Center detail).
Column {
    id: root
    property bool showBack: false
    property bool active: true
    signal back

    spacing: 2
    width: parent ? parent.width : 280

    property var joining: null      // network awaiting a password

    onActiveChanged: Net.scan(active)
    Component.onCompleted: Net.scan(active)
    Component.onDestruction: Net.scan(false)

    PageHeader {
        width: parent.width
        title: "Wi-Fi"
        showBack: root.showBack
        checked: Net.wifiEnabled
        visible: Net.wifiAvailable
        onToggled: value => Net.setWifi(value)
        onBack: root.back()
    }

    Separator { width: parent.width - 16; x: 8; visible: Net.wifiAvailable }

    // Ethernet
    ListRow {
        visible: Net.wired
        width: parent.width
        icon: "lan"
        title: "Ethernet"
        subtitle: "Connected"
        active: true
    }

    SectionLabel {
        visible: Net.wifiEnabled && Net.active !== null
        text: "Known Network"
    }

    ListRow {
        visible: Net.wifiEnabled && Net.active !== null
        width: parent.width
        icon: "wifi"
        title: Net.ssid
        active: true
        onClicked: Net.active?.disconnect()
        Icon {
            name: "lock"
            size: 13
            color: Theme.secondaryLabel
            visible: Net.active ? Net.isSecure(Net.active) : false
        }
    }

    SectionLabel {
        visible: Net.wifiEnabled && Net.networks.length > (Net.active ? 1 : 0)
        text: "Other Networks"
    }

    Flickable {
        visible: Net.wifiEnabled
        width: parent.width
        height: Math.min(contentHeight, 290)
        contentHeight: netList.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: netList
            width: parent.width
            Repeater {
                model: Net.networks.filter(n => !n.connected && n.name !== "")
                delegate: Column {
                    id: netRow
                    required property var modelData
                    width: netList.width
                    ListRow {
                        width: parent.width
                        icon: netRow.modelData.signalStrength > 0.66 ? "wifi" : netRow.modelData.signalStrength > 0.33 ? "wifi_2_bar" : "wifi_1_bar"
                        title: netRow.modelData.name
                        busy: netRow.modelData.stateChanging
                        onClicked: {
                            if (netRow.modelData.known || !Net.isSecure(netRow.modelData))
                                netRow.modelData.connect();
                            else
                                root.joining = root.joining === netRow.modelData ? null : netRow.modelData;
                        }
                        Icon {
                            name: "lock"
                            size: 13
                            color: Theme.secondaryLabel
                            visible: Net.isSecure(netRow.modelData)
                        }
                    }
                    // Inline password prompt
                    Row {
                        visible: root.joining === netRow.modelData
                        x: 41
                        spacing: 6
                        height: visible ? 34 : 0
                        MacTextField {
                            id: pw
                            width: netList.width - 41 - joinBtn.width - 16
                            anchors.verticalCenter: parent.verticalCenter
                            placeholder: "Password"
                            password: true
                            onVisibleChanged: if (visible) input.forceActiveFocus()
                            onAccepted: joinBtn.clicked()
                        }
                        MacButton {
                            id: joinBtn
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Join"
                            isDefault: true
                            onClicked: {
                                netRow.modelData.connectWithPsk(pw.text);
                                pw.text = "";
                                root.joining = null;
                            }
                        }
                    }
                }
            }
        }
    }

    // VPN (systemd unit from vpn-network.sh)
    Separator { width: parent.width - 16; x: 8; visible: Net.vpnAvailable }
    Item {
        visible: Net.vpnAvailable
        width: parent.width
        height: 34
        Label {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "VPN · " + Net.vpnService.replace(".service", "")
        }
        MacSwitch {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            checked: Net.vpnActive
            onToggled: Net.toggleVpn()
        }
    }

    Separator { width: parent.width - 16; x: 8 }
    LinkRow {
        width: parent.width
        text: "Wi-Fi Settings…"
        onClicked: {
            ShellState.close();
            Quickshell.execDetached(["sh", "-c", "nm-connection-editor || " + Config.general.terminal + " -e nmtui"]);
        }
    }
}
