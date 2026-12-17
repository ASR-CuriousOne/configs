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

    Rectangle {
        anchors.fill: parent
        color: Theme.barBg
        radius: Theme.radiusLg
        border.width: Theme.barOutline ? Theme.hairline : 0
        border.color: Theme.borderStrong

        Row {
            anchors { left: parent.left; leftMargin: Theme.xs; verticalCenter: parent.verticalCenter }
            spacing: Theme.xs
            Clock {}
            Media {}
            SysStats {}
        }

        Workspaces { anchors.centerIn: parent }

        Row {
            anchors { right: parent.right; rightMargin: Theme.xs; verticalCenter: parent.verticalCenter }
            spacing: Theme.xs
            Gamma {}
            Volume {}
            BluetoothStatus {}
            NetworkStatus {}
            Battery {}
        }
    }
}
