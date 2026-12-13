pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool available: device !== null && device.ready && device.isLaptopBattery
    readonly property real level: device?.percentage ?? 0                // 0…1
    readonly property int percent: Math.round(level * 100)
    readonly property bool charging: device?.state === UPowerDeviceState.Charging || device?.state === UPowerDeviceState.PendingCharge
    readonly property bool full: device?.state === UPowerDeviceState.FullyCharged
    readonly property bool pluggedIn: !UPower.onBattery
    readonly property bool low: !charging && !pluggedIn && percent <= 20

    readonly property string timeText: {
        const secs = charging ? (device?.timeToFull ?? 0) : (device?.timeToEmpty ?? 0);
        if (secs <= 0)
            return "";
        const h = Math.floor(secs / 3600);
        const m = Math.round((secs % 3600) / 60);
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m + " min") + (charging ? " until full" : " remaining");
    }

    // Power profiles (power-profiles-daemon), shown as "Energy Mode" like macOS
    readonly property int profile: PowerProfiles.profile
    function setProfile(p) { PowerProfiles.profile = p; }
}
