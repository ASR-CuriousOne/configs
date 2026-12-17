import Quickshell
import Quickshell.Io
import QtQuick

// Night-light colour temperature (hyprsunset, Hyprland's own night light).
// Scroll: ±100K. Double-click: reset to neutral (resetTemp).
// zen: CCT 6500  ·  sport: CCT[6500]   (correlated colour temperature, K)
// The bar keeps the value itself and always sets absolute temperatures
// (`hyprctl hyprsunset temperature N`); it re-reads every few seconds so
// changes made from a terminal show up too. No long-running child process.
BarItem {
    id: root
    property int temp: -1                   // -1: hyprsunset not reachable
    readonly property int resetTemp: 6500   // neutral daylight; no colour shift
    readonly property int minTemp: 1500
    signal report(string label, string value, real frac)
    icon: "sun-moon"
    iconColor: Theme.iconLight
    prefix: "CCT"
    text: temp < 0 ? "…" : Theme.sport ? `[${temp}]` : String(temp)
    tooltip: "Colour temperature — scroll to adjust, double-click to reset"

    function announce() {
        // contextual slot: 2500 K (warmest) .. 6500 K (neutral)
        report(Theme.sport ? "CCT" : "NIGHT LIGHT", `${temp}K`,
               Math.max(0, Math.min(1, (temp - 2500) / 4000)))
    }
    function set(t) {
        if (temp < 0) return
        t = Math.max(minTemp, Math.min(resetTemp, t))
        if (t === temp) return
        temp = t
        announce()
        // at 6500 K also switch to the identity matrix: exactly no colour shift
        Quickshell.execDetached(["sh", "-c", t === resetTemp
            ? `hyprctl hyprsunset temperature ${t} >/dev/null && hyprctl hyprsunset identity >/dev/null`
            : `hyprctl hyprsunset temperature ${t} >/dev/null`])
        hold.restart()
    }

    Process {
        id: read
        command: ["hyprctl", "hyprsunset", "temperature"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = parseInt(this.text.trim())
                if (isNaN(t)) { root.temp = -1; return }       // not running (yet)
                if (t === root.temp || hold.running) return
                const first = root.temp < 0
                root.temp = t
                if (!first) root.announce()                     // changed elsewhere
            }
        }
    }
    // poll; skip a read right after our own change so it can't bounce back
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: read.running = true }
    Timer { id: hold; interval: 1500 }

    onScrolled: d => set(temp + (d > 0 ? 100 : -100))
    onDoubleClicked: set(resetTemp)
}
