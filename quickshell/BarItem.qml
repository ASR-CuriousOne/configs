import QtQuick

// One clickable bar segment: label, hover highlight, optional tooltip.
Rectangle {
    id: root
    property string text: ""
    property color textColor: Theme.accentSoft
    property bool bold: false
    property string tooltip: ""
    property bool hoverAccent: true
    signal clicked(var mouse)
    signal doubleClicked(var mouse)
    signal scrolled(int direction)   // +1 up, -1 down
    readonly property bool hovered: mouse.containsMouse

    implicitWidth: label.implicitWidth + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    radius: Theme.radiusSm
    color: hovered ? Theme.surfaceHi : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.hovered && root.hoverAccent ? Theme.accentAlt : root.textColor
        font.family: Theme.fontUi
        font.pointSize: Theme.fontMd
        font.bold: root.bold
        Behavior on color { ColorAnimation { duration: Theme.fast } }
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
