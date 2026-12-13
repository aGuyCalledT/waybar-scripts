pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var players: Mpris.players.values.filter(p => p.identity !== "" && !p.dbusName.includes("playerctld"))
    // Prefer whatever is playing; otherwise the last one that did.
    property var _last: null
    readonly property var player: players.find(p => p.isPlaying) ?? (players.indexOf(_last) >= 0 ? _last : players[0] ?? null)
    onPlayerChanged: if (player) _last = player

    readonly property bool active: player !== null && (player.trackTitle ?? "") !== ""
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property string appName: player?.identity ?? ""

    function toggle() { if (player?.canTogglePlaying) player.togglePlaying(); }
    function next() { if (player?.canGoNext) player.next(); }
    function previous() { if (player?.canGoPrevious) player.previous(); }
    function raise() { if (player?.canRaise) player.raise(); }
}
