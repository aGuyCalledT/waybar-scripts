pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services
import qs.widgets

// Spotlight (macOS 26 style): a floating glass search field in the upper
// third of the screen, results grouped by kind, and mode buttons for Apps,
// Files, Actions and Clipboard (⌘1–⌘4). Also does maths, web search and
// "> command" to run something in the terminal.
PanelWindow {
    id: root

    readonly property bool open: ShellState.spotlight
    readonly property string mode: ShellState.spotlightMode
    property string query: ""
    property int current: 0
    property var fileResults: []
    property var clipResults: []

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: open || panel.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "macos-spotlight"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    BackgroundEffect.blurRegion: Region {
        Region { item: field; radius: field.radius }
        Region { item: results.visible ? results : null; radius: Theme.radiusSpotlight }
        Region { item: modeBar; radius: modeBar.height / 2 }
    }

    onOpenChanged: {
        if (open) {
            query = "";
            input.text = "";
            current = 0;
            input.forceActiveFocus();
            if (mode === "clipboard")
                clipList.running = true;
        }
    }
    onModeChanged: {
        current = 0;
        if (mode === "clipboard")
            clipList.running = true;
        if (mode === "files")
            fileSearch.restartSearch();
    }

    // click outside closes
    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.spotlight = false
    }

    // ── Results model ─────────────────────────────────────────────────
    function calc(q) {
        const expr = q.replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, ".").replace(/\^/g, "**");
        if (!/^[\d\s+\-*/().%*eE]+$/.test(expr) || !/\d/.test(expr) || !/[+\-*/%^(]/.test(q))
            return null;
        try {
            const v = Function('"use strict"; return (' + expr + ")")();
            if (typeof v !== "number" || !isFinite(v))
                return null;
            return Math.round(v * 1e10) / 1e10;
        } catch (e) {
            return null;
        }
    }

    readonly property var sections: {
        const q = query.trim();
        const out = [];
        const add = (title, rows) => { if (rows.length) out.push({ title, rows }); };

        if (mode === "clipboard") {
            add("Clipboard", clipResults.filter(c => !q || c.text.toLowerCase().includes(q.toLowerCase())).slice(0, 40).map(c => ({
                kind: "clip", title: c.text, subtitle: "", icon: c.text.startsWith("[[") ? "image" : "content_paste", run: () => Quickshell.execDetached(["sh", "-c", "cliphist decode " + c.id + " | wl-copy"])
            })));
            return out;
        }
        if (mode === "apps") {
            const apps = q ? Apps.search(q, 60) : Apps.all.slice().filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name));
            add("Applications", apps.map(e => ({ kind: "app", title: e.name, subtitle: e.genericName ?? "", entry: e, run: () => Apps.launch(e) })));
            return out;
        }
        if (mode === "files") {
            add("Files", fileResults.map(f => ({ kind: "file", title: f.split("/").pop(), subtitle: f.replace(Theme.home, "~"), path: f, run: () => Quickshell.execDetached(["xdg-open", f]) })));
            return out;
        }
        if (mode === "actions") {
            const acts = q ? Actions.search(q, 30) : Actions.list;
            add("Actions", acts.map(a => ({ kind: "action", title: a.name, subtitle: "", icon: a.icon, run: a.run })));
            return out;
        }

        // "all"
        if (!q) {
            add("Recents", Apps.frequent(8).map(e => ({ kind: "app", title: e.name, subtitle: e.genericName ?? "", entry: e, run: () => Apps.launch(e) })));
            return out;
        }
        if (q.startsWith(">")) {
            const cmd = q.slice(1).trim();
            add("Run", [{ kind: "action", title: cmd ? "Run “" + cmd + "” in Terminal" : "Type a command…", subtitle: "", icon: "terminal", run: () => cmd && Quickshell.execDetached([Config.general.terminal, "--hold", "sh", "-c", cmd]) }]);
            return out;
        }
        const v = calc(q);
        if (v !== null)
            add("Calculator", [{ kind: "calc", title: String(v), subtitle: q + " =", icon: "calculate", run: () => Quickshell.execDetached(["wl-copy", String(v)]) }]);
        add("Applications", Apps.search(q, 6).map(e => ({ kind: "app", title: e.name, subtitle: e.genericName ?? "", entry: e, run: () => Apps.launch(e) })));
        add("Actions", Actions.search(q, 4).map(a => ({ kind: "action", title: a.name, subtitle: "", icon: a.icon, run: a.run })));
        add("Files", fileResults.slice(0, 5).map(f => ({ kind: "file", title: f.split("/").pop(), subtitle: f.replace(Theme.home, "~"), path: f, run: () => Quickshell.execDetached(["xdg-open", f]) })));
        add("Web", [{ kind: "web", title: "Search the web for “" + q + "”", subtitle: "", icon: "travel_explore", run: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]) }]);
        return out;
    }
    readonly property var flat: sections.reduce((acc, s) => acc.concat(s.rows), [])

    function activate(i) {
        const r = flat[i];
        if (!r)
            return;
        ShellState.spotlight = false;
        r.run();
    }

    onQueryChanged: {
        current = 0;
        fileSearch.restartSearch();
    }

    // ── File search (fd, debounced) ───────────────────────────────────
    Timer {
        id: fileSearch
        interval: 180
        function restartSearch() {
            if ((root.mode === "all" || root.mode === "files") && root.query.trim().length >= 2 && !root.query.startsWith(">"))
                restart();
            else
                root.fileResults = [];
        }
        onTriggered: {
            fdProc.running = false;
            fdProc.command = ["sh", "-c", "cd \"$HOME\" && (fd --hidden --exclude .git --exclude .cache --exclude node_modules --max-results 40 --absolute-path -- \"$1\" 2>/dev/null || find \"$HOME\" -iname \"*$1*\" -not -path '*/.*' 2>/dev/null | head -n 40)", "sh", root.query.trim()];
            fdProc.running = true;
        }
    }
    Process {
        id: fdProc
        stdout: StdioCollector {
            onStreamFinished: root.fileResults = text.split("\n").filter(l => l !== "")
        }
    }
    Process {
        id: clipList
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.clipResults = text.split("\n").filter(l => l !== "").map(l => {
                const tab = l.indexOf("\t");
                return { id: l.slice(0, tab), text: l.slice(tab + 1) };
            })
        }
    }

    // ── UI ────────────────────────────────────────────────────────────
    Item {
        id: panel
        width: 680
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.22) + (root.open ? 0 : -8)
        height: field.height + (results.visible ? results.height + 10 : 0)
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: root.open ? 160 : 120; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveSpring } }
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveStandard } }

        MouseArea { anchors.fill: parent }   // swallow clicks

        // search field
        Item {
            id: field
            readonly property real radius: height / 2
            width: parent.width - modeBar.width - 10
            height: 54
            GlassPanel {
                anchors.fill: parent
                radius: field.radius
                color: Theme.glassThick
                shadowBlur: 40
                shadowOffset: 14
            }
            Icon {
                id: glass
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                name: root.mode === "apps" ? "apps" : root.mode === "files" ? "folder" : root.mode === "actions" ? "bolt" : root.mode === "clipboard" ? "content_paste" : "search"
                size: 24
                weight: 500
                color: Theme.secondaryLabel
            }
            TextInput {
                id: input
                anchors.left: glass.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.label
                selectionColor: Theme.withAlpha(Theme.accent, 0.4)
                selectedTextColor: Theme.label
                font.family: Theme.fontDisplay
                font.pixelSize: 22
                font.weight: Font.Normal
                clip: true
                focus: root.open
                onTextChanged: root.query = text
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: root.mode === "apps" ? "Search Apps" : root.mode === "files" ? "Search Files" : root.mode === "actions" ? "Search Actions" : root.mode === "clipboard" ? "Search Clipboard" : "Spotlight Search"
                    color: Theme.tertiaryLabel
                    font: input.font
                }
                Keys.onPressed: event => {
                    const ctrl = event.modifiers & (Qt.ControlModifier | Qt.MetaModifier);
                    if (event.key === Qt.Key_Escape) {
                        if (input.text !== "")
                            input.text = "";
                        else if (root.mode !== "all")
                            ShellState.spotlightMode = "all";
                        else
                            ShellState.spotlight = false;
                    } else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_N)) {
                        root.current = Math.min(root.flat.length - 1, root.current + (root.mode === "apps" && !root.query ? 6 : 1));
                    } else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_P)) {
                        root.current = Math.max(0, root.current - (root.mode === "apps" && !root.query ? 6 : 1));
                    } else if (root.mode === "apps" && !root.query && event.key === Qt.Key_Right) {
                        root.current = Math.min(root.flat.length - 1, root.current + 1);
                    } else if (root.mode === "apps" && !root.query && event.key === Qt.Key_Left) {
                        root.current = Math.max(0, root.current - 1);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.activate(root.current);
                    } else if (event.key === Qt.Key_Tab) {
                        const modes = ["all", "apps", "files", "actions", "clipboard"];
                        const i = modes.indexOf(root.mode);
                        ShellState.spotlightMode = modes[(i + (event.modifiers & Qt.ShiftModifier ? modes.length - 1 : 1)) % modes.length];
                    } else if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_4) {
                        const m = ["apps", "files", "actions", "clipboard"][event.key - Qt.Key_1];
                        ShellState.spotlightMode = root.mode === m ? "all" : m;
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }
        }

        // mode buttons (Apps · Files · Actions · Clipboard)
        Item {
            id: modeBar
            anchors.right: parent.right
            width: modeRow.width + 12
            height: 54
            GlassPanel {
                anchors.fill: parent
                radius: height / 2
                color: Theme.glassThick
                shadowBlur: 40
                shadowOffset: 14
            }
            Row {
                id: modeRow
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: [["apps", "apps", "Apps ⌘1"], ["files", "folder", "Files ⌘2"], ["actions", "bolt", "Actions ⌘3"], ["clipboard", "content_paste", "Clipboard ⌘4"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool on: root.mode === modelData[0]
                        width: 42
                        height: 42
                        radius: 21
                        color: on ? Theme.accent : mArea.containsMouse ? Theme.hover : "transparent"
                        Icon {
                            anchors.centerIn: parent
                            name: parent.modelData[1]
                            size: 20
                            fill: parent.on ? 1 : 0
                            color: parent.on ? "white" : Theme.secondaryLabel
                        }
                        MouseArea {
                            id: mArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.spotlightMode = parent.on ? "all" : parent.modelData[0];
                                input.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }

        // results
        Item {
            id: results
            y: field.height + 10
            width: parent.width
            visible: root.flat.length > 0
            height: Math.min(resultsCol.implicitHeight + 16, 470)
            clip: true
            GlassPanel {
                anchors.fill: parent
                radius: Theme.radiusSpotlight
                color: Theme.glassThick
                shadowBlur: 40
                shadowOffset: 14
            }
            Flickable {
                id: resultsFlick
                anchors.fill: parent
                anchors.margins: 8
                contentHeight: resultsCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: resultsCol
                    width: parent.width
                    spacing: 4

                    // Apps grid (Apps mode without a query: like the macOS 26 Apps view)
                    Grid {
                        id: appGrid
                        visible: root.mode === "apps" && root.query === ""
                        columns: 6
                        width: parent.width
                        Repeater {
                            model: appGrid.visible ? root.flat : []
                            Item {
                                id: cell
                                required property var modelData
                                required property int index
                                width: appGrid.width / 6
                                height: 104
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: 14
                                    color: root.current === cell.index ? Theme.withAlpha(Theme.accent, 0.25) : cellArea.containsMouse ? Theme.hover : "transparent"
                                }
                                AppIcon {
                                    y: 12
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    implicitSize: 56
                                    iconName: cell.modelData.entry.icon || cell.modelData.entry.id
                                }
                                Label {
                                    y: 74
                                    width: parent.width - 8
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    horizontalAlignment: Text.AlignHCenter
                                    text: cell.modelData.title
                                    size: Theme.textSm
                                    elide: Text.ElideRight
                                }
                                MouseArea {
                                    id: cellArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.activate(cell.index)
                                }
                                onIndexChanged: {}
                                Connections {
                                    target: root
                                    function onCurrentChanged() {
                                        if (root.current === cell.index) {
                                            const y = cell.y;
                                            if (y < resultsFlick.contentY)
                                                resultsFlick.contentY = y;
                                            else if (y + cell.height > resultsFlick.contentY + resultsFlick.height)
                                                resultsFlick.contentY = y + cell.height - resultsFlick.height;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // sectioned list
                    Repeater {
                        model: appGrid.visible ? [] : root.sections
                        Column {
                            id: section
                            required property var modelData
                            required property int index
                            readonly property int offset: root.sections.slice(0, index).reduce((n, s) => n + s.rows.length, 0)
                            width: resultsCol.width
                            spacing: 0
                            Label {
                                leftPadding: 10
                                topPadding: section.index === 0 ? 2 : 6
                                bottomPadding: 3
                                text: section.modelData.title
                                size: Theme.textXs
                                bold: true
                                color: Theme.secondaryLabel
                            }
                            Repeater {
                                model: section.modelData.rows
                                Rectangle {
                                    id: rowItem
                                    required property var modelData
                                    required property int index
                                    readonly property int flatIndex: section.offset + index
                                    readonly property bool selected: root.current === flatIndex
                                    width: section.width
                                    height: 40
                                    radius: 10
                                    color: selected ? Theme.accent : rowArea.containsMouse ? Theme.hover : "transparent"
                                    onSelectedChanged: if (selected) {
                                        const y = rowItem.mapToItem(resultsCol, 0, 0).y;
                                        if (y < resultsFlick.contentY)
                                            resultsFlick.contentY = Math.max(0, y - 24);
                                        else if (y + height > resultsFlick.contentY + resultsFlick.height)
                                            resultsFlick.contentY = y + height - resultsFlick.height;
                                    }

                                    AppIcon {
                                        id: rowIcon
                                        visible: rowItem.modelData.kind === "app" || rowItem.modelData.kind === "file"
                                        x: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitSize: 28
                                        iconName: rowItem.modelData.kind === "app" ? (rowItem.modelData.entry.icon || rowItem.modelData.entry.id) : ""
                                        source: rowItem.modelData.kind === "file" ? Quickshell.iconPath(rowItem.modelData.path.match(/\.(png|jpe?g|webp|gif|svg)$/i) ? "image-x-generic" : rowItem.modelData.path.match(/\.(pdf)$/i) ? "application-pdf" : !rowItem.modelData.path.includes(".", rowItem.modelData.path.lastIndexOf("/")) ? "folder" : "text-x-generic", "text-x-generic") : (rowItem.modelData.kind === "app" ? Apps.icon(rowItem.modelData.entry.icon || rowItem.modelData.entry.id) : "")
                                    }
                                    Rectangle {
                                        visible: !rowIcon.visible
                                        x: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 28
                                        height: 28
                                        radius: 7
                                        color: rowItem.selected ? Qt.rgba(1, 1, 1, 0.22) : Theme.fill
                                        Icon {
                                            anchors.centerIn: parent
                                            name: rowItem.modelData.icon ?? "circle"
                                            size: 18
                                            color: rowItem.selected ? "white" : Theme.label
                                        }
                                    }
                                    Row {
                                        x: 46
                                        width: parent.width - 56
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 8
                                        Label {
                                            id: t
                                            text: rowItem.modelData.title
                                            size: rowItem.modelData.kind === "calc" ? Theme.textXl : Theme.textMd + 1
                                            color: rowItem.selected ? "white" : Theme.label
                                            elide: Text.ElideRight
                                            width: Math.min(implicitWidth, parent.width * 0.62)
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        Label {
                                            text: rowItem.modelData.subtitle
                                            size: Theme.textSm
                                            color: rowItem.selected ? Qt.rgba(1, 1, 1, 0.75) : Theme.secondaryLabel
                                            elide: Text.ElideMiddle
                                            width: Math.min(implicitWidth, parent.width - t.width - 8)
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                    MouseArea {
                                        id: rowArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: root.activate(rowItem.flatIndex)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
