import Quickshell
import Quickshell.Io
import QtQuick

// Night-light colour temperature (wl-gammarelay). Scroll to adjust.
BarItem {
    id: root
    property string temp: "…"
    text: temp + "  󰖔"
    tooltip: "Colour temperature — scroll to adjust"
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
}
