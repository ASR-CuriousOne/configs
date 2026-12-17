import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Scroll: ±1%. Left click: pavucontrol. Right/middle click: mute.
// zen: VOL 40%  ·  sport: VOL ▮▮▯▯▯ 040  (AUD/HP on headphones)
BarItem {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    readonly property int pct: Math.round((audio?.volume ?? 0) * 100)
    readonly property bool headphones: /headphone|headset|bluez/i.test((sink?.name ?? "") + (sink?.description ?? ""))

    PwObjectTracker { objects: [root.sink] }

    // tell the contextual slot (Slot.qml) about changes
    signal report(string label, string value, real frac)
    function readout() {
        if (!audio) return
        report(Theme.sport ? "VOL" : "VOLUME",
               audio.muted ? "MUTE" : Theme.sport ? Theme.pad(pct, 3) : `${pct}%`,
               audio.muted ? 0 : Math.min(1, audio.volume))
    }
    Connections {
        target: root.audio
        function onVolumeChanged() { root.readout() }
        function onMutedChanged() { root.readout() }
    }
    onSinkChanged: if (sink) report(Theme.sport ? "OUT" : "OUTPUT", sink.description ?? sink.name, -1)

    icon: audio?.muted ? "volume-x" : headphones ? "headphones" : pct === 0 ? "volume" : pct < 40 ? "volume-1" : "volume-2"
    iconColor: audio?.muted ? Theme.fgFaint : Theme.iconAudio
    prefix: headphones ? (Theme.sport ? "AUD" : "HP") : "VOL"
    text: !audio ? "" : audio.muted ? (Theme.sport ? "[MUTE]" : "muted")
        : Theme.blocks ? Theme.pad(pct, 3) : `${pct}%`
    gauge: Theme.blocks && audio && !audio.muted ? Math.min(1, pct / 100) : -1
    textColor: audio?.muted ? Theme.fgFaint : Theme.fg
    tooltip: sink?.description ?? ""
    onScrolled: d => { if (audio) audio.volume = Math.max(0, Math.min(1.5, audio.volume + d * 0.01)) }
    onClicked: m => {
        if (m.button === Qt.LeftButton) Quickshell.execDetached(["pavucontrol"])
        else if (audio) audio.muted = !audio.muted
    }
}
