import Quickshell
import Quickshell.Networking
import QtQuick

// Click: nmtui.
// zen: NET off  (hidden while connected)  ·  sport: NET[82] / NET[ETH] / NET[--]
BarItem {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
    readonly property var net: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
    readonly property int strength: Math.round((net?.signalStrength ?? 0) * (net && net.signalStrength <= 1 ? 100 : 1))

    icon: wired ? "ethernet-port" : !wifi ? "wifi-off"
        : strength >= 75 ? "wifi" : strength >= 50 ? "wifi-high" : strength >= 25 ? "wifi-low" : "wifi-zero"
    iconColor: wired || wifi ? Theme.iconNet : Theme.error
    prefix: "NET"
    text: Theme.sport ? (wired ? "[ETH]" : wifi ? `[${Theme.pad(strength)}]` : "[--]")
                    : (wired ? "eth" : wifi ? `${strength}%` : "off")
    // connected = nominal (hidden in zen); disconnected = alert, in red
    idle: wired || wifi
    textColor: wired || wifi ? Theme.fg : Theme.error
    tooltip: wired ? `${wired.name}  (wired)`
        : wifi ? `${net?.name ?? "connected"}\n${wifi.name} · ${strength}%`
        : "Disconnected"
    onClicked: Quickshell.execDetached(["kitty", "-e", "nmtui"])
}
