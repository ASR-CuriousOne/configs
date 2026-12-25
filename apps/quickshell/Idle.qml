import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick

// Dims the screen when the keyboard and mouse have been still for a while; any
// input brings the brightness back. Playing media (MPRIS, e.g. YouTube in the
// browser) and Wayland idle inhibitors (e.g. fullscreen windows) hold it off.
// It only dims: no lock, no screen off.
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
    readonly property bool rawIdle: onCharger.isIdle || (UPower.onBattery && onBattery.isIdle)

    // Browsers on Hyprland often don't hold a Wayland idle inhibitor for videos
    // (they call D-Bus ScreenSaver instead), so watch MPRIS playback directly
    // and wait a full timeout after it stops before dimming.
    readonly property bool mediaPlaying: Mpris.players.values.some(p => p.isPlaying)
    property bool holding: false
    Timer {
        id: grace
        onTriggered: root.holding = false
    }
    onMediaPlayingChanged: {
        if (mediaPlaying) {
            grace.stop()
            holding = true
        } else {
            grace.interval = (UPower.onBattery ? afterOnBattery : afterOnCharger) * 1000
            grace.restart()
        }
    }
    onRawIdleChanged: if (!rawIdle && !mediaPlaying) {
        grace.stop()
        holding = false
    }
    Component.onCompleted: if (mediaPlaying) holding = true

    readonly property bool idle: rawIdle && !mediaPlaying && !holding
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
