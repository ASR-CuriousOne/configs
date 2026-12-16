import QtQuick

// Tiny line graph of the last `samples` values (0..1): line + soft fill.
Canvas {
    id: root
    property var values: []
    property color lineColor: Theme.accentSoft
    property int samples: 30

    implicitWidth: 36
    implicitHeight: 14
    onValuesChanged: requestPaint()
    onLineColorChanged: requestPaint()             // follows theme fades

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const v = values.slice(-samples)
        if (v.length < 2) return
        const step = width / (samples - 1)
        const x0 = width - (v.length - 1) * step    // newest sample at the right edge
        const y = val => height - 1 - Math.max(0, Math.min(1, val)) * (height - 2)

        ctx.beginPath()
        ctx.moveTo(x0, y(v[0]))
        for (let i = 1; i < v.length; i++) ctx.lineTo(x0 + i * step, y(v[i]))
        ctx.lineWidth = 1.5
        ctx.strokeStyle = lineColor
        ctx.stroke()

        ctx.lineTo(x0 + (v.length - 1) * step, height)
        ctx.lineTo(x0, height)
        ctx.closePath()
        ctx.fillStyle = Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.18)
        ctx.fill()
    }
}
