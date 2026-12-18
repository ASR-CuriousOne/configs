import QtQuick

// One clickable bar segment: icon / micro-label + live value, hover highlight, tooltip.
//   icon: a Lucide line icon in the module's own hue (Theme.icon*); in zen it
//   stands in for the micro-label, in sport it leads it (icon AUD 045)
//   micro-label (prefix): small, uppercase, spaced, structure tone: it recedes
//   value: data tier (semibold, full foreground), width-stable digits
// Accent is for focus only: hover; alerts set textColor to error/warning.
Rectangle {
    id: root
    property string icon: ""
    property color iconColor: Theme.fgMuted
    property string prefix: ""
    property color prefixColor: Theme.fgFaint
    property string text: ""
    property real gauge: -1          // 0..1 shows a segmented gauge before the value
    property real over: 0            // 0..1 past full: MAX after the value, the gauge refills
    property color textColor: Theme.fg
    property bool bold: false
    property string tooltip: ""
    property bool hoverAccent: true
    // shown: the module has something to show (e.g. a battery exists)
    // idle: nominal, nothing worth attention; hidden in modes with hide_idle (zen)
    property bool shown: true
    property bool idle: false
    signal clicked(var mouse)
    signal doubleClicked(var mouse)
    signal scrolled(int direction)   // +1 up, -1 down
    readonly property bool hovered: mouse.containsMouse

    visible: shown && !(Theme.hideIdle && idle)
    implicitWidth: row.implicitWidth + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    color: "transparent"

    Panel {                                    // hover plate (rounded / chamfered)
        anchors.fill: parent
        fill: root.hovered ? Theme.surfaceHi : "transparent"
        radius: Theme.radiusSm
        chamfer: Theme.chamferSm
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.xs + 2

        Icon {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            tone: root.iconColor
        }
        Text {
            visible: root.prefix !== "" && (Theme.sport || root.icon === "")
            anchors.verticalCenter: parent.verticalCenter
            text: root.prefix
            color: root.prefixColor
            font.family: Theme.fontBar
            font.pointSize: Theme.fontMicro
            font.weight: Font.Medium
            font.capitalization: Font.AllUppercase
            font.letterSpacing: Theme.microSpacing
        }
        Gauge {
            visible: root.gauge >= 0
            anchors.verticalCenter: parent.verticalCenter
            value: root.gauge
            over: root.over
            alert: root.textColor === Theme.error ? Theme.error : "transparent"
        }
        Readout {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.hovered && root.hoverAccent ? Theme.accent : root.textColor
            font.family: Theme.fontBar
            font.pointSize: Theme.fontData
            font.weight: root.bold ? Font.Bold : Font.DemiBold
            Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }
        }
        MaxTag { on: root.over > 0; anchors.verticalCenter: parent.verticalCenter }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => root.clicked(m)
        onDoubleClicked: m => root.doubleClicked(m)
        onWheel: w => root.scrolled(w.angleDelta.y > 0 ? 1 : -1)
    }

    Tooltip {
        target: root
        text: root.tooltip
        shown: root.hovered && root.tooltip !== ""
    }
}
