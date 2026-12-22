import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick

// Dims the screen when the keyboard and mouse have been still for a while; any
// input brings the brightness back. Apps that keep the screen awake (a playing
// video) hold it off. It only dims: no lock, no screen off.
Scope {
    id: root
    readonly property int afterOnBattery: 120   // seconds without input
    readonly property int afterOnCharger: 300
    readonly property int level: 15             // percent

    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/dim.sh"

    // Two monitors with fixed times: one whose timeout changes (at every plug or
    // unplug) stops reporting, which left the screen dimmed.
    IdleMonitor { id: onBattery; timeout: root.afterOnBattery; respectInhibitors: true }
    IdleMonitor { id: onCharger; timeout: root.afterOnCharger; respectInhibitors: true }
    readonly property bool idle: onCharger.isIdle || (UPower.onBattery && onBattery.isIdle)
    onIdleChanged: {
        if (idle) down.running = true
        else if (down.running) down.running = false   // stop the fade; onExited goes back
        else back.running = true
    }
    Process {
        id: down
        command: [root.script, "down", String(root.level)]
        onExited: if (!root.idle) back.running = true
    }
    Process {
        id: back
        running: true                           // at start: left dimmed by a restart?
        command: [root.script, "back"]
    }
}
