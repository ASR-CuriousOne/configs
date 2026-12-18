import QtQuick

// A small MAX beside the volume while it is boosted past 100%: a micro-label in
// the warning tone that fades in, and takes no space when hidden.
Text {
    id: root
    property bool on: false
    visible: opacity > 0
    opacity: on ? 0.85 : 0
    text: "MAX"
    color: Theme.warning
    font.family: Theme.fontBar
    font.pointSize: Theme.fontMicro
    font.weight: Font.Medium
    font.letterSpacing: Theme.microSpacing
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Theme.easing } }
}
