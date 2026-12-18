import Quickshell
import Quickshell.Io
import QtQuick

// Contextual slot (right side of the bar). Fixed width, zero layout shift.
//   idle:   quiet anchors: held notifications (Bell), night light (CCT), volume
//   change: when the volume, output device, brightness or night light changes,
//           the slot crossfades into a live readout + gauge for `hold` ms,
//           then fades back. Scrolling an anchor scrubs it inline (the readout
//           stays up while you scroll; the anchors still take the wheel).
// No popups: everything happens inside the bar.
Item {
    id: root
    property string label: ""
    property string value: ""
    property real frac: -1                     // gauge 0..1, -1 = text only
    property real over: 0                      // 0..1 past full (volume above 100%)
    property bool active: false
    property bool ready: false                 // ignore the values read at start
    readonly property int hold: 1500

    implicitWidth: Math.max(idle.implicitWidth, readout.implicitWidth, 200)
    implicitHeight: Theme.barHeight - Theme.xs * 2

    // the takeover shows the reporting module's icon in its hue (live: a mute
    // while it's up swaps the icon too)
    property string icon: ""
    property color iconColor: Theme.fgMuted

    function show(l, v, f, ic, tone, past) {
        if (!ready) return
        label = l; value = v; frac = f; over = past ?? 0; active = true
        icon = ic; iconColor = tone
        holdTimer.restart()
    }
    Timer { id: holdTimer; interval: root.hold; onTriggered: root.active = false }
    Timer { interval: 2000; running: true; onTriggered: root.ready = true }

    // ── idle anchors
    Row {
        id: idle
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Theme.xs
        opacity: root.active ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
        Bell {}                                // only while notifications are held
        Gamma { id: gamma; onReport: (l, v, f) => root.show(l, v, f, gamma.icon, gamma.iconColor) }
        Volume { id: volume; onReport: (l, v, f) => root.show(l, v, f, volume.icon, volume.iconColor, f < 0 ? 0 : volume.over) }
    }

    // ── live readout (no mouse area: the wheel goes through to the anchors)
    Row {
        id: readout
        anchors { right: parent.right; rightMargin: Theme.sm; verticalCenter: parent.verticalCenter }
        spacing: Theme.sm
        opacity: root.active ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
        Icon {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            tone: root.iconColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.sport ? root.label + "//" : root.label
            color: Theme.fgFaint
            font.family: Theme.fontBar; font.pointSize: Theme.fontMicro
            font.weight: Font.Medium; font.letterSpacing: Theme.microSpacing
            font.capitalization: Font.AllUppercase
        }
        Gauge {
            visible: root.frac >= 0
            anchors.verticalCenter: parent.verticalCenter
            segments: 10
            value: root.frac
            over: root.over
        }
        Readout {
            anchors.verticalCenter: parent.verticalCenter
            text: root.value
            color: Theme.fg
            font.family: Theme.fontBar; font.pointSize: Theme.fontData
            font.weight: Font.DemiBold
        }
        MaxTag { on: root.over > 0; anchors.verticalCenter: parent.verticalCenter }
    }

    // ── brightness: the brightness keys run `quickshell ipc call slot brightness`
    //    after brightnessctl (sysfs can't be watched for changes)
    IpcHandler {
        target: "slot"
        function brightness(): void { bright.running = true }
    }
    Process {
        id: bright
        command: ["sh", "-c", "b=$(ls -d /sys/class/backlight/* 2>/dev/null | head -1); [ -n \"$b\" ] && echo $(cat $b/brightness) $(cat $b/max_brightness)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [cur, max] = this.text.trim().split(" ").map(Number)
                if (!max) return
                const f = cur / max
                root.show(Theme.sport ? "BRT" : "BRIGHT", Theme.sport ? Theme.pad(f * 100, 3) : `${Math.round(f * 100)}%`, f,
                          "sun", Theme.iconBright)
            }
        }
    }
}
