import Quickshell.Hyprland
import QtQuick

// Numbered workspace cells: active = filled secondary accent, occupied = outlined.
Row {
    id: root
    spacing: Theme.xs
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

            width: active ? Theme.barHeight : Theme.barHeight - Theme.sm
            height: Theme.barHeight - Theme.sm
            radius: Theme.radiusSm
            color: active ? Theme.accentAlt : (hover.containsMouse ? Theme.surfaceHi : "transparent")
            border.width: !active && occupied ? Theme.hairline : 0
            border.color: Theme.borderStrong
            Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.fast } }

            Text {
                anchors.centerIn: parent
                text: cell.wsId
                color: cell.active ? Theme.textOnAccent : (cell.occupied ? Theme.fg : Theme.fgFaint)
                font.family: Theme.fontUi
                font.pointSize: Theme.fontSm
                font.bold: cell.active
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
