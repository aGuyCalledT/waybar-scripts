pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Weather for the Notification Center widget (wttr.in, no API key).
Singleton {
    id: root

    property bool ready: false
    property string location: ""
    property int temp: 0
    property int high: 0
    property int low: 0
    property string condition: ""
    property string icon: "partly_cloudy_day"
    property var hourly: []     // [{ time, temp, icon }]

    function iconFor(code, night) {
        const c = parseInt(code);
        if (c === 113) return night ? "clear_night" : "sunny";
        if (c === 116) return night ? "partly_cloudy_night" : "partly_cloudy_day";
        if (c === 119 || c === 122) return "cloud";
        if ([143, 248, 260].includes(c)) return "foggy";
        if ([200, 386, 389, 392, 395].includes(c)) return "thunderstorm";
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371].includes(c)) return "weather_snowy";
        if ([182, 185, 281, 284, 311, 314, 317, 320, 350, 362, 365, 374, 377].includes(c)) return "weather_mix";
        return "rainy";
    }

    Process {
        id: fetch
        command: ["curl", "-sf", "--max-time", "10", "https://wttr.in/" + encodeURIComponent(Config.general.weatherLocation) + "?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    const cur = j.current_condition[0];
                    const today = j.weather[0];
                    const area = j.nearest_area?.[0];
                    const hour = new Date().getHours();
                    const night = hour < 6 || hour >= 20;
                    root.location = Config.general.weatherLocation || (area?.areaName?.[0]?.value ?? "");
                    root.temp = parseInt(cur.temp_C);
                    root.high = parseInt(today.maxtempC);
                    root.low = parseInt(today.mintempC);
                    root.condition = cur.weatherDesc?.[0]?.value ?? "";
                    root.icon = root.iconFor(cur.weatherCode, night);
                    const hours = [];
                    for (const day of j.weather.slice(0, 2)) {
                        for (const h of day.hourly) {
                            const t = parseInt(h.time) / 100;
                            const dayOffset = day === j.weather[0] ? 0 : 24;
                            if (t + dayOffset > hour && hours.length < 6)
                                hours.push({ time: String(t).padStart(2, "0"), temp: parseInt(h.tempC), icon: root.iconFor(h.weatherCode, t < 6 || t >= 20) });
                        }
                    }
                    root.hourly = hours;
                    root.ready = true;
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 20 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: fetch.running = true
    }
}
