import QtQuick
import QtQuick.Shapes
import "LucideIcons.js" as Lucide

// A Lucide line icon, drawn as vectors (crisp at any size; the colour animates).
//   Icon { name: "wifi"; tone: Theme.iconNet }
// zen: round caps and joins (Lucide's own look) · sport: square caps, mitred
// joins, the same outlines read sharper. Names: LucideIcons.js (tools/lucide.py).
Item {
    id: root
    property string name
    property color tone: Theme.fg
    property int size: 15
    property real stroke: 2                 // in Lucide's 24-unit grid
    Behavior on tone { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24; height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.tone
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: Theme.sport ? ShapePath.SquareCap : ShapePath.RoundCap
            joinStyle: Theme.sport ? ShapePath.MiterJoin : ShapePath.RoundJoin
            PathSvg { path: Lucide.paths[root.name] ?? "" }
        }
    }
}
