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
                function onPathChanged() {
                    win.show(root.path);
                    probe.measure(root.path);
                }
            }
            // Measure how bright the strip under the menu bar is, so the menu
            // bar can use white or black text like macOS does (first screen).
            Canvas {
                id: probe
                width: 64
                height: 36
                opacity: 0
                enabled: false
                visible: win.modelData === Quickshell.screens[0]
                property string src: ""
                onImageLoaded: requestPaint()
                onPaint: {
                    if (!src || !isImageLoaded(src))
                        return;
                    const ctx = getContext("2d");
                    ctx.drawImage(src, 0, 0, width, height);
                    const px = ctx.getImageData(0, 0, width, 2).data;
                    let lum = 0;
                    for (let i = 0; i < px.length; i += 4)
                        lum += 0.2126 * px[i] + 0.7152 * px[i + 1] + 0.0722 * px[i + 2];
                    lum /= (px.length / 4) * 255;
                    Theme.wallpaperTone = lum < 0.6 ? 1 : 0;
                }
                function measure(p) {
                    if (!visible || !p)
                        return;
                    if (src)
                        unloadImage(src);
                    src = "file://" + p;
                    loadImage(src);
                    if (isImageLoaded(src))
                        requestPaint();
                }
                Component.onCompleted: measure(root.path)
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
