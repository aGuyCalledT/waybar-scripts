import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.common
import qs.services
import qs.widgets

// Authentication prompt ("… wants to make changes. Enter your password to
// allow this.") — this shell is the polkit agent, no extra daemon needed.
DialogWindow {
    id: root

    readonly property var flow: agent.flow
    property bool shaking: false
    open: agent.isActive && flow !== null
    cardWidth: 300
    dim: true
    onDismissed: flow?.cancelAuthenticationRequest()

    PolkitAgent {
        id: agent
    }

    Connections {
        target: root.flow
        function onFailedChanged() {
            if (root.flow?.failed) {
                pwd.text = "";
                shake.restart();
            }
        }
    }
    onOpenChanged: if (open) {
        pwd.text = "";
        pwd.input.forceActiveFocus();
    }

    function submit() {
        if (root.flow && root.flow.isResponseRequired)
            root.flow.submit(pwd.text);
    }

    Column {
        id: col
        width: parent.width
        spacing: 10

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 64
            height: 64
            radius: 15
            gradient: Gradient {
                GradientStop { position: 0; color: "#8E8E93" }
                GradientStop { position: 1; color: "#48484A" }
            }
            Icon {
                anchors.centerIn: parent
                name: "lock"
                fill: 1
                size: 34
                color: "white"
            }
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Authentication Required"
            bold: true
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: (root.flow?.message ?? "") + "\nEnter your password to allow this."
            size: Theme.textSm
            color: Theme.secondaryLabel
        }
        MacTextField {
            id: pwd
            width: parent.width
            placeholder: root.flow?.inputPrompt?.replace(/:\s*$/, "") || "Password"
            password: !(root.flow?.responseVisible ?? false)
            onAccepted: root.submit()
            transform: Translate { id: shakeX }
            SequentialAnimation {
                id: shake
                loops: 3
                NumberAnimation { target: shakeX; property: "x"; to: -10; duration: 45 }
                NumberAnimation { target: shakeX; property: "x"; to: 10; duration: 90 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 45 }
            }
        }
        Label {
            visible: text !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: root.flow?.supplementaryMessage ?? ""
            size: Theme.textXs
            color: root.flow?.supplementaryIsError ? Theme.red : Theme.secondaryLabel
        }
        Row {
            width: parent.width
            spacing: 8
            MacButton {
                width: (parent.width - 8) / 2
                text: "Cancel"
                onClicked: root.flow?.cancelAuthenticationRequest()
            }
            MacButton {
                width: (parent.width - 8) / 2
                text: "OK"
                isDefault: true
                enabled: pwd.text.length > 0
                onClicked: root.submit()
            }
        }
    }
}
