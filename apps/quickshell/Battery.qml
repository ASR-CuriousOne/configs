import Quickshell
import Quickshell.Services.UPower
import QtQuick

// Click: toggle time remaining.
// Red when low, or when the voltage has dropped (BatteryWatch.qml).
// zen: BAT 87%  (hidden when full on AC)  ·  sport: PWR ▮▮▮▮▯ 087
BarItem {
    id: root
    property bool showTime: false
    readonly property var dev: UPower.displayDevice
    readonly property int pct: BatteryWatch.pct
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging
        || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)

    function fmt(s) {
        if (!s) return "—"
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
        return `${h}h ${String(m).padStart(2, "0")}m`
    }

    shown: dev?.isLaptopBattery ?? false
    idle: charging && pct >= 99
    readonly property bool weak: !charging && BatteryWatch.weak
    readonly property bool critical: weak || (!charging && pct <= BatteryWatch.lowPct)
    readonly property bool low: !charging && pct <= 35
    icon: charging ? "battery-charging" : critical ? "battery-low" : pct <= 60 ? "battery-medium" : "battery-full"
    iconColor: critical ? Theme.error : low ? Theme.warning : Theme.iconPower
    prefix: Theme.sport ? (charging ? "PWR+" : "PWR") : (charging ? "CHG" : "BAT")
    text: showTime ? fmt(charging ? dev.timeToFull : dev.timeToEmpty)
        : Theme.blocks ? Theme.pad(pct, 3) : `${pct}%`
    gauge: Theme.blocks && !showTime ? pct / 100 : -1
    // foreground like every value; only a critical battery breaks out (red, pulsing)
    textColor: critical ? Theme.error : Theme.fg
    tooltip: weak ? `Voltage dropped, ${BatteryWatch.volts.toFixed(1)} V now · may switch off without warning`
        : charging ? `Charging · full in ${fmt(dev?.timeToFull)}` : `On battery · ${fmt(dev?.timeToEmpty)} left`
    onClicked: showTime = !showTime

    // low, or the voltage is down right now: pulse
    SequentialAnimation on opacity {
        running: root.critical && (root.pct <= BatteryWatch.lowPct || BatteryWatch.sagging)
        loops: Animation.Infinite
        onRunningChanged: if (!running) root.opacity = 1
        NumberAnimation { to: 0.35; duration: Theme.slow }
        NumberAnimation { to: 1; duration: Theme.slow }
    }
}
