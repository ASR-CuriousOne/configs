import Quickshell
import Quickshell.Networking
import QtQuick

// Click: nmtui.
BarItem {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
    readonly property var net: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
    readonly property int strength: Math.round((net?.signalStrength ?? 0) * (net && net.signalStrength <= 1 ? 100 : 1))

    text: wired ? "󰈀" : !wifi ? "󰤮" : strength > 75 ? "󰤨" : strength > 50 ? "󰤥" : strength > 25 ? "󰤢" : "󰤟"
    textColor: wired || wifi ? Theme.accentSoft : Theme.fgFaint
    tooltip: wired ? `${wired.name}  (wired)`
        : wifi ? `${net?.name ?? "connected"}\n${wifi.name} · ${strength}%`
        : "Disconnected"
    onClicked: Quickshell.execDetached(["kitty", "-e", "nmtui"])
}
