import Quickshell
import Quickshell.Io
import QtQuick

// Night-light colour temperature (wl-gammarelay).
// Scroll: ±100K. Double-click: reset to neutral (resetTemp).
// zen: CCT 6500  ·  sport: CCT[6500]   (correlated colour temperature, K)
BarItem {
    id: root
    property string temp: "…"
    readonly property int resetTemp: 6500   // neutral daylight; no colour shift
    signal report(string label, string value, real frac)
    prefix: "CCT"
    text: Theme.sport ? `[${temp}]` : temp
    tooltip: "Colour temperature — scroll to adjust, double-click to reset"
    Process {
        id: proc
        command: ["wl-gammarelay", "-s", "Temperature"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const t = line.trim()
                if (t === root.temp) return
                root.temp = t
                // contextual slot: 2500 K (warmest) .. 6500 K (neutral)
                root.report(Theme.sport ? "CCT" : "NIGHT LIGHT", `${t}K`,
                            Math.max(0, Math.min(1, (Number(t) - 2500) / 4000)))
            }
        }
        onExited: restart.start()
    }
    Timer { id: restart; interval: 3000; onTriggered: proc.running = true }
    onScrolled: d => Quickshell.execDetached(["busctl", "--user", "--", "call", "rs.wl-gammarelay", "/",
        "rs.wl.gammarelay", "UpdateTemperature", "n", d > 0 ? "+100" : "-100"])
    onDoubleClicked: Quickshell.execDetached(["busctl", "--user", "set-property", "rs.wl-gammarelay", "/",
        "rs.wl.gammarelay", "Temperature", "q", String(root.resetTemp)])
}
