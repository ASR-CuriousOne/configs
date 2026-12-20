pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// Watches the battery for Battery.qml and sends the low battery notifications,
// each once until the charger is plugged in:
//   low at `lowPct`, very low at `veryLowPct`
//   weak: the voltage drops under load. A worn battery can cut out while it
//     still claims 30%, so this doesn't look at the percentage at all.
// They are critical, so zen shows them too; plugging in clears them.
Singleton {
    id: root

    readonly property int lowPct: 20
    readonly property int veryLowPct: 10
    readonly property real weakShare: 0.83       // of the design voltage: 9.6 of 11.58 V, ~3.2 V per cell
    readonly property int interval: 5000         // ms between voltage checks, on battery only

    readonly property var dev: UPower.displayDevice
    readonly property int pct: Math.round((dev?.percentage ?? 0) * ((dev?.percentage ?? 0) <= 1 ? 100 : 1))
    readonly property bool onBattery: UPower.onBattery
    readonly property string name: UPower.devices.values.find(d => d.isLaptopBattery)?.nativePath ?? ""
    readonly property string dir: name ? "/sys/class/power_supply/" + name : ""

    property real volts: 0                       // last reading; 0 = none yet
    property bool sagging: false                 // the voltage is too low right now
    property bool weak: false                    // it has been since the charger was unplugged

    property int told: 0                         // percentage warnings sent: 0, 1 (low), 2 (very low)

    function cards() { return [...Notify.cards, ...Notify.held].filter(n => n.appName === "Battery") }
    function say(title, body) {
        for (const n of cards()) n.dismiss()     // the newest replaces the one before
        Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "critical", title, body])
    }

    function checkCharge() {
        if (!onBattery || pct <= 0 || pct > lowPct) return       // 0 = not read yet
        const level = pct <= veryLowPct ? 2 : 1
        if (level <= told) return
        told = level
        say(level === 2 ? `Battery very low: ${pct}%` : `Battery low: ${pct}%`,
            level === 2 ? "Plug in now and save your work." : "Plug in soon.")
    }
    function checkVoltage() {
        const now = Number(voltage.text()) / 1e6, design = Number(designVoltage.text()) / 1e6
        if (!onBattery || !(now > 0) || !(design > 0)) return
        const under = now < design * weakShare
        const twice = under && sagging           // two readings in a row: not just a blip
        volts = now
        sagging = under
        if (!twice || weak) return
        weak = true
        say("Battery can't keep up",
            `The voltage dropped to ${now.toFixed(1)} V at ${pct}%. The laptop may switch off without warning: plug in and save your work.`)
    }

    onPctChanged: checkCharge()
    onOnBatteryChanged: {
        sagging = false
        if (onBattery) { checkCharge(); return }
        weak = false
        told = 0
        for (const n of cards()) n.dismiss()
    }
    Component.onCompleted: checkCharge()

    FileView { id: designVoltage; path: root.dir ? root.dir + "/voltage_min_design" : ""; blockLoading: true; printErrors: false }
    FileView { id: voltage; path: root.dir ? root.dir + "/voltage_now" : ""; printErrors: false; onLoaded: root.checkVoltage() }
    Timer {
        interval: root.interval
        running: root.onBattery && root.dir !== ""
        repeat: true
        onTriggered: voltage.reload()
    }
}
