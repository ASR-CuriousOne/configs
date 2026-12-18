import Quickshell
import Quickshell.Wayland
import QtQuick

// Floating top bar, aligned to the same outer gap as tiled windows.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; left: true; right: true }
    margins { top: Theme.gapOuter; left: Theme.gapOuter; right: Theme.gapOuter }
    implicitHeight: Theme.barHeight
    color: "transparent"

    Item {
        anchors.fill: parent

        Panel {
            anchors.fill: parent
            fill: Theme.barBg
            radius: Theme.radiusLg
            chamfer: Theme.chamferLg
            strokeWidth: Theme.barOutline ? Theme.hairline : 0
            stroke: Theme.borderStrong
        }

        Row {
            anchors { left: parent.left; leftMargin: Theme.xs; verticalCenter: parent.verticalCenter }
            spacing: Theme.xs
            Clock {}
            Media {}
            Strip {}
        }

        Workspaces { anchors.centerIn: parent }

        Row {
            anchors { right: parent.right; rightMargin: Theme.xs; verticalCenter: parent.verticalCenter }
            spacing: Theme.xs
            Record {}        // only while recording the screen
            Slot {}          // held notifications, night light, volume; takes over on any change
            Battery {}
        }
    }
}
