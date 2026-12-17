import Quickshell.Hyprland
import QtQuick

// Workspaces.
//   zen:   app-aware. Each occupied workspace shows line icons of the apps in
//          it (terminal, browser, editor, files…, up to 3); empty ones are a
//          dot. The active one sits on a soft accent pill that glides from
//          workspace to workspace, its number and icons in the accent.
//   sport: zero-padded and bracketed: [01] occupied, ·04· empty, ▶03◀ active
//   The accent marks focus only: the active workspace.
Item {
    id: root
    readonly property int activeId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1
    readonly property int count: Math.max(5, ...Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0 && id <= 10))

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barHeight - Theme.sm

    // Hyprland 0.57+ (Lua config) takes Lua over IPC
    function go(target) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${JSON.stringify(target)} })`) }

    // app id / title -> Lucide icon (first match wins; extend freely)
    readonly property var appIcons: [
        [/nvim|vim|code|zed|jetbrains|idea|pycharm/i, "code"],      // checked against the title too
        [/kitty|alacritty|foot|wezterm|terminal/i, "square-terminal"],
        [/zen|firefox|chrom|brave|browser|qutebrowser/i, "globe"],
        [/dolphin|nautilus|thunar|yazi|files/i, "folder"],
        [/obsidian|libreoffice|okular|zathura|evince|writer|notes/i, "file-text"],
        [/discord|vesktop|telegram|signal|slack|whatsapp|element/i, "message-circle"],
        [/steam|lutris|heroic|game/i, "gamepad-2"],
        [/gimp|krita|inkscape|blender|figma/i, "pen-tool"],
        [/mpv|vlc|celluloid|spotify|youtube/i, "play"],
        [/image|imv|loupe|eog|feh/i, "image"],
        [/settings|pavucontrol|nm-connection|blueman|qt6ct/i, "settings"],
    ]
    function iconFor(t) {
        const id = t.wayland?.appId ?? t.lastIpcObject?.class ?? ""
        const title = t.title ?? ""
        // an editor running in a terminal counts as the editor
        if (/^(n?vim|hx|helix)\b/i.test(title)) return "code"
        for (const [re, icon] of appIcons) if (re.test(id)) return icon
        return "app-window"
    }
    function iconsOf(wsId) {
        const ws = Hyprland.workspaces.values.find(w => w.id === wsId)
        if (!ws) return []
        const seen = []
        for (const t of ws.toplevels.values) {
            const i = iconFor(t)
            if (!seen.includes(i)) seen.push(i)
        }
        return seen.slice(0, 3)
    }

    // zen: the gliding pill behind the active workspace
    Rectangle {
        id: pill
        visible: !Theme.sport
        // Aim at where the active cell *ends up*: cells resize as focus moves
        // (the active one shows its number), so following its live x would
        // restart the animation every frame when moving right. Summing the
        // cells' final widths gives one clean move, in step with the resizing.
        // (itemAt() doesn't notify: depend on count/activeId explicitly.)
        readonly property var layout: {
            cells.count; root.activeId
            let x = 0
            for (let i = 0; i < root.activeId - 1; i++) {
                const c = cells.itemAt(i)
                if (c) x += c.finalWidth + row.spacing
            }
            const t = cells.itemAt(root.activeId - 1)
            return { x: x, w: t ? t.finalWidth : 0 }
        }
        x: layout.x
        width: layout.w
        height: parent.height
        radius: Theme.radiusLg
        color: Qt.alpha(Theme.accent, 0.16)
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.35)
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
        Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
    }

    Row {
        id: row
        height: parent.height
        spacing: Theme.sport ? 2 : 3

        Repeater {
            id: cells
            model: root.count
            Item {
                id: cell
                required property int index
                readonly property int wsId: index + 1
                readonly property bool active: wsId === root.activeId
                readonly property var icons: root.iconsOf(wsId)
                readonly property bool occupied: icons.length > 0
                readonly property string label: active ? `▶${Theme.pad(wsId)}◀` : occupied ? `[${Theme.pad(wsId)}]` : `·${Theme.pad(wsId)}·`

                // the settled width (the pill aims at these); `width` animates to it
                readonly property real finalWidth: Theme.sport ? num.implicitWidth + Theme.sm * 2
                     : occupied || active ? zen.implicitWidth + Theme.sm * 2 + 2 : 22
                width: finalWidth
                height: row.height
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }

                Panel {
                    anchors.fill: parent
                    fill: hover.containsMouse && !(cell.active && !Theme.sport) ? Theme.surfaceHi : "transparent"
                    radius: Theme.radiusLg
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

                // zen: number (active or hovered) + app icons, or a dot when empty
                Row {
                    id: zen
                    visible: !Theme.sport
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        visible: cell.active || hover.containsMouse || !cell.occupied && hover.containsMouse
                        anchors.verticalCenter: parent.verticalCenter
                        text: cell.wsId
                        color: cell.active ? Theme.accent : Theme.fgMuted
                        font.family: Theme.fontBar
                        font.pointSize: Theme.fontSm
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                    Repeater {
                        model: cell.icons
                        Icon {
                            required property string modelData
                            anchors.verticalCenter: parent.verticalCenter
                            name: modelData
                            size: 14
                            tone: cell.active ? Theme.accent : hover.containsMouse ? Theme.fg : Theme.fgMuted
                        }
                    }
                    Rectangle {
                        visible: !cell.occupied && !cell.active && !hover.containsMouse
                        anchors.verticalCenter: parent.verticalCenter
                        width: 4; height: 4; radius: 2
                        color: Theme.fgFaint
                    }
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
    }

    WheelHandler {
        onWheel: e => root.go(e.angleDelta.y > 0 ? "e-1" : "e+1")
    }
}
