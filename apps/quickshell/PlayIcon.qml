import QtQuick

// Play / pause, drawn (font glyphs like ‖ vary wildly between bar fonts).
// zen: soft ends · sport: square, inside a thin bracket frame.
Item {
    id: root
    property bool playing: false
    property color tone: Theme.fg
    readonly property int size: 10

    implicitWidth: Theme.sport ? size + 10 : size
    implicitHeight: size

    // sport: [ ] frame, square corners
    Rectangle {
        visible: Theme.sport
        anchors.centerIn: parent
        width: root.size + 8; height: root.size + 6
        color: "transparent"
        border.width: 1
        border.color: Theme.fgFaint
    }

    // pause: two bars
    Row {
        anchors.centerIn: parent
        spacing: 3
        opacity: root.playing ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Theme.easing } }
        Repeater {
            model: 2
            Rectangle {
                width: 3; height: root.size
                radius: Theme.sport ? 0 : 1
                color: root.tone
            }
        }
    }

    // play: triangle
    Canvas {
        id: tri
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: 1          // optical centre of a triangle
        width: root.size - 1; height: root.size
        opacity: root.playing ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Theme.easing } }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.beginPath()
            ctx.moveTo(0, 0); ctx.lineTo(width, height / 2); ctx.lineTo(0, height)
            ctx.closePath()
            ctx.fillStyle = root.tone
            ctx.lineJoin = Theme.sport ? "miter" : "round"
            ctx.lineWidth = Theme.sport ? 0 : 1.5
            ctx.strokeStyle = root.tone
            ctx.fill()
            if (!Theme.sport) ctx.stroke()
        }
        Connections {
            target: root
            function onToneChanged() { tri.requestPaint() }
        }
        Connections {
            target: Theme
            function onSportChanged() { tri.requestPaint() }
        }
    }
}
