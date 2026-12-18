import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// Keeps the power profile in step with the charger: runs
// `ds power` at start and after every plug/unplug. What each mode asks for is
// in design-system/modes/*.toml ([power]).
Scope {
    readonly property bool onBattery: UPower.onBattery
    onOnBatteryChanged: settle.restart()

    Timer {                       // let the charger state settle (and group quick changes)
        id: settle
        interval: 600
        running: true
        onTriggered: if (apply.running) restart(); else apply.running = true
    }
    Process {
        id: apply
        command: [Quickshell.env("HOME") + "/.local/bin/ds", "power"]
    }
}
