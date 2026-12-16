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
    property color glassBg: c.glassBg ?? "#808080"
    property color barBg: c.barBg ?? "#808080"
    property color popupBg: c.popupBg ?? "#808080"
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
    Behavior on glassBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on barBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on popupBg { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }
    Behavior on accentLine { ColorAnimation { duration: root.colorFade; easing.type: Easing.OutCubic } }

    // ── shape
    readonly property int radiusSm: {{ shape.radius_sm }}
    readonly property int radiusMd: {{ shape.radius_md }}
    readonly property int radiusLg: {{ shape.radius_lg }}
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

    // ── motion (ms)
    readonly property int fast: {{ motion.fast | ms }}
    readonly property int normal: {{ motion.normal | ms }}
    readonly property int slow: {{ motion.slow | ms }}
}
