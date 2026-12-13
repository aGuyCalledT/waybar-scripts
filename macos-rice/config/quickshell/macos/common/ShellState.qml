pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Transient UI state shared by all modules: which popover is open (only one
// at a time, like macOS) and on which screen, plus the big overlays.
Singleton {
    id: root

    // "" | "menu:<logo|app|file|edit|view|go|window|help>" | "controlcenter" |
    // "notifications" | "wifi" | "bluetooth" | "battery" | "input" | "tray:<id>" | "nowplaying"
    property string popup: ""
    property string popupScreen: ""
    // x position (in screen coordinates) the popover should align to
    property real popupX: 0
    property var popupData: null

    property bool spotlight: false
    property string spotlightMode: "all"   // all | apps | files | actions | clipboard
    property bool shortcuts: false
    property bool notificationCenter: false
    property bool missionControl: false
    property bool switcher: false
    property bool forceQuit: false
    property bool aboutThisPc: false
    property string powerDialog: ""     // "" | "shutdown" | "restart" | "logout" | "sleep"
    property bool showDesktop: false

    // A modal/overlay is up: the Dock and banners step aside.
    readonly property bool overlayActive: spotlight || missionControl || switcher || forceQuit || aboutThisPc || shortcuts || powerDialog !== ""

    onSpotlightChanged: if (!spotlight) spotlightMode = "all"

    function toggle(name, screenName, x, data) {
        if (root.popup === name && root.popupScreen === screenName) {
            close();
            return;
        }
        root.popupScreen = screenName;
        root.popupX = x;
        root.popupData = data ?? null;
        root.popup = name;
    }

    // Menus switch on hover once one is open, exactly like the macOS menu bar.
    function hoverSwitch(name, screenName, x, data) {
        if (root.popup === "" || root.popup === name)
            return;
        if (!root.isMenu(root.popup) || !root.isMenu(name))
            return;
        root.popupScreen = screenName;
        root.popupX = x;
        root.popupData = data ?? null;
        root.popup = name;
    }

    function isMenu(name) {
        return name.startsWith("menu:") || name.startsWith("tray:");
    }

    function close() {
        root.popup = "";
        root.popupData = null;
    }

    function closeAll() {
        close();
        root.spotlight = false;
        root.missionControl = false;
        root.switcher = false;
        root.forceQuit = false;
        root.notificationCenter = false;
    }
}
