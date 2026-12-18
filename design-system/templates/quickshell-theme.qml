// ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/quickshell-theme.qml
// Design tokens for the bar. Colours are not in this file: they come from
// theme.json (written by `ds` for the active palette), which is watched, so a
// theme switch fades the bar to the new colours instead of restarting it.
// This file only changes when tokens.toml does (then the bar restarts).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // ── colours: theme.json, re-read on every change
    property var c: ({})
    FileView {
        path: Quickshell.shellDir + "/theme.json"
        watchChanges: true
        blockLoading: true            // first read is synchronous: no grey flash at start
        onFileChanged: reload()
        onLoaded: {
            try { root.c = JSON.parse(text()) }
            catch (e) { console.warn("Theme: bad theme.json:", e) }
        }
    }
    readonly property int colorFade: {{ motion.theme | ms }}   // ms, matches the wallpaper transition

    readonly property string paletteName: c.paletteName ?? ""

    // ── mode (ds mode): how the bar reads. Also from theme.json, so a mode
    //    switch restyles the bar in place.
    readonly property string mode: c.mode ?? "zen"
    readonly property bool sport: mode === "sport"          // the HUD readouts
    readonly property bool blocks: (c.gauge ?? "") === "blocks"
    readonly property bool hideIdle: c.hideIdle ?? false
    readonly property bool notifyHold: c.notifyHold ?? false     // zen: hold notifications (Notify.qml)
    // motion (ms), per mode: calm in zen, taut in sport; never overshoots
    readonly property int fast: c.fast ?? 150
    readonly property int normal: c.normal ?? 250
    readonly property int slow: c.slow ?? 400
    readonly property int easing: ({ OutCubic: Easing.OutCubic, OutQuart: Easing.OutQuart,
                                     OutQuint: Easing.OutQuint, OutExpo: Easing.OutExpo })[c.easing] ?? Easing.OutCubic
    readonly property string fontBar: c.fontBar ?? "{{ font.ui }}"
    readonly property int radiusSm: c.radiusSm ?? 0
    readonly property int radiusMd: c.radiusMd ?? 0
    readonly property int radiusLg: c.radiusLg ?? 0
    readonly property int chamferSm: c.chamferSm ?? 0          // sport: 45° cuts
    readonly property int chamferLg: c.chamferLg ?? 0

    // segmented gauge: gauge(0.6, 5) -> "▮▮▮▯▯"
    function gauge(frac, n) {
        const k = Math.max(0, Math.min(n, Math.round(frac * n)))
        return "▮".repeat(k) + "▯".repeat(n - k)
    }
    // zero-padded number: pad(6) -> "06"
    function pad(v, n) { return String(Math.round(v)).padStart(n ?? 2, "0") }
    readonly property bool barOutline: c.barOutline ?? false
    property color bg: c.bg ?? "#808080"
    property color bgAlt: c.bgAlt ?? "#808080"
    property color surface: c.surface ?? "#808080"
    property color surfaceHi: c.surfaceHi ?? "#808080"
    property color border: c.border ?? "#808080"
    property color borderStrong: c.borderStrong ?? "#808080"
    property color fg: c.fg ?? "#808080"
    property color fgMuted: c.fgMuted ?? "#808080"
    property color fgFaint: c.fgFaint ?? "#808080"
    property color fgStrong: c.fgStrong ?? "#808080"
    property color accent: c.accent ?? "#808080"
    property color accentSoft: c.accentSoft ?? "#808080"
    property color accentAlt: c.accentAlt ?? "#808080"
    property color textOnAccent: c.textOnAccent ?? "#808080"
    property color selection: c.selection ?? "#808080"
    property color info: c.info ?? "#808080"
    property color success: c.success ?? "#808080"
    property color warning: c.warning ?? "#808080"
    property color error: c.error ?? "#808080"
    property color hint: c.hint ?? "#808080"
    property color iconLight: c.iconLight ?? "#808080"
    property color iconBright: c.iconBright ?? "#808080"
    property color iconAudio: c.iconAudio ?? "#808080"
    property color iconMedia: c.iconMedia ?? "#808080"
    property color iconBt: c.iconBt ?? "#808080"
    property color iconNet: c.iconNet ?? "#808080"
    property color iconPower: c.iconPower ?? "#808080"
    property color iconCpu: c.iconCpu ?? "#808080"
    property color iconMem: c.iconMem ?? "#808080"
    property color iconTemp: c.iconTemp ?? "#808080"
    property color glassBg: c.glassBg ?? "#808080"
    property color barBg: c.barBg ?? "#808080"
    property color popupBg: c.popupBg ?? "#808080"
    property color notifyBg: c.notifyBg ?? "#808080"
    property color accentLine: c.accentLine ?? "#808080"

    Behavior on bg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on bgAlt { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on surface { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on surfaceHi { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on border { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on borderStrong { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on fg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on fgMuted { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on fgFaint { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on fgStrong { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on accent { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on accentSoft { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on accentAlt { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on textOnAccent { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on selection { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on info { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on success { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on warning { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on error { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on hint { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconLight { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconBright { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconAudio { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconMedia { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconBt { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconNet { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconPower { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconCpu { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconMem { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on iconTemp { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on glassBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on barBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on popupBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on notifyBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on accentLine { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }

    // ── shape
    readonly property int borderWidth: {{ shape.border }}
    readonly property int hairline: {{ shape.hairline }}

    // ── spacing
    readonly property int xs: {{ space.xs }}
    readonly property int sm: {{ space.sm }}
    readonly property int md: {{ space.md }}
    readonly property int lg: {{ space.lg }}
    readonly property int xl: {{ space.xl }}
    readonly property int gapInner: {{ space.gap_inner }}
    readonly property int gapOuter: {{ space.gap_outer }}
    readonly property int barHeight: {{ space.bar_height }}

    // ── type (point sizes)
    readonly property string fontUi: "{{ font.ui }}"
    readonly property string fontMono: "{{ font.mono }}"
    readonly property real fontSm: {{ font.size_sm }}
    readonly property real fontMd: {{ font.size_md }}
    readonly property real fontLg: {{ font.size_lg }}
    // type tiers (see tokens.toml): data = live values, micro = labels
    readonly property real fontDisplay: {{ font.display }}
    readonly property real fontData: {{ font.data }}
    readonly property real fontMicro: {{ font.micro }}
    readonly property real microSpacing: {{ font.micro_spacing }}
}
