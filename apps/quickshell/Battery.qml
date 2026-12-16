import Quickshell
import Quickshell.Services.UPower
import QtQuick

// Click: toggle time remaining.
BarItem {
    id: root
    property bool showTime: false
    readonly property var dev: UPower.displayDevice
    readonly property int pct: Math.round((dev?.percentage ?? 0) * ((dev?.percentage ?? 0) <= 1 ? 100 : 1))
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging
        || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)
    readonly property var icons: ["󰁻", "󰁼", "󰁾", "󰂀", "󰂂", "󰁹"]

    function fmt(s) {
        if (!s) return "—"
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
        return `${h}h ${String(m).padStart(2, "0")}m`
    }

    visible: dev?.isLaptopBattery ?? false
    text: `${showTime ? fmt(charging ? dev.timeToFull : dev.timeToEmpty) : pct + "%"}  ${charging ? "󰂄" : icons[Math.min(5, Math.floor(pct / 17))]}`
    // theme colours: accent while charging, the soft accent on battery;
    // only a critical battery (<= 20%) breaks out, in red and pulsing
    textColor: charging ? Theme.accent : pct <= 20 ? Theme.error : Theme.accentSoft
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
