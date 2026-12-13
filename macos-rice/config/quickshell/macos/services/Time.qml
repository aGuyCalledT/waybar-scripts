pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common

Singleton {
    id: root

    readonly property date now: clock.date

    // macOS menu bar format: "Sun 13 Dec  14:32"
    readonly property string menuBarText: {
        const d = clock.date;
        const day = Config.menuBar.showDate ? Qt.formatDate(d, "ddd d MMM") + "   " : "";
        const fmt = Config.menuBar.use24Hour ? (Config.menuBar.showSeconds ? "HH:mm:ss" : "HH:mm") : (Config.menuBar.showSeconds ? "h:mm:ss AP" : "h:mm AP");
        return day + Qt.formatTime(d, fmt);
    }

    SystemClock {
        id: clock
        precision: Config.menuBar.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
