import QtQuick

// Held notifications (zen holds all but critical ones; see Notify.qml).
// Hidden when there are none. Click: show them · right-click: clear them.
// zen: bell 3  ·  sport, while the missed ones come out: MSG [03]
BarItem {
    id: root
    readonly property var held: Notify.held
    readonly property var apps: {                // app -> how many
        const count = {}
        for (const n of held) {
            const app = n?.appName || "System"
            count[app] = (count[app] ?? 0) + 1
        }
        return count
    }

    shown: held.length > 0
    icon: "bell"
    iconColor: Notify.hue(held[held.length - 1]?.appName)      // the latest one's hue
    prefix: "MSG"
    text: Theme.sport ? `[${Theme.pad(held.length)}]` : `${held.length}`
    tooltip: Object.entries(apps).map(([app, n]) => n > 1 ? `${app} · ${n}` : app).join("\n")
    onClicked: m => m.button === Qt.LeftButton ? Notify.show() : Notify.clear()
}
