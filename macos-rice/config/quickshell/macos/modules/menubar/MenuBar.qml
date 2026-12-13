pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.common
import qs.services
import qs.widgets
import qs.modules.controlcenter
import qs.modules.notifications

// The menu bar, one per display, together with every popover that hangs
// from it on that display.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: perScreen
            required property ShellScreen modelData
            readonly property string screenName: modelData.name
            readonly property var hyprMonitor: Hyprland.monitorFor(modelData)
            readonly property bool isFocusedScreen: Hyprland.focusedMonitor?.name === screenName

            PanelWindow {
                id: bar
                screen: perScreen.modelData
                anchors.top: true
                anchors.left: true
                anchors.right: true
                implicitHeight: Theme.menuBarHeight
                exclusiveZone: Theme.menuBarHeight
                color: "transparent"
                WlrLayershell.namespace: "macos-menubar"
                WlrLayershell.layer: WlrLayer.Top

                BackgroundEffect.blurRegion: Config.menuBar.showBackground ? barRegion : null
                Region {
                    id: barRegion
                    item: barBackground
                }

                // Classic translucent strip (optional) …
                Rectangle {
                    id: barBackground
                    anchors.fill: parent
                    visible: Config.menuBar.showBackground
                    color: Theme.dark ? Qt.rgba(30 / 255, 30 / 255, 32 / 255, 0.45) : Qt.rgba(1, 1, 1, 0.45)
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.dark ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.08)
                    }
                }
                // … or, macOS 26 style, no background: a whisper of shade keeps
                // white text legible on bright wallpapers.
                Rectangle {
                    anchors.fill: parent
                    visible: !Config.menuBar.showBackground
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.menuBarDark ? Qt.rgba(0, 0, 0, 0.22) : Qt.rgba(1, 1, 1, 0.18) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // ── Left: system menu, app name, app menus ────────────────
                Row {
                    id: left
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    spacing: 0

                    BarItem {
                        popupName: "menu:logo"
                        screenName: perScreen.screenName
                        menu: true
                        hPadding: 11
                        LogoGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    BarItem {
                        popupName: "menu:app"
                        screenName: perScreen.screenName
                        menu: true
                        BarText {
                            text: MenuModels.appName
                            weightValue: Font.Bold
                        }
                    }

                    Repeater {
                        model: MenuModels.titles
                        BarItem {
                            id: menuTitle
                            required property string modelData
                            popupName: "menu:" + modelData.toLowerCase()
                            screenName: perScreen.screenName
                            menu: true
                            BarText {
                                text: menuTitle.modelData
                            }
                        }
                    }
                }

                // ── Right: status items, Control Center, clock ────────────
                Row {
                    id: right
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    spacing: 0
                    layoutDirection: Qt.LeftToRight

                    // System tray (StatusNotifier) as monochrome menu extras
                    Repeater {
                        model: SystemTray.items
                        BarItem {
                            id: trayItem
                            required property SystemTrayItem modelData
                            popupName: "tray:" + modelData.id
                            popupData: modelData
                            screenName: perScreen.screenName
                            menu: true
                            hPadding: 6
                            Item {
                                width: 17
                                height: 17
                                anchors.verticalCenter: parent.verticalCenter
                                AppIcon {
                                    id: trayIcon
                                    anchors.fill: parent
                                    implicitSize: 17
                                    iconName: trayItem.modelData.icon
                                    layer.enabled: true
                                    layer.effect: MultiEffect {
                                        brightness: Theme.menuBarDark ? 1.0 : -1.0
                                        saturation: -1.0
                                    }
                                }
                            }
                            onClicked: mouse => {
                                if (mouse.button === Qt.MiddleButton)
                                    modelData.secondaryActivate();
                                else if (mouse.button === Qt.LeftButton && !modelData.onlyMenu && !modelData.hasMenu) {
                                    ShellState.close();
                                    modelData.activate();
                                }
                            }
                        }
                    }

                    // Now Playing
                    BarItem {
                        visible: Config.menuBar.showNowPlaying && Media.active
                        popupName: "nowplaying"
                        screenName: perScreen.screenName
                        hPadding: 7
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: Media.playing ? "graphic_eq" : "music_note"
                            size: 17
                            fill: 1
                            color: Theme.menuBarText
                        }
                    }

                    // Spaces (the Hyprland bit): dots like a page indicator
                    BarItem {
                        id: spaces
                        hPadding: 7
                        onClicked: ShellState.missionControl = true
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Repeater {
                                model: Hypr.workspaces.filter(w => !w.monitor || w.monitor.name === perScreen.screenName)
                                Rectangle {
                                    required property var modelData
                                    readonly property bool current: perScreen.hyprMonitor?.activeWorkspace?.id === modelData.id
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: current ? 16 : 6
                                    height: 6
                                    radius: 3
                                    color: Theme.menuBarText
                                    opacity: current ? 0.95 : (modelData.toplevels.values.length > 0 ? 0.55 : 0.3)
                                    Behavior on width { NumberAnimation { duration: Theme.durMed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard } }
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        onClicked: Hypr.focusWorkspace(parent.modelData.id)
                                    }
                                }
                            }
                        }
                    }

                    // Input source ("DE" / "US")
                    BarItem {
                        visible: Config.menuBar.showInputSource && KbLayout.multiple
                        popupName: "input"
                        screenName: perScreen.screenName
                        hPadding: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: inputText.implicitWidth + 8
                            height: 17
                            radius: 4
                            color: "transparent"
                            border.width: 1.2
                            border.color: Theme.menuBarText
                            Label {
                                id: inputText
                                anchors.centerIn: parent
                                text: KbLayout.short
                                size: 10.5
                                weightValue: Font.Bold
                                color: Theme.menuBarText
                            }
                        }
                    }

                    // VPN
                    BarItem {
                        visible: Net.vpnActive
                        popupName: "wifi"
                        screenName: perScreen.screenName
                        hPadding: 5
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpnText.implicitWidth + 8
                            height: 16
                            radius: 4
                            color: Theme.menuBarText
                            Label {
                                id: vpnText
                                anchors.centerIn: parent
                                text: "VPN"
                                size: 9.5
                                weightValue: Font.Black
                                color: Theme.menuBarDark ? "black" : "white"
                            }
                        }
                    }

                    // Bluetooth
                    BarItem {
                        visible: Bt.available && Bt.enabled
                        popupName: "bluetooth"
                        screenName: perScreen.screenName
                        hPadding: 6
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: Bt.connected.length > 0 ? "bluetooth_connected" : "bluetooth"
                            size: 17
                            color: Theme.menuBarText
                        }
                    }

                    // Wi-Fi / Ethernet
                    BarItem {
                        visible: Net.wifiAvailable || Net.wired
                        popupName: "wifi"
                        screenName: perScreen.screenName
                        hPadding: 7
                        WifiGlyph {
                            visible: !Net.wired || Net.active !== null
                            anchors.verticalCenter: parent.verticalCenter
                            strength: Net.strength
                            connected: Net.active !== null && Net.wifiEnabled
                        }
                        Icon {
                            visible: Net.wired && Net.active === null
                            anchors.verticalCenter: parent.verticalCenter
                            name: "lan"
                            size: 17
                            color: Theme.menuBarText
                        }
                    }

                    // Battery
                    BarItem {
                        visible: Battery.available
                        popupName: "battery"
                        screenName: perScreen.screenName
                        hPadding: 7
                        BarText {
                            visible: Config.menuBar.showBatteryPercentage
                            text: Battery.percent + "%"
                            size: Theme.textSm + 0.5
                        }
                        BatteryGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                            level: Battery.level
                            charging: Battery.charging || Battery.full
                            low: Battery.low
                        }
                    }

                    // Spotlight
                    BarItem {
                        hPadding: 7
                        onClicked: ShellState.spotlight = !ShellState.spotlight
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "search"
                            size: 18
                            weight: 500
                            color: Theme.menuBarText
                        }
                    }

                    // Control Center
                    BarItem {
                        popupName: "controlcenter"
                        screenName: perScreen.screenName
                        align: "right"
                        hPadding: 8
                        ControlCenterGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // Clock → Notification Center
                    BarItem {
                        popupName: "notifications"
                        screenName: perScreen.screenName
                        align: "right"
                        hPadding: 8
                        Icon {
                            visible: Notifs.dnd
                            anchors.verticalCenter: parent.verticalCenter
                            name: "dark_mode"
                            fill: 1
                            size: 14
                            color: Theme.menuBarText
                        }
                        BarText {
                            text: Time.menuBarText
                            font.features: ({ "tnum": 1 })
                        }
                    }
                }
            }

            // ── Popovers on this display ──────────────────────────────────
            MenuPopover { name: "menu:logo"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.logo; panelWidth: 250 }
            MenuPopover { name: "menu:app"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.app; panelWidth: 240 }
            MenuPopover { name: "menu:file"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.file }
            MenuPopover { name: "menu:edit"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.edit; panelWidth: 250 }
            MenuPopover { name: "menu:view"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.view }
            MenuPopover { name: "menu:go"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.go }
            MenuPopover { name: "menu:window"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.window; panelWidth: 260 }
            MenuPopover { name: "menu:help"; screen: perScreen.modelData; barWindow: bar; items: MenuModels.help }

            TrayMenu { screen: perScreen.modelData; barWindow: bar }
            WifiMenu { screen: perScreen.modelData; barWindow: bar }
            BluetoothMenu { screen: perScreen.modelData; barWindow: bar }
            BatteryMenu { screen: perScreen.modelData; barWindow: bar }
            InputMenu { screen: perScreen.modelData; barWindow: bar }
            NowPlayingMenu { screen: perScreen.modelData; barWindow: bar }
            ControlCenter { screen: perScreen.modelData; barWindow: bar }
            NotificationCenter { screen: perScreen.modelData; barWindow: bar }
        }
    }
}
