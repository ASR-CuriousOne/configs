pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Night light: the screen turns warm in the evening and neutral again in the
// morning, slowly enough not to notice. Gamma.qml shows it in the bar;
// ~/.config/hypr/night.sh applies it and keeps the screen from getting darker.
Singleton {
    id: root

    // ── the schedule, in hours (19.5 = 19:30)
    readonly property real evening: 19          // starts getting warm
    readonly property real eveningFade: 1       // fully warm this much later
    readonly property real morning: 6.5         // starts going back
    readonly property real morningFade: 0.5

    // ── warmth, in kelvin (lower = warmer). Scrolling in the bar changes it, and
    //    it is remembered
    property int warmth: 4000
    readonly property int warmest: 2500         // below this white is mostly orange
    readonly property int coolest: 5500
    readonly property int neutral: 6500

    // turned on or off by hand (1 / 0), until the schedule next starts or ends
    property int byHand: -1
    readonly property real share: {             // 0 day .. 1 night
        const h = clock.hours + clock.minutes / 60
        const since = (from) => (h - from + 24) % 24
        const night = since(evening), day = since(morning)
        if (day < night) return Math.max(0, 1 - day / morningFade)     // morning came last
        return Math.min(1, night / eveningFade)
    }
    readonly property bool scheduled: share > 0
    onScheduledChanged: byHand = -1

    readonly property bool on: byHand < 0 ? scheduled : byHand > 0
    readonly property int temp: {
        const s = byHand < 0 ? share : byHand
        return Math.round((neutral - (neutral - warmth) * s) / 50) * 50
    }

    function toggle() { byHand = on ? 0 : 1 }
    function warmer(step) {                     // kelvin; negative = cooler
        if (!on) { if (step > 0) byHand = 1; return }
        const t = temp - step
        if (t > coolest && step < 0) { byHand = 0; return }
        warmth = Math.max(warmest, Math.min(coolest, t))
        byHand = 1
        saved.setText(String(warmth))
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ── apply: one at a time, always ending on the latest value
    property int applied: 0
    property bool ready: false                  // the remembered warmth is loaded
    onTempChanged: apply()
    function apply() {
        if (!ready || setter.running || applied === temp) return
        applied = temp
        setter.command = [Quickshell.env("HOME") + "/.config/hypr/night.sh", String(temp)]
        setter.running = true
    }
    Process { id: setter; onExited: root.apply() }

    FileView {
        id: saved
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/night-light-warmth"
        printErrors: false                      // not there until the first scroll
        onLoaded: {
            const k = parseInt(text())
            if (k >= root.warmest && k <= root.coolest) root.warmth = k
            root.ready = true
            root.apply()
        }
        onLoadFailed: { root.ready = true; root.apply() }
    }

    IpcHandler {
        target: "night"
        function toggle(): void { root.toggle() }
        function status(): string { return `${root.on ? "on" : "off"} ${root.temp}K, warmth ${root.warmth}K${root.byHand < 0 ? "" : ", by hand"}` }
    }
}
