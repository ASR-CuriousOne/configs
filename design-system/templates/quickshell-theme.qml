// ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/quickshell-theme.qml
// Palette: {{ meta.name }}. Change tokens.toml and run `ds` (Quickshell hot-reloads).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string paletteName: "{{ meta.name }}"

    // ── colour roles
    readonly property color bg:           "{{ color.bg }}"
    readonly property color bgAlt:        "{{ color.bg_alt }}"
    readonly property color surface:      "{{ color.surface }}"
    readonly property color surfaceHi:    "{{ color.surface_hi }}"
    readonly property color border:       "{{ color.border }}"
    readonly property color borderStrong: "{{ color.border_strong }}"
    readonly property color fg:           "{{ color.fg }}"
    readonly property color fgMuted:      "{{ color.fg_muted }}"
    readonly property color fgFaint:      "{{ color.fg_faint }}"
    readonly property color fgStrong:     "{{ color.fg_strong }}"
    readonly property color accent:       "{{ color.accent }}"
    readonly property color accentSoft:   "{{ color.accent_soft }}"
    readonly property color accentAlt:    "{{ color.accent_alt }}"
    readonly property color textOnAccent:     "{{ color.on_accent }}"
    readonly property color selection:    "{{ color.selection }}"
    readonly property color info:         "{{ color.info }}"
    readonly property color success:      "{{ color.success }}"
    readonly property color warning:      "{{ color.warning }}"
    readonly property color error:        "{{ color.error }}"
    readonly property color hint:         "{{ color.hint }}"

    // ── composed surfaces
    readonly property color glassBg:      "{{ color.bg | argb:effect.glass }}"
    readonly property color barBg:        "{{ color.bg | argb:effect.bar_glass }}"
    readonly property bool barOutline:    {{ effect.bar_outline }}
    readonly property color popupBg:      "{{ color.surface | argb:0.97 }}"
    readonly property color accentLine:   "{{ color.accent | argb:effect.glow }}"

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
