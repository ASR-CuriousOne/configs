import QtQuick
import QtQuick.Shapes

// Every bar surface (the bar, hover highlights, tooltips, the calendar).
//   zen:   a rounded rectangle (radius)
//   sport: a 45° chamfered panel: top-left and bottom-right corners cut
//          (`chamfer` px), square elsewhere, like a HUD readout plate
// fill/stroke animate, so hover and theme fades work the same in both.
Item {
    id: root
    property color fill: "transparent"
    property color stroke: "transparent"
    property real strokeWidth: 0
    property real radius: 0
    property real chamfer: 0
    Behavior on fill { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }

    Rectangle {
        visible: root.chamfer <= 0
        anchors.fill: parent
        color: root.fill
        radius: root.radius
        border.width: root.strokeWidth
        border.color: root.stroke
    }

    Shape {
        visible: root.chamfer > 0
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer     // antialiased edges
        ShapePath {
            id: path
            fillColor: root.fill
            strokeColor: root.strokeWidth > 0 ? root.stroke : "transparent"
            strokeWidth: Math.max(root.strokeWidth, 0.01)
            joinStyle: ShapePath.MiterJoin
            // inset by half the stroke so a hairline stays inside the item
            readonly property real i: root.strokeWidth / 2
            readonly property real c: Math.min(root.chamfer, root.height / 2)
            startX: path.c + path.i; startY: path.i
            PathLine { x: root.width - path.i; y: path.i }                  // top
            PathLine { x: root.width - path.i; y: root.height - path.c - path.i } // right
            PathLine { x: root.width - path.c - path.i; y: root.height - path.i } // ╲ cut
            PathLine { x: path.i; y: root.height - path.i }                 // bottom
            PathLine { x: path.i; y: path.c + path.i }                           // left
            PathLine { x: path.c + path.i; y: path.i }                           // ╲ cut
        }
    }
}
