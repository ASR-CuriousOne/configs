import QtQuick

// Segmented hardware gauge, drawn (not font glyphs, so it's crisp in any bar
// font): filled ticks in the foreground tone, empty ticks as faint outlines,
// and the top 20% of the scale ramps into the accent. `alert` overrides the
// fill colour (warning / error). `over` (0..1) is how far past full it is: the
// full gauge refills from the left in the warning tone (volume above 100%).
Row {
    id: root
    property real value: 0                 // 0..1
    property int segments: 5
    property real over: 0
    readonly property int overFilled: over > 0 ? Math.max(1, Math.round(Math.min(1, over) * segments)) : 0
    property color alert: "transparent"
    readonly property int filled: Math.round(Math.max(0, Math.min(1, value)) * segments)
    spacing: 2

    Repeater {
        model: root.segments
        Rectangle {
            required property int index
            readonly property bool lit: index < root.filled
            readonly property bool peak: index >= Math.floor(root.segments * 0.8)
            width: 4
            height: 9
            anchors.verticalCenter: parent.verticalCenter
            radius: Theme.radiusSm > 0 ? 1 : 0
            color: !lit ? "transparent"
                : root.alert.a > 0 ? root.alert
                : index < root.overFilled ? Theme.warning
                : peak ? Theme.accent : Theme.fg
            border.width: lit ? 0 : 1
            border.color: Theme.fgFaint
            Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }
        }
    }
}
