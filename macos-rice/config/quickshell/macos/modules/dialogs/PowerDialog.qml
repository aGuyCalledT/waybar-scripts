import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

// "Are you sure you want to shut down your computer now?" with the
// 60-second countdown macOS uses. Sleep happens immediately.
DialogWindow {
    id: root

    readonly property string kind: ShellState.powerDialog
    property int remaining: 60
    open: kind !== "" && kind !== "sleep"
    cardWidth: 300
    onDismissed: ShellState.powerDialog = ""

    readonly property var info: ({
        shutdown: { verb: "shut down your computer", button: "Shut Down", auto: "The computer will shut down automatically", icon: "power_settings_new" },
        restart: { verb: "restart your computer", button: "Restart", auto: "The computer will restart automatically", icon: "restart_alt" },
        logout: { verb: "quit all applications and log out", button: "Log Out", auto: "You will be logged out automatically", icon: "logout" }
    })[kind] ?? { verb: "", button: "", auto: "", icon: "power" }

    function run() {
        const k = kind;
        ShellState.powerDialog = "";
        if (k === "shutdown")
            Quickshell.execDetached(["systemctl", "poweroff"]);
        else if (k === "restart")
            Quickshell.execDetached(["systemctl", "reboot"]);
        else if (k === "logout")
            Hypr.dispatch("hl.dsp.exit()");
    }

    onKindChanged: {
        if (kind === "sleep") {
            ShellState.powerDialog = "";
            Quickshell.execDetached(["sh", "-c", "loginctl lock-session; sleep 0.6; systemctl suspend"]);
        }
        remaining = 60;
    }
    Timer {
        running: root.open
        interval: 1000
        repeat: true
        onTriggered: {
            root.remaining--;
            if (root.remaining <= 0)
                root.run();
        }
    }

    Column {
        width: parent.width
        spacing: 12

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 64
            height: 64
            radius: 15
            gradient: Gradient {
                GradientStop { position: 0; color: "#5E5E63" }
                GradientStop { position: 1; color: "#2C2C2E" }
            }
            Icon {
                anchors.centerIn: parent
                name: root.info.icon
                size: 36
                weight: 500
                color: "white"
            }
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Are you sure you want to " + root.info.verb + " now?"
            bold: true
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "If you do nothing, " + root.info.auto.charAt(0).toLowerCase() + root.info.auto.slice(1) + " in " + root.remaining + " seconds."
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
        Item { width: 1; height: 2 }
        Row {
            width: parent.width
            spacing: 8
            MacButton {
                width: (parent.width - 8) / 2
                text: "Cancel"
                onClicked: ShellState.powerDialog = ""
            }
            MacButton {
                width: (parent.width - 8) / 2
                text: root.info.button
                isDefault: true
                onClicked: root.run()
            }
        }
    }
    Item {
        focus: root.open
        Keys.onReturnPressed: root.run()
        Keys.onEscapePressed: ShellState.powerDialog = ""
    }
}
