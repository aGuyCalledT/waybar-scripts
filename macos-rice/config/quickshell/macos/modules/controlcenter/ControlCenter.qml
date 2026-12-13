pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.common
import qs.services
import qs.widgets

// Control Center, macOS 26 layout: connectivity module, Focus, quick
// toggles, Display and Sound sliders, Now Playing, and small controls.
// Modules expand into detail pages (Wi-Fi, Bluetooth, Sound).
Popover {
    id: root
    name: "controlcenter"
    align: "right"
    panelWidth: 344
    radius: Theme.radiusPanel
    material: Theme.glass
    padding: 12
    menuStyle: false
    keyboard: page === "wifi"

    property string page: "main"
    onOpenChanged: if (!open) pageReset.restart()
    Timer {
        id: pageReset
        interval: 300
        onTriggered: root.page = "main"
    }

    readonly property real inner: panelWidth - padding * 2
    readonly property real half: (inner - 10) / 2
    readonly property real quarter: (inner - 30) / 4

    Item {
        width: root.inner
        implicitHeight: root.page === "main" ? main.implicitHeight : detail.implicitHeight

        // ── Main grid ─────────────────────────────────────────────────────
        Column {
            id: main
            width: parent.width
            spacing: 10
            opacity: root.page === "main" ? 1 : 0
            visible: opacity > 0
            x: root.page === "main" ? 0 : -24
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            Behavior on x { NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard } }

            Row {
                spacing: 10

                // Connectivity
                Module {
                    width: root.half
                    height: root.half
                    padding: 10
                    Column {
                        anchors.fill: parent
                        spacing: 0
                        ConnRow {
                            icon: Net.wired && !Net.active ? "lan" : "wifi"
                            title: Net.wired && !Net.active ? "Ethernet" : "Wi-Fi"
                            subtitle: Net.active ? Net.ssid : (Net.wired ? "Connected" : (Net.wifiEnabled ? "Not Connected" : "Off"))
                            active: Net.online && (Net.wifiEnabled || Net.wired)
                            onToggle: Net.setWifi(!Net.wifiEnabled)
                            onOpenPage: root.page = "wifi"
                        }
                        ConnRow {
                            icon: "bluetooth"
                            title: "Bluetooth"
                            subtitle: !Bt.available ? "Unavailable" : (Bt.connected.length > 0 ? Bt.connected[0].name : (Bt.enabled ? "On" : "Off"))
                            active: Bt.enabled
                            onToggle: Bt.setEnabled(!Bt.enabled)
                            onOpenPage: root.page = "bluetooth"
                        }
                        ConnRow {
                            icon: "vpn_lock"
                            title: "VPN"
                            subtitle: !Net.vpnAvailable ? "Not Configured" : (Net.vpnActive ? "Connected" : "Not Connected")
                            active: Net.vpnActive
                            onToggle: if (Net.vpnAvailable) Net.toggleVpn()
                            onOpenPage: root.page = "wifi"
                        }
                        ConnRow {
                            icon: "phone_iphone"
                            title: "Phone"
                            subtitle: !Phone.available ? "KDE Connect not installed" : (Phone.connected ? Phone.devices[0] : "Not Connected")
                            active: Phone.connected
                            onToggle: Phone.connected ? Phone.sendFiles() : Phone.openApp()
                            onOpenPage: Phone.openApp()
                        }
                    }
                }

                Column {
                    spacing: 10

                    // Focus / Do Not Disturb
                    Module {
                        width: root.half
                        height: (root.half - 10) / 2
                        hoverable: true
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9
                            CircleToggle {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "dark_mode"
                                active: Notifs.dnd
                                activeColor: Theme.indigo
                                onClicked: Notifs.setDnd(!Notifs.dnd)
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Label { text: "Focus"; bold: true }
                                Label { text: Notifs.dnd ? "Do Not Disturb" : "Off"; size: Theme.textXs; color: Theme.secondaryLabel }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            z: -1
                            onClicked: Notifs.setDnd(!Notifs.dnd)
                        }
                    }

                    Row {
                        spacing: 10
                        SmallTile {
                            width: root.quarter
                            height: (root.half - 10) / 2
                            icon: "contrast"
                            label: "Dark Mode"
                            active: Theme.dark
                            onClicked: Theme.setDark(!Theme.dark)
                        }
                        SmallTile {
                            width: root.quarter
                            height: (root.half - 10) / 2
                            icon: "nightlight"
                            label: "Night Shift"
                            active: NightShift.enabled
                            activeColor: Theme.orange
                            onClicked: NightShift.toggle()
                        }
                    }
                }
            }

            // Display
            Module {
                visible: Brightness.available
                width: parent.width
                height: 62
                Label { text: "Display"; bold: true; y: 0 }
                MacSlider {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    icon: "light_mode"
                    value: Brightness.value
                    onMoved: v => Brightness.set(v, false)
                }
            }

            // Sound
            Module {
                width: parent.width
                height: 62
                Label { text: "Sound"; bold: true }
                Icon {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: -2
                    name: "airplay"
                    size: 17
                    color: Theme.secondaryLabel
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.page = "sound"
                    }
                }
                MacSlider {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    icon: Audio.volumeIcon(Audio.volume, Audio.muted)
                    value: Audio.muted ? 0 : Audio.volume
                    onMoved: v => Audio.setVolume(v)
                }
            }

            // Now Playing
            Module {
                visible: Media.active
                width: parent.width
                height: 72
                NowPlayingRow {
                    anchors.fill: parent
                }
            }

            // Small controls
            Row {
                spacing: 10
                SmallTile {
                    width: root.quarter
                    height: root.quarter
                    icon: "screenshot_region"
                    label: "Screenshot"
                    onClicked: {
                        ShellState.close();
                        Quickshell.execDetached(["sh", "-c", "sleep 0.35; " + Theme.scripts + "/macos/screenshot.sh area"]);
                    }
                }
                SmallTile {
                    width: root.quarter
                    height: root.quarter
                    icon: "desktop_windows"
                    label: Displays.name
                    active: Displays.enabled
                    onClicked: Displays.toggle()
                }
                SmallTile {
                    width: root.quarter
                    height: root.quarter
                    icon: Battery.profile === PowerProfile.Performance ? "bolt" : Battery.profile === PowerProfile.PowerSaver ? "eco" : "balance"
                    label: Battery.profile === PowerProfile.Performance ? "Performance" : Battery.profile === PowerProfile.PowerSaver ? "Low Power" : "Balanced"
                    active: Battery.profile !== PowerProfile.Balanced
                    activeColor: Battery.profile === PowerProfile.PowerSaver ? Theme.yellow : Theme.red
                    onClicked: Battery.setProfile(Battery.profile === PowerProfile.Balanced ? PowerProfile.Performance : Battery.profile === PowerProfile.Performance ? PowerProfile.PowerSaver : PowerProfile.Balanced)
                }
                SmallTile {
                    width: root.quarter
                    height: root.quarter
                    icon: "coffee"
                    label: "Keep Awake"
                    active: KeepAwake.enabled
                    activeColor: Theme.brown
                    onClicked: KeepAwake.toggle()
                }
            }
        }

        // ── Detail pages ──────────────────────────────────────────────────
        Item {
            id: detail
            width: parent.width
            implicitHeight: loader.item?.implicitHeight ?? 0
            opacity: root.page !== "main" ? 1 : 0
            visible: opacity > 0
            x: root.page !== "main" ? 0 : 24
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
            Behavior on x { NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard } }

            Loader {
                id: loader
                width: parent.width
                active: root.page !== "main"
                sourceComponent: root.page === "wifi" ? wifiPage : root.page === "bluetooth" ? btPage : soundPage
            }
            Component {
                id: wifiPage
                WifiPage { showBack: true; active: root.open; onBack: root.page = "main" }
            }
            Component {
                id: btPage
                BluetoothPage { showBack: true; onBack: root.page = "main" }
            }
            Component {
                id: soundPage
                SoundPage { showBack: true; onBack: root.page = "main" }
            }
        }
    }

    // Wi-Fi / Bluetooth style row inside the connectivity module
    component ConnRow: Item {
        id: conn
        property string icon
        property string title
        property string subtitle
        property bool active
        signal toggle
        signal openPage
        width: parent.width
        height: (root.half - 20) / 4

        CircleToggle {
            id: circle
            anchors.verticalCenter: parent.verticalCenter
            icon: conn.icon
            active: conn.active
            diameter: 28
            onClicked: conn.toggle()
        }
        Column {
            anchors.left: circle.right
            anchors.leftMargin: 7
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: conn.title; bold: true; size: Theme.textSm }
            Label { width: parent.width; text: conn.subtitle; size: Theme.textXs - 0.5; color: Theme.secondaryLabel }
        }
        MouseArea {
            anchors.fill: parent
            anchors.leftMargin: circle.width + 4
            cursorShape: Qt.PointingHandCursor
            onClicked: conn.openPage()
        }
    }

    component SmallTile: Module {
        id: tile
        property string icon
        property string label
        property bool active: false
        property color activeColor: Theme.accent
        signal clicked
        hoverable: true
        padding: 6

        Column {
            anchors.centerIn: parent
            spacing: 4
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 30
                height: 30
                radius: 15
                color: tile.active ? tile.activeColor : Theme.fill
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
                Icon {
                    anchors.centerIn: parent
                    name: tile.icon
                    size: 17
                    fill: tile.active ? 1 : 0
                    color: tile.active ? "white" : Theme.label
                }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                width: tile.width - 8
                horizontalAlignment: Text.AlignHCenter
                text: tile.label
                size: 10
                weightValue: Font.Medium
            }
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -tile.padding
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
    }
}
