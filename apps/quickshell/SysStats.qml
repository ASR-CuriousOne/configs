import Quickshell
import Quickshell.Io
import QtQuick

// CPU, memory and CPU temperature: icon, live graph, value. Sampled every 2 s
// from /proc and the CPU's hwmon sensor. Click: btop.
Rectangle {
    id: root
    property var cpu: []
    property var mem: []
    property var temp: []                         // °C / 100 for the graph
    property real tempC: 0
    property var prevCpu: null                    // [busy, total] of the last sample
    readonly property int history: 30
    readonly property bool hovered: mouse.containsMouse
    readonly property bool hot: tempC >= 85

    implicitWidth: row.implicitWidth + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    radius: Theme.radiusSm
    color: hovered ? Theme.surfaceHi : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }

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
        property string icon
        property string value
        property var values
        property color tone
        spacing: Theme.xs
        Text {
            text: parent.icon; color: parent.tone
            font.family: Theme.fontUi; font.pointSize: Theme.fontMd
            anchors.verticalCenter: parent.verticalCenter
        }
        Sparkline { values: parent.values; lineColor: parent.tone; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: parent.value; color: Theme.fgMuted
            font.family: Theme.fontUi; font.pointSize: Theme.fontSm
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.md
        Stat { icon: "󰻠"; tone: Theme.accentSoft; values: root.cpu; value: `${Math.round(root.last(root.cpu) * 100)}%` }
        Stat { icon: "󰍛"; tone: Theme.accentAlt;  values: root.mem; value: `${Math.round(root.last(root.mem) * 100)}%` }
        Stat { icon: "󰔏"; tone: root.hot ? Theme.error : Theme.accent; values: root.temp; value: `${Math.round(root.tempC)}°` }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["kitty", "--class", "btop", "-e", "btop"])
    }

    Tooltip {
        target: root
        shown: root.hovered
        text: `CPU ${Math.round(root.last(root.cpu) * 100)}%  ·  memory ${Math.round(root.last(root.mem) * 100)}%  ·  ${root.tempC.toFixed(1)} °C\nclick: btop`
    }
}
