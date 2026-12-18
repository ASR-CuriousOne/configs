import Quickshell
import Quickshell.Io
import QtQuick

// Screen recording: a red dot and the running time. Hidden otherwise. Click: stop.
// apps/hypr/record.sh does the recording and reports here.
// zen: ◉ 1:04  ·  sport: REC 01:04
BarItem {
    id: root
    property real since: 0                         // start, in seconds; 0 = not recording
    property int seconds: 0
    function tick() { seconds = Math.max(0, Math.floor(Date.now() / 1000 - since)) }
    onSinceChanged: tick()

    shown: since > 0
    icon: "circle-dot"
    iconColor: Theme.error
    prefix: "REC"
    text: {
        const m = Math.floor(seconds / 60)
        return `${Theme.sport ? Theme.pad(m) : m}:${Theme.pad(seconds % 60)}`
    }
    tooltip: "Recording the screen\nClick to stop"
    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/record.sh", "stop"])

    Timer { interval: 1000; repeat: true; running: root.since > 0; onTriggered: root.tick() }

    IpcHandler {
        target: "record"
        function started(since: real): void { root.since = since }
        function stopped(): void { root.since = 0 }
    }
    // the bar was restarted while recording: pick it up again
    Process {
        running: true
        command: ["sh", "-c", "read -r pid start <\"$XDG_RUNTIME_DIR/screen-recording\" && [ \"$(cat /proc/$pid/comm)\" = wf-recorder ] && echo $start"]
        stdout: StdioCollector { onStreamFinished: { const s = Number(this.text.trim()); if (s) root.since = s } }
        stderr: StdioCollector {}
    }
}
