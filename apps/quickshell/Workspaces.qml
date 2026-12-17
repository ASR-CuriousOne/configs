import Quickshell.Hyprland
import QtQuick

// Workspaces.
//   zen:   plain numbers; active = accent + a thin line under it,
//          occupied = text colour, empty = faint
//   sport: zero-padded and bracketed: [01] occupied, ·04· empty, ▶03◀ active
//   The accent marks focus only: the active workspace.
Row {
    id: root
    spacing: Theme.sport ? 2 : Theme.xs
    readonly property int activeId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1
    readonly property int count: Math.max(5, ...Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0 && id <= 10))

    // Hyprland 0.57+ (Lua config) takes Lua over IPC
    function go(target) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${JSON.stringify(target)} })`) }

    Repeater {
        model: root.count
        Rectangle {
            id: cell
            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: wsId === root.activeId
            readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === wsId && w.toplevels.values.length > 0)
            readonly property string label: !Theme.sport ? String(wsId)
                : active ? `▶${Theme.pad(wsId)}◀` : occupied ? `[${Theme.pad(wsId)}]` : `·${Theme.pad(wsId)}·`

            width: Math.max(Theme.barHeight - Theme.sm, num.implicitWidth + Theme.sm * 2)
            height: Theme.barHeight - Theme.sm
            radius: Theme.radiusSm
            color: hover.containsMouse ? Theme.surfaceHi : "transparent"
            Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }

            Text {
                id: num
                anchors.centerIn: parent
                text: cell.label
                color: cell.active ? Theme.accent : (cell.occupied ? Theme.fg : Theme.fgFaint)
                font.family: Theme.fontBar
                font.pointSize: Theme.fontSm
                font.features: { "tnum": 1 }
                font.bold: cell.active
                Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }
            }
            // telemetry: thin accent line under the active workspace
            Rectangle {
                visible: !Theme.sport
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                width: cell.active ? parent.width - Theme.sm : 0
                height: 2
                radius: 1
                color: Theme.accent
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go(cell.wsId)
            }
        }
    }

    WheelHandler {
        onWheel: e => root.go(e.angleDelta.y > 0 ? "e-1" : "e+1")
    }
}
