import Quickshell
import Quickshell.Io
import QtQuick

// Audio visualizer: cava's bars, shaded from accent to accentAlt.
// Runs only while `active` (something is playing); hidden without cava.
Item {
    id: root
    property bool active: false
    property int bars: 12
    property var levels: []                     // 0..1 per bar
    readonly property bool hasData: levels.length > 0

    implicitWidth: hasData ? bars * 3 + (bars - 1) * 2 : 0
    implicitHeight: Theme.barHeight - Theme.xs * 2
    visible: hasData
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.normal } }

    Process {
        running: root.active
        // `exec` so stopping the Process stops cava; no cava -> no output -> hidden
        command: ["sh", "-c", "command -v cava >/dev/null && exec cava -p \"$1\"", "sh",
                  Quickshell.shellDir + "/cava.conf"]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").filter(s => s !== "").map(s => Math.min(1, parseInt(s) / 100))
                if (v.length) root.levels = v
            }
        }
        onRunningChanged: if (!running) root.levels = root.levels.map(() => 0)
    }

    Row {
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: root.bars
            Rectangle {
                required property int index
                readonly property real level: root.levels[index] ?? 0
                width: 3
                height: Math.max(2, level * (root.implicitHeight - 4))
                anchors.verticalCenter: parent.verticalCenter
                radius: 1
                // accent on the left, fading into the secondary accent on the right
                color: Qt.rgba(
                    Theme.accent.r + (Theme.accentAlt.r - Theme.accent.r) * index / (root.bars - 1),
                    Theme.accent.g + (Theme.accentAlt.g - Theme.accent.g) * index / (root.bars - 1),
                    Theme.accent.b + (Theme.accentAlt.b - Theme.accent.b) * index / (root.bars - 1), 1)
                Behavior on height { NumberAnimation { duration: 40 } }
            }
        }
    }
}
