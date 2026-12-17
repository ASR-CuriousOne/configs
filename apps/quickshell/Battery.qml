import Quickshell
import Quickshell.Services.UPower
import QtQuick

// Click: toggle time remaining.
// zen: BAT 87%  (hidden when full on AC)  ·  sport: PWR ▮▮▮▮▯ 087
BarItem {
    id: root
    property bool showTime: false
    readonly property var dev: UPower.displayDevice
    readonly property int pct: Math.round((dev?.percentage ?? 0) * ((dev?.percentage ?? 0) <= 1 ? 100 : 1))
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging
        || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)

    function fmt(s) {
        if (!s) return "—"
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
        return `${h}h ${String(m).padStart(2, "0")}m`
    }

    shown: dev?.isLaptopBattery ?? false
    idle: charging && pct >= 99
    readonly property bool low: !charging && pct <= 35
    icon: charging ? "battery-charging" : pct <= 20 ? "battery-low" : pct <= 60 ? "battery-medium" : "battery-full"
    iconColor: !charging && pct <= 20 ? Theme.error : low ? Theme.warning : Theme.iconPower
    prefix: Theme.sport ? (charging ? "PWR+" : "PWR") : (charging ? "CHG" : "BAT")
    text: showTime ? fmt(charging ? dev.timeToFull : dev.timeToEmpty)
        : Theme.blocks ? Theme.pad(pct, 3) : `${pct}%`
    gauge: Theme.blocks && !showTime ? pct / 100 : -1
    // foreground like every value; only a critical battery breaks out (red, pulsing)
    textColor: !charging && pct <= 20 ? Theme.error : Theme.fg
    tooltip: charging ? `Charging · full in ${fmt(dev?.timeToFull)}` : `On battery · ${fmt(dev?.timeToEmpty)} left`
    onClicked: showTime = !showTime

    // critical: pulse
    SequentialAnimation on opacity {
        running: !root.charging && root.pct <= 20
        loops: Animation.Infinite
        onRunningChanged: if (!running) root.opacity = 1
        NumberAnimation { to: 0.35; duration: Theme.slow }
        NumberAnimation { to: 1; duration: Theme.slow }
    }
}
