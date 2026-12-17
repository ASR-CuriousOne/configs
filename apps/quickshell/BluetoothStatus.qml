import Quickshell
import Quickshell.Bluetooth
import QtQuick

// Left click: show device name. Right click: bluetoothctl.
// zen: BT 50%  (hidden with nothing connected)  ·  sport: BT[OK] / BT[50] / BT[--]
BarItem {
    id: root
    property bool showName: false
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var dev: Bluetooth.devices.values.find(d => d.connected) ?? null

    readonly property bool off: !adapter || !adapter.enabled
    idle: !dev
    icon: off ? "bluetooth-off" : dev ? "bluetooth-connected" : "bluetooth"
    iconColor: off ? Theme.fgFaint : Theme.iconBt
    prefix: "BT"
    text: Theme.sport
        ? (off ? "[OFF]" : !dev ? "[--]" : showName ? `[${dev.name}]`
           : dev.batteryAvailable ? `[${Theme.pad(dev.battery * 100)}]` : "[OK]")
        : (off ? "off" : !dev ? "on" : showName ? dev.name
           : dev.batteryAvailable ? `${Math.round(dev.battery * 100)}%` : "on")
    textColor: off ? Theme.fgFaint : Theme.fg
    tooltip: !adapter ? "No adapter"
        : Bluetooth.devices.values.filter(d => d.connected)
            .map(d => d.name + (d.batteryAvailable ? `  ${Math.round(d.battery * 100)}%` : "")).join("\n")
          || (adapter.enabled ? "No devices connected" : "Bluetooth off")
    onClicked: m => {
        if (m.button === Qt.RightButton) Quickshell.execDetached(["kitty", "-e", "bluetoothctl"])
        else showName = !showName
    }
}
