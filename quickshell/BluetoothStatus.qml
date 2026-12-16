import Quickshell
import Quickshell.Bluetooth
import QtQuick

// Left click: show device name. Right click: bluetoothctl.
BarItem {
    id: root
    property bool showName: false
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var dev: Bluetooth.devices.values.find(d => d.connected) ?? null

    text: !adapter || !adapter.enabled ? "󰂲"
        : !dev ? "󰂯"
        : showName ? `${dev.name}  󰂱`
        : dev.batteryAvailable ? `${Math.round(dev.battery * 100)}%  󰂱` : "󰂱"
    textColor: !adapter || !adapter.enabled ? Theme.fgFaint : Theme.accentSoft
    tooltip: !adapter ? "No adapter"
        : Bluetooth.devices.values.filter(d => d.connected)
            .map(d => d.name + (d.batteryAvailable ? `  ${Math.round(d.battery * 100)}%` : "")).join("\n")
          || (adapter.enabled ? "No devices connected" : "Bluetooth off")
    onClicked: m => {
        if (m.button === Qt.RightButton) Quickshell.execDetached(["kitty", "-e", "bluetoothctl"])
        else showName = !showName
    }
}
