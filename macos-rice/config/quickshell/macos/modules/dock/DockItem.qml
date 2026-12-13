pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.common
import qs.services
import qs.widgets

// One slot of the Dock (app, minimized window, separator, Trash, Apps).
Item {
    id: root

    required property var dock
    required property var data_
    property real size: 54
    readonly property string kind: data_.kind
    readonly property string appId: data_.appId ?? ""
    readonly property var windows: kind === "app" ? Hypr.windowsOf(appId).concat(Hypr.windowsOf(Apps.entryFor(appId)?.id ?? "").filter(w => !Hypr.windowsOf(appId).includes(w))) : []
    readonly property bool isRunning: windows.length > 0
    readonly property string displayName: kind === "launchpad" ? "Apps" : kind === "trash" ? "Trash" : kind === "window" ? (Hypr.titleOf(data_.toplevel) || Apps.nameFor(Hypr.appIdOf(data_.toplevel))) : Apps.nameFor(appId)
    property bool launching: false
    property bool trashFull: false

    signal showTooltip(Item item, string text)
    signal hideTooltip
    signal openMenu(Item item, var d)

    // every slot is as tall as a fully magnified icon so the Row lines the
    // icons up along their bottom edge, like the real Dock
    height: dock.big
    implicitWidth: size + 4

    // ── Separator ─────────────────────────────────────────────────────
    Rectangle {
        visible: root.kind === "separator"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.dock.base * 0.11
        width: 1
        height: root.dock.base * 0.78
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.18)
    }

    // ── Icon ──────────────────────────────────────────────────────────
    Item {
        id: iconBox
        visible: root.kind !== "separator"
        width: root.size
        height: root.size
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        property real bounce: 0
        transform: Translate { y: -iconBox.bounce }

        AppIcon {
            anchors.fill: parent
            visible: root.kind === "app"
            implicitSize: root.dock.big
            appId: root.appId
        }

        // "Apps" (the macOS 26 launcher): a glossy grid tile
        Rectangle {
            visible: root.kind === "launchpad"
            anchors.fill: parent
            anchors.margins: parent.width * 0.08
            radius: width * 0.225
            gradient: Gradient {
                GradientStop { position: 0; color: "#F4F5F8" }
                GradientStop { position: 1; color: "#C9CDD6" }
            }
            Grid {
                anchors.centerIn: parent
                columns: 3
                spacing: parent.width * 0.07
                Repeater {
                    model: ["#FF5F57", "#FEBC2E", "#28C840", "#0A84FF", "#BF5AF2", "#FF375F", "#40C8E0", "#FF9F0A", "#30D158"]
                    Rectangle {
                        required property string modelData
                        width: iconBox.width * 0.15
                        height: width
                        radius: width * 0.3
                        color: modelData
                    }
                }
            }
        }

        AppIcon {
            anchors.fill: parent
            visible: root.kind === "trash"
            implicitSize: root.dock.big
            iconName: root.trashFull ? "user-trash-full" : "user-trash"
        }

        // minimized window: thumbnail with its app badge
        Loader {
            anchors.fill: parent
            anchors.margins: parent.width * 0.06
            active: root.kind === "window"
            sourceComponent: Item {
                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: Theme.tile
                    clip: true
                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: root.data_.toplevel?.wayland ?? null
                        live: false
                    }
                }
                AppIcon {
                    width: parent.width * 0.42
                    height: width
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: -2
                    appId: Hypr.appIdOf(root.data_.toplevel)
                }
            }
        }

        // pressed darkening
        Rectangle {
            anchors.fill: parent
            radius: width * 0.225
            color: "black"
            opacity: area.pressed ? 0.25 : 0
        }

        SequentialAnimation {
            id: bounceAnim
            loops: 3
            NumberAnimation { target: iconBox; property: "bounce"; to: root.dock.base * 0.42; duration: 300; easing.type: Easing.OutQuad }
            NumberAnimation { target: iconBox; property: "bounce"; to: 0; duration: 300; easing.type: Easing.InQuad }
            onFinished: root.launching = false
        }
    }

    // running indicator
    Rectangle {
        visible: root.isRunning
        width: 4
        height: 4
        radius: 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: iconBox.bottom
        anchors.topMargin: 1
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(0, 0, 0, 0.6)
    }

    onIsRunningChanged: if (isRunning && launching) {
        bounceAnim.loops = 1;
    }

    MouseArea {
        id: area
        visible: root.kind !== "separator"
        anchors.fill: iconBox
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: containsMouse ? root.showTooltip(root, root.displayName) : root.hideTooltip()
        pressAndHoldInterval: 450
        onPressAndHold: root.openMenu(root, root.data_)
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.openMenu(root, root.data_);
                return;
            }
            root.activate(mouse.button === Qt.MiddleButton);
        }
    }

    function activate(newInstance) {
        switch (kind) {
        case "launchpad":
            ShellState.spotlightMode = "apps";
            ShellState.spotlight = true;
            break;
        case "trash":
            Quickshell.execDetached(["sh", "-c", Config.general.fileManager + " trash:///"]);
            break;
        case "window":
            Hypr.restore(data_.toplevel);
            break;
        case "app":
            if (!isRunning || newInstance) {
                Apps.launchId(Apps.entryFor(appId)?.id ?? appId);
                if (!isRunning) {
                    launching = true;
                    bounceAnim.loops = 3;
                    bounceAnim.restart();
                }
                return;
            }
            // like macOS: bring the app forward; if every window is minimized, restore them
            const visible = windows.filter(w => !Hypr.isMinimized(w));
            if (visible.length === 0) {
                for (const w of windows)
                    Hypr.restore(w);
            } else {
                // cycle when the app is already in front
                const front = Hypr.appIdOf(Hypr.active).toLowerCase() === appId.toLowerCase();
                const idx = front ? (visible.indexOf(Hypr.active) + 1) % visible.length : 0;
                Hypr.focusWindow(visible[Math.max(0, idx)]);
            }
            break;
        }
    }

    // Trash state
    Process {
        id: trashCheck
        command: ["sh", "-c", "ls -A \"${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files\" 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.trashFull = text.trim() !== ""
        }
    }
    Timer {
        running: root.kind === "trash"
        interval: 4000
        repeat: true
        triggeredOnStart: true
        onTriggered: trashCheck.running = true
    }
}
