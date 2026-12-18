import Quickshell
import Quickshell.Io
import QtQuick

// GPU, fans and power draw: sport's extra page of the telemetry strip
// (Strip.qml). Sampled every 2 s while the page is showing, and every `idleGap`
// otherwise, for the strip's GPU temperature alert.
//   GPU//▮▯▯▯▯12% 48°  FAN//▮▮▯▯▯2400  BAT//▮▯▯▯▯018W
// GPU: the NVIDIA card. Asking nvidia-smi wakes it and keeps it up for ~20 s,
//   so it is only asked when it is awake already, and while it's idle only
//   every `idleGap`, which leaves it time to fall asleep. Asleep: GPU//SLEEP.
// FAN: the fastest fan, in rpm.
// Power: on battery BAT, what the whole laptop draws; plugged in CHP, the
//   processor plus the GPU (the charger's total can't be read).
Rectangle {
    id: root
    property bool active: false                   // the page is showing

    property string gpuState: ""                  // "" = no NVIDIA card, else active / suspended / …
    property real gpuLoad: 0                      // 0..1
    property real gpuTemp: 0                      // °C; 0 = not read yet
    property real gpuWatts: 0
    property double gpuAsked: 0                   // when nvidia-smi last ran (ms)
    property real fan: -1                         // rpm; -1 = no sensor
    property real batteryWatts: -1                // -1 = not on battery
    property real chipWatts: -1

    readonly property int idleGap: 30000          // must stay above the card's ~20 s sleep delay
    readonly property int maxRpm: 6000            // full gauges
    readonly property int maxWatts: 150
    readonly property int warnC: 80
    readonly property int hotC: 87
    readonly property bool gpuAwake: gpuState === "active"
    readonly property real watts: batteryWatts >= 0 ? batteryWatts
        : chipWatts >= 0 ? chipWatts + (gpuAwake ? gpuWatts : 0) : -1

    implicitWidth: row.implicitWidth + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    color: "transparent"

    // "key value…" lines; $1 = 1 to ask nvidia-smi if the card is awake
    readonly property string script: `
        for d in /sys/bus/pci/devices/*; do
            read -r vendor < "$d/vendor"; [ "$vendor" = 0x10de ] || continue
            read -r class < "$d/class"; case "$class" in 0x03*) ;; *) continue ;; esac
            read -r state < "$d/power/runtime_status"
            echo "gpu $state"
            [ "$state" = active ] && [ "$1" = 1 ] && echo "smi $(timeout 3 nvidia-smi \\
                --query-gpu=utilization.gpu,temperature.gpu,power.draw --format=csv,noheader,nounits | head -1 | tr -d ,)"
            break
        done
        for h in /sys/class/hwmon/hwmon*; do
            for f in "$h"/fan*_input; do [ -r "$f" ] && echo "fan $(cat "$f" 2>/dev/null)"; done
            read -r name < "$h/name"
            [ "$name" = amdgpu ] && [ -r "$h/power1_input" ] && echo "chip $(cat "$h/power1_input")"
        done
        for b in /sys/class/power_supply/BAT*; do
            [ -r "$b/status" ] && read -r status < "$b/status" && [ "$status" = Discharging ] || continue
            if [ -r "$b/power_now" ]; then echo "battery $(cat "$b/power_now")"
            elif [ -r "$b/current_now" ]; then echo "battery $(( $(cat "$b/current_now") / 1000 * $(cat "$b/voltage_now") / 1000 ))"; fi
            break
        done`

    function read(text) {
        const rows = text.trim().split("\n").map(l => l.split(/\s+/))
        const all = k => rows.filter(r => r[0] === k).map(r => r.slice(1))
        const num = k => all(k).map(r => Math.abs(Number(r[0]))).filter(v => !isNaN(v))
        gpuState = all("gpu")[0]?.[0] ?? ""
        const smi = all("smi")[0]?.map(Number)
        if (smi) {
            gpuAsked = Date.now()
            if (!isNaN(smi[0])) gpuLoad = smi[0] / 100
            if (!isNaN(smi[1])) gpuTemp = smi[1]
            if (smi[2] < 250) gpuWatts = smi[2]   // just after waking it reports nonsense (590 W)
        }
        if (!gpuAwake) { gpuLoad = 0; gpuTemp = 0; gpuWatts = 0 }
        const fans = num("fan")
        fan = fans.length ? Math.max(...fans) : -1
        const chip = num("chip"), battery = num("battery")
        chipWatts = chip.length ? chip[0] / 1e6 : -1
        batteryWatts = battery.length ? battery[0] / 1e6 : -1
    }

    Process {
        id: sampler
        stdout: StdioCollector { onStreamFinished: root.read(this.text) }
    }
    function sample() {
        if (sampler.running) return
        const ask = gpuLoad > 0 || Date.now() - gpuAsked >= idleGap
        sampler.command = ["sh", "-c", script, "sh", ask ? "1" : "0"]
        sampler.running = true
    }
    onActiveChanged: if (active) sample()
    Timer {
        interval: root.active ? 2000 : root.idleGap
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.md
        SysStats.Stat {
            visible: root.gpuState !== ""
            prefix: "GPU//"
            icon: "gpu"; iconColor: Theme.iconCpu
            alert: root.gpuTemp >= root.warnC
            tone: root.gpuTemp >= root.hotC ? Theme.error : alert ? Theme.warning : Theme.fgMuted
            now: root.gpuLoad
            value: !root.gpuAwake ? "SLEEP"
                : `${Theme.pad(root.gpuLoad * 100)}% ${root.gpuTemp > 0 ? Theme.pad(root.gpuTemp) : "--"}°`
        }
        SysStats.Stat {
            visible: root.fan >= 0
            prefix: "FAN//"
            icon: "fan"; iconColor: Theme.iconTemp
            now: root.fan / root.maxRpm
            value: Theme.pad(root.fan, 4)
        }
        SysStats.Stat {
            visible: root.watts >= 0
            prefix: root.batteryWatts >= 0 ? "BAT//" : "CHP//"
            icon: "zap"; iconColor: Theme.iconPower
            now: root.watts / root.maxWatts
            value: `${Theme.pad(root.watts, 3)}W`
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: Quickshell.execDetached(["kitty", "--class", "btop", "-e", "btop"])
    }
}
