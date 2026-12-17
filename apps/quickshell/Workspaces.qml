import Quickshell.Hyprland
import QtQuick

// Workspaces.
//   zen:   shape-shifting dashes: · empty, ─ occupied, ━━ active (accent);
//          they morph as you switch. Hover shows the number.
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
            readonly property string label: active ? `▶${Theme.pad(wsId)}◀` : occupied ? `[${Theme.pad(wsId)}]` : `·${Theme.pad(wsId)}·`

            width: Theme.sport ? num.implicitWidth + Theme.sm * 2 : 30
            height: Theme.barHeight - Theme.sm
            color: "transparent"
            Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            Panel {
                anchors.fill: parent
                fill: hover.containsMouse ? Theme.surfaceHi : "transparent"
                radius: Theme.radiusSm
                chamfer: Theme.chamferSm
            }

            // sport: bracketed tag
            Text {
                id: num
                visible: Theme.sport
                anchors.centerIn: parent
                text: cell.label
                color: cell.active ? Theme.accent : (cell.occupied ? Theme.fg : Theme.fgFaint)
                font.family: Theme.fontBar
                font.pointSize: Theme.fontSm
                font.bold: cell.active
                font.features: { "tnum": 1 }
                Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }
            }
            // zen: the dash (· ─ ━━), or the number while hovered
            Rectangle {
                visible: !Theme.sport && !hover.containsMouse
                anchors.centerIn: parent
                width: cell.active ? 20 : cell.occupied ? 10 : 3
                height: cell.active ? 3 : cell.occupied ? 2 : 3
                radius: height / 2
                color: cell.active ? Theme.accent : cell.occupied ? Theme.fg : Theme.fgFaint
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
                Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
                Behavior on color { ColorAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            }
            Text {
                visible: !Theme.sport && hover.containsMouse
                anchors.centerIn: parent
                text: Theme.pad(cell.wsId)
                color: cell.active ? Theme.accent : Theme.fg
                font.family: Theme.fontBar
                font.pointSize: Theme.fontSm
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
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
