// macos-rice · SDDM login screen in the style of macOS:
// frosted wallpaper, date and big clock at the top, the user's picture and
// name, a glass "Enter Password" pill, and Sleep / Restart / Shut Down.
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "black"

    readonly property string fontFamily: config.font || "Inter"
    readonly property color accent: config.accent || "#0A84FF"
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool failed: false

    // user model helpers
    function userData(role) {
        const idx = userModel.index(root.userIndex, 0);
        return userModel.data(idx, role);
    }
    readonly property string userName: userData(Qt.UserRole + 1) ?? ""
    readonly property string realName: userData(Qt.UserRole + 2) || userName
    readonly property string userIcon: userData(Qt.UserRole + 4) ?? ""

    Connections {
        target: sddm
        function onLoginFailed() {
            root.failed = true;
            password.text = "";
            shake.restart();
            password.forceActiveFocus();
        }
    }

    Image {
        id: wall
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 0.9
        blurMax: 64
        brightness: -0.08
        saturation: 0.15
    }

    // ── date + clock ─────────────────────────────────────────────────
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.08
        spacing: -6
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.rgba(1, 1, 1, 0.85)
            font.family: root.fontFamily
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.rgba(1, 1, 1, 0.9)
            font.family: root.fontFamily
            font.pixelSize: 118
            font.weight: Font.Bold
        }
        Timer {
            interval: 1000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                const now = new Date();
                date.text = Qt.formatDate(now, "dddd d MMMM");
                clock.text = Qt.formatTime(now, config.use24Hour === "false" ? "h:mm" : "HH:mm");
            }
        }
    }

    // ── user + password ──────────────────────────────────────────────
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.66
        spacing: 12

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 96
            height: 96
            Rectangle {
                id: avatarBg
                anchors.fill: parent
                radius: 48
                gradient: Gradient {
                    GradientStop { position: 0; color: "#A1A1A6" }
                    GradientStop { position: 1; color: "#6E6E73" }
                }
                Text {
                    anchors.centerIn: parent
                    text: root.realName.charAt(0).toUpperCase()
                    color: "white"
                    font.family: root.fontFamily
                    font.pixelSize: 42
                    font.weight: Font.DemiBold
                    visible: avatarImg.status !== Image.Ready
                }
            }
            Image {
                id: avatarImg
                anchors.fill: parent
                source: root.userIcon
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: avatarImg
                maskEnabled: true
                maskSource: avatarMask
                visible: avatarImg.status === Image.Ready
            }
            Item {
                id: avatarMask
                anchors.fill: parent
                layer.enabled: true
                visible: false
                Rectangle { anchors.fill: parent; radius: width / 2 }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.realName
            color: "white"
            font.family: root.fontFamily
            font.pixelSize: 17
            font.weight: Font.DemiBold
            MouseArea {
                anchors.fill: parent
                enabled: userModel.count > 1
                cursorShape: Qt.PointingHandCursor
                onClicked: root.userIndex = (root.userIndex + 1) % userModel.count
            }
        }

        Rectangle {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            width: 220
            height: 32
            radius: 16
            color: Qt.rgba(1, 1, 1, 0.18)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.28)
            transform: Translate { id: shakeX }

            TextInput {
                id: password
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 34
                verticalAlignment: TextInput.AlignVCenter
                color: "white"
                echoMode: TextInput.Password
                passwordCharacter: "●"
                font.family: root.fontFamily
                font.pixelSize: 14
                focus: true
                clip: true
                onTextChanged: root.failed = false
                onAccepted: sddm.login(root.userName, text, root.sessionIndex)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: password.text.length === 0
                    text: "Enter Password"
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font: password.font
                }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                radius: 12
                visible: password.text.length > 0
                color: Qt.rgba(1, 1, 1, 0.3)
                Text {
                    anchors.centerIn: parent
                    text: "→"
                    color: "white"
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: sddm.login(root.userName, password.text, root.sessionIndex)
                }
            }
            SequentialAnimation {
                id: shake
                loops: 3
                NumberAnimation { target: shakeX; property: "x"; to: -12; duration: 45 }
                NumberAnimation { target: shakeX; property: "x"; to: 12; duration: 90 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 45 }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.failed ? "Incorrect password" : (keyboard.capsLock ? "Caps Lock is on" : "")
            color: Qt.rgba(1, 1, 1, root.failed ? 0.9 : 0.55)
            font.family: root.fontFamily
            font.pixelSize: 12
        }
    }

    // ── session (top left) ───────────────────────────────────────────
    Text {
        x: 24
        y: 18
        text: (sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.UserRole + 4) || "Session") + "  ▾"
        color: Qt.rgba(1, 1, 1, 0.8)
        font.family: root.fontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount()
        }
    }

    // ── Sleep / Restart / Shut Down ──────────────────────────────────
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 48
        spacing: 46
        Repeater {
            model: [
                { label: "Sleep", glyph: "☾", ok: sddm.canSuspend, act: () => sddm.suspend() },
                { label: "Restart", glyph: "↻", ok: sddm.canReboot, act: () => sddm.reboot() },
                { label: "Shut Down", glyph: "⏻", ok: sddm.canPowerOff, act: () => sddm.powerOff() }
            ]
            Column {
                required property var modelData
                visible: modelData.ok
                spacing: 8
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 46
                    height: 46
                    radius: 23
                    color: area.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.16)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.22)
                    Text {
                        anchors.centerIn: parent
                        text: parent.parent.modelData.glyph
                        color: "white"
                        font.pixelSize: 20
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.parent.modelData.act()
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: parent.modelData.label
                    color: Qt.rgba(1, 1, 1, 0.75)
                    font.family: root.fontFamily
                    font.pixelSize: 12
                }
            }
        }
    }
}
