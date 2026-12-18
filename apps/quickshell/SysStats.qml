import Quickshell
import Quickshell.Io
import QtQuick

// CPU, memory and CPU temperature, sampled every 2 s from /proc and the CPU's
// hwmon sensor. Lives on the Hardware page of the telemetry strip (Strip.qml),
// which handles left clicks; right click: btop.
//   zen:   CPU ⟋⟍ 12%   (micro-label, sparkline; temperature hidden below warn)
//   sport: SYS//▮▯▯▯▯06%  MEM::▮▮▯▯▯26%  THM//▮▮▯▯▯36°  (segmented gauges)
// Structure tone throughout; temperature turns warning at warnC, error at hotC.
Rectangle {
    id: root
    property var cpu: []
    property var mem: []
    property var temp: []                         // °C / 100 for the graph
    property real tempC: 0
    property var prevCpu: null                    // [busy, total] of the last sample
    readonly property int history: 30
    readonly property int warnC: 75
    readonly property int hotC: 85
    readonly property bool hot: tempC >= hotC
    readonly property bool warm: tempC >= warnC
    // shown on an explicit page: every stat, even the nominal temperature
    property bool showAll: false
    // abnormal: bubbles up to the strip's anchor when this page isn't shown
    readonly property bool alert: warm || last(cpu) >= 0.9 || last(mem) >= 0.9
    readonly property string alertText: warm ? `${Math.round(tempC)}°`
        : last(cpu) >= 0.9 ? `CPU ${Math.round(last(cpu) * 100)}%` : last(mem) >= 0.9 ? `MEM ${Math.round(last(mem) * 100)}%` : ""

    implicitWidth: row.implicitWidth + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    color: "transparent"

    function push(list, v) { const l = list.concat([v]); return l.length > history ? l.slice(-history) : l }
    function last(list) { return list.length ? list[list.length - 1] : 0 }

    // CPU sensor: k10temp (AMD) / coretemp (Intel) / zenpower, else the ACPI zone
    readonly property string sensorScript: `
        for d in /sys/class/hwmon/hwmon*; do
            case "$(cat "$d/name" 2>/dev/null)" in
                k10temp|coretemp|zenpower) t="$d/temp1_input"; break ;;
            esac
        done
        head -1 /proc/stat
        grep -E '^(MemTotal|MemAvailable):' /proc/meminfo
        cat "\${t:-/sys/class/thermal/thermal_zone0/temp}" 2>/dev/null || echo 0`

    Process {
        id: sampler
        command: ["sh", "-c", root.sensorScript]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n")
                // cpu  user nice system idle iowait irq softirq steal …
                const f = lines[0].trim().split(/\s+/).slice(1).map(Number)
                const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0)
                if (root.prevCpu) {
                    const dt = total - root.prevCpu[1]
                    root.cpu = root.push(root.cpu, dt > 0 ? 1 - (idle - root.prevCpu[0]) / dt : 0)
                }
                root.prevCpu = [idle, total]
                const kb = k => Number((lines.find(l => l.startsWith(k)) ?? "0 0").split(/\s+/)[1])
                root.mem = root.push(root.mem, 1 - kb("MemAvailable") / Math.max(1, kb("MemTotal")))
                root.tempC = Number(lines[lines.length - 1]) / 1000
                root.temp = root.push(root.temp, root.tempC / 100)
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: sampler.running = true }

    component Stat: Row {
        id: stat
        property string prefix
        property string icon
        property color iconColor: Theme.fgMuted
        property string value
        property var values: []
        property real now: 0                      // 0..1, for the HUD gauge
        property color tone: Theme.fgMuted
        property bool alert: false
        spacing: Theme.xs
        Icon {
            name: stat.icon
            tone: stat.alert ? stat.tone : stat.iconColor
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: Theme.sport                  // zen: the icon is the label
            text: stat.prefix
            color: Theme.fgFaint
            font.family: Theme.fontBar; font.pointSize: Theme.fontMicro
            font.weight: Font.Medium
            font.letterSpacing: Theme.microSpacing
            anchors.verticalCenter: parent.verticalCenter
        }
        Sparkline {
            visible: !Theme.blocks
            values: stat.values
            lineColor: stat.alert ? stat.tone : stat.iconColor   // the graph takes the module's hue
            opacity: stat.alert ? 1 : 0.75
            anchors.verticalCenter: parent.verticalCenter
        }
        Gauge {
            visible: Theme.blocks
            value: stat.now
            alert: stat.alert ? stat.tone : "transparent"
            anchors.verticalCenter: parent.verticalCenter
        }
        Readout {
            text: stat.value; color: stat.alert ? stat.tone : Theme.fg
            font.family: Theme.fontBar; font.pointSize: Theme.fontData
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.md
        Stat {
            prefix: Theme.sport ? "SYS//" : "CPU"
            icon: "cpu"; iconColor: Theme.iconCpu
            values: root.cpu; now: root.last(root.cpu)
            value: Theme.sport ? `${Theme.pad(root.last(root.cpu) * 100)}%` : `${Math.round(root.last(root.cpu) * 100)}%`
        }
        Stat {
            prefix: Theme.sport ? "MEM::" : "MEM"
            icon: "memory-stick"; iconColor: Theme.iconMem
            values: root.mem; now: root.last(root.mem)
            value: Theme.sport ? `${Theme.pad(root.last(root.mem) * 100)}%` : `${Math.round(root.last(root.mem) * 100)}%`
        }
        Stat {
            prefix: Theme.sport ? "THM//" : "TMP"
            icon: "thermometer"; iconColor: Theme.iconTemp
            visible: root.showAll || !Theme.hideIdle || root.warm   // nominal: hidden in zen
            alert: root.warm
            tone: root.hot ? Theme.error : root.warm ? Theme.warning : Theme.fgMuted
            values: root.temp; now: root.tempC / 100
            value: Theme.sport ? `${Theme.pad(root.tempC)}°` : `${Math.round(root.tempC)}°`
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: Quickshell.execDetached(["kitty", "--class", "btop", "-e", "btop"])
    }
}
