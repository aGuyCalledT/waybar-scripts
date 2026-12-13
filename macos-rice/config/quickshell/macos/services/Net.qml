pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.common

// Wi-Fi / Ethernet through NetworkManager (Quickshell.Networking), plus the
// ProtonVPN systemd unit from vpn-network.sh.
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiAvailable: wifiDevice !== null
    readonly property var networks: wifiDevice ? wifiDevice.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    readonly property var active: networks.find(n => n.connected) ?? null
    readonly property bool wired: wiredDevice !== null
    readonly property bool online: wired || active !== null

    readonly property real strength: active?.signalStrength ?? 0
    readonly property string ssid: active?.name ?? ""

    function setWifi(on) {
        Networking.wifiEnabled = on;
    }

    function scan(on) {
        if (root.wifiDevice)
            root.wifiDevice.scannerEnabled = on;
    }

    function isSecure(n) {
        return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe;
    }

    // ── VPN (systemd unit, see vpn-network.sh) ───────────────────────────
    property bool vpnActive: false
    readonly property string vpnService: Config.general.vpnService
    readonly property bool vpnAvailable: vpnService !== "" && vpnCheck.exists

    function toggleVpn() {
        const verb = root.vpnActive ? "stop" : "start";
        // polkit asks for the password through our own agent dialog
        Quickshell.execDetached(["sh", "-c", `systemctl ${verb} ${root.vpnService} || pkexec systemctl ${verb} ${root.vpnService}`]);
        vpnPoll.restart();
    }

    Process {
        id: vpnCheck
        property bool exists: false
        running: root.vpnService !== ""
        command: ["sh", "-c", `systemctl list-unit-files ${Config.general.vpnService} --no-legend | grep -q . && echo yes`]
        stdout: StdioCollector {
            onStreamFinished: vpnCheck.exists = text.trim() === "yes"
        }
    }

    Process {
        id: vpnState
        command: ["systemctl", "is-active", "--quiet", root.vpnService]
        onExited: code => root.vpnActive = code === 0
    }

    Timer {
        id: vpnPoll
        interval: 3000
        repeat: true
        running: root.vpnAvailable
        triggeredOnStart: true
        onTriggered: vpnState.running = true
    }
}
