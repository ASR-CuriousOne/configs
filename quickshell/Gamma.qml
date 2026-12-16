import Quickshell
import Quickshell.Io
import QtQuick

// Night-light colour temperature (wl-gammarelay).
// Scroll: ±100K. Double-click: reset to neutral (resetTemp).
BarItem {
    id: root
    property string temp: "…"
    readonly property int resetTemp: 6500   // neutral daylight; no colour shift
    text: temp + "  󰖔"
    tooltip: "Colour temperature — scroll to adjust, double-click to reset"
    Process {
        id: proc
        command: ["wl-gammarelay", "-s", "Temperature"]
        running: true
        stdout: SplitParser { onRead: line => root.temp = line.trim() }
        onExited: restart.start()
    }
    Timer { id: restart; interval: 3000; onTriggered: proc.running = true }
    onScrolled: d => Quickshell.execDetached(["busctl", "--user", "--", "call", "rs.wl-gammarelay", "/",
        "rs.wl.gammarelay", "UpdateTemperature", "n", d > 0 ? "+100" : "-100"])
    onDoubleClicked: Quickshell.execDetached(["busctl", "--user", "set-property", "rs.wl-gammarelay", "/",
        "rs.wl.gammarelay", "Temperature", "q", String(root.resetTemp)])
}
