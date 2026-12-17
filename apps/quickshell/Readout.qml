import QtQuick

// A live value (12%, 06:45, ▮▮▯ 040) whose width never jitters as digits
// change, in any font: room is reserved as if every digit were the font's
// widest one. Fonts with tabular figures (tnum) also get them switched on.
Text {
    id: t
    FontMetrics { id: fm; font: t.font }
    readonly property string widest: {
        fm.font.family; fm.font.pointSize; fm.font.weight   // re-measure on font change
        let best = "0", w = 0
        for (const d of "0123456789") { const a = fm.advanceWidth(d); if (a > w) { w = a; best = d } }
        return best
    }
    width: Math.max(implicitWidth, Math.ceil(fm.advanceWidth(text.replace(/[0-9]/g, widest))))
    horizontalAlignment: Text.AlignRight
    font.features: { "tnum": 1 }
}
