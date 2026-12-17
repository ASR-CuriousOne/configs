import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// Media (any MPRIS player: Spotify, browsers, …): visualizer + play/pause icon;
// the track is in the tooltip. Click: play/pause · scroll: next/previous track
// · right click: next player. Hidden when nothing is open.
Rectangle {
    id: root
    readonly property var all: Mpris.players.values
    property int pinned: -1                              // index chosen by right click
    readonly property var player: pinned >= 0 && pinned < all.length ? all[pinned]
        : (all.find(p => p.isPlaying) ?? all[0] ?? null)
    readonly property bool playing: player?.isPlaying ?? false
    readonly property bool hovered: mouse.containsMouse

    visible: player !== null
    implicitWidth: content.implicitWidth + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    radius: Theme.radiusSm
    color: hovered ? Theme.surfaceHi : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.sm

        Visualizer { active: root.playing && root.visible }

        Text {
            // typographic, no pictogram: telemetry ‖ / ▶, HUD [‖] / [▶]
            text: Theme.sport ? (root.playing ? "[‖]" : "[▶]") : (root.playing ? "‖" : "▶")
            color: root.hovered ? Theme.accent : Theme.fg
            opacity: 0.85
            font.family: Theme.fontBar
            font.pointSize: Theme.fontMd
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.fast } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (m.button === Qt.RightButton && root.all.length > 1)
                root.pinned = (root.all.indexOf(root.player) + 1) % root.all.length
            else if (root.player?.canTogglePlaying) root.player.togglePlaying()
        }
        onWheel: w => {
            if (!root.player) return
            if (w.angleDelta.y < 0 && root.player.canGoNext) root.player.next()
            else if (w.angleDelta.y > 0 && root.player.canGoPrevious) root.player.previous()
        }
    }

    Tooltip {
        target: root
        shown: root.hovered && root.player !== null
        text: root.player ? [root.player.trackTitle, root.player.trackArtist, root.player.trackAlbum]
            .filter(s => s).join("\n") + `\n${root.player.identity}` +
            (root.all.length > 1 ? `  ·  right click: next player (${root.all.length})` : "") : ""
    }
}
