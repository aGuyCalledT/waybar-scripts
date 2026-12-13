pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.common

// Desktop picture on every screen. Follows ~/.config/macos-rice/wallpaper/
// current (light/dark pair or your own) and cross-fades on changes.
Scope {
    id: root

    property string path: ""
    function reload() {
        resolve.running = false;
        resolve.running = true;
    }

    Process {
        id: resolve
        command: ["readlink", "-f", Theme.stateDir + "/wallpaper/current"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p !== "")
                    root.path = p;
            }
        }
    }
    Component.onCompleted: reload()
    Connections {
        target: Theme
        function onDarkChanged() { reloadSoon.restart(); }
    }
    Timer {
        id: reloadSoon
        interval: 400
        onTriggered: root.reload()
    }

    IpcHandler {
        target: "wallpaper"
        function reload(): void { root.reload(); }
        function get(): string { return root.path; }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property ShellScreen modelData
            screen: modelData
            color: "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "macos-wallpaper"
            WlrLayershell.layer: WlrLayer.Background
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            // two images, the new one fades in over the old one
            property bool flip: false
            Image {
                id: a
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: win.width * (win.modelData.devicePixelRatio ?? 1)
                asynchronous: true
                cache: false
                opacity: win.flip ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
            }
            Image {
                id: b
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: win.width * (win.modelData.devicePixelRatio ?? 1)
                asynchronous: true
                cache: false
                opacity: win.flip ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && source == win.pending) win.flip = true
            }
            property string pending: ""
            Connections {
                target: root
                function onPathChanged() { win.show(root.path); }
            }
            Component.onCompleted: if (root.path) a.source = "file://" + root.path
            function show(p) {
                const url = "file://" + p;
                if (!win.flip) {
                    if (a.source == url)
                        return;
                    if (a.source == "") {
                        a.source = url;
                        return;
                    }
                    win.pending = url;
                    b.source = url;
                } else {
                    if (b.source == url)
                        return;
                    a.source = url;
                    a.statusChanged.connect(function once() {
                        if (a.status === Image.Ready) {
                            win.flip = false;
                            a.statusChanged.disconnect(once);
                        }
                    });
                }
            }

            // empty-desktop right click: wallpaper / appearance menu
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    ShellState.closeAll();
                }
            }
        }
    }
}
