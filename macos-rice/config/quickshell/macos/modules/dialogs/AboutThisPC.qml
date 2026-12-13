import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets
import qs.modules.menubar

// About This PC: the compact macOS Sequoia/Tahoe panel.
DialogWindow {
    id: root
    open: ShellState.aboutThisPc
    cardWidth: 300
    cardPadding: 24
    onDismissed: ShellState.aboutThisPc = false
    onOpenChanged: if (open) SysInfo.refresh()

    Column {
        width: parent.width
        spacing: 4

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 128
            height: 128
            radius: 30
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.dark ? "#3A3A3C" : "#FFFFFF" }
                GradientStop { position: 1; color: Theme.dark ? "#1C1C1E" : "#E5E5EA" }
            }
            border.width: 0.5
            border.color: Theme.glassOutline
            LogoGlyph {
                anchors.centerIn: parent
                width: 70
                height: 70
                color: Theme.accent
            }
        }
        Item { width: 1; height: 10 }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: SysInfo.hostname || "Linux PC"
            size: Theme.textXl + 2
            bold: true
            font.family: Theme.fontDisplay
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: SysInfo.os + " · Hyprland " + SysInfo.hyprland
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
        Item { width: 1; height: 14 }

        Repeater {
            model: [
                ["Chip", SysInfo.cpu],
                ["Graphics", SysInfo.gpu],
                ["Memory", SysInfo.memory],
                ["Storage", SysInfo.disk],
                ["Display", SysInfo.resolution],
                ["Kernel", SysInfo.kernel],
                ["Uptime", SysInfo.uptime]
            ].filter(r => r[1])
            Row {
                required property var modelData
                width: parent.width
                spacing: 10
                Label {
                    width: parent.width * 0.33
                    horizontalAlignment: Text.AlignRight
                    text: parent.modelData[0]
                    size: Theme.textSm
                    bold: true
                }
                Label {
                    width: parent.width * 0.67 - 10
                    text: parent.modelData[1]
                    size: Theme.textSm
                    color: Theme.secondaryLabel
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
            }
        }
        Item { width: 1; height: 16 }
        MacButton {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "More Info…"
            onClicked: {
                ShellState.aboutThisPc = false;
                Quickshell.execDetached(["sh", "-c", Config.general.terminal + " --hold sh -c 'fastfetch'"]);
            }
        }
        Item { width: 1; height: 10 }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Made with Quickshell and Hyprland"
            size: 10
            color: Theme.tertiaryLabel
        }
    }
}
