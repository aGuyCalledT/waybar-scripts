pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: sink?.audio != null

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    // Output devices, minus the ones listed in Config.general.hiddenSinks
    // (same idea as the IGNORE_LIST in sound-toggle.sh).
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio && Config.general.hiddenSinks.indexOf(n.name) < 0)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && !n.name.endsWith(".monitor"))

    // Emitted on user-visible changes so the volume HUD can appear.
    signal changed

    property real _lastVolume: -1
    property bool _lastMuted: false
    onVolumeChanged: {
        if (root._lastVolume >= 0 && Math.abs(root.volume - root._lastVolume) > 0.001)
            root.changed();
        root._lastVolume = root.volume;
    }
    onMutedChanged: {
        if (root._lastMuted !== root.muted)
            root.changed();
        root._lastMuted = root.muted;
    }

    function setVolume(v) {
        if (!root.ready)
            return;
        root.sink.audio.muted = false;
        root.sink.audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMute() {
        if (root.ready)
            root.sink.audio.muted = !root.sink.audio.muted;
    }
    function setMicVolume(v) {
        if (root.source?.audio)
            root.source.audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMic() {
        if (root.source?.audio)
            root.source.audio.muted = !root.source.audio.muted;
    }
    function setSink(node) {
        Pipewire.preferredDefaultAudioSink = node;
    }
    function setSource(node) {
        Pipewire.preferredDefaultAudioSource = node;
    }

    function nameOf(node) {
        return node?.nickname || node?.description || node?.name || "Output";
    }

    function iconOf(node) {
        const n = ((node?.name ?? "") + " " + (node?.description ?? "")).toLowerCase();
        if (n.includes("bluez") || n.includes("bluetooth"))
            return "headphones";
        if (n.includes("headset") || n.includes("headphone"))
            return "headphones";
        if (n.includes("hdmi") || n.includes("displayport"))
            return "tv";
        if (n.includes("usb"))
            return "speaker";
        return "laptop_mac";
    }

    function volumeIcon(v, m) {
        if (m || v <= 0.001)
            return "volume_off";
        if (v < 0.34)
            return "volume_mute";
        if (v < 0.67)
            return "volume_down";
        return "volume_up";
    }

    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks]
    }
}
