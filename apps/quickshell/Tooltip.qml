import Quickshell
import QtQuick

// Small popup under a bar item. Same surface language as rofi/mako.
PopupWindow {
    id: tip
    required property Item target
    property string text: ""
    property bool shown: false

    anchor.item: target
    anchor.rect.width: target.width
    anchor.rect.height: target.height + Theme.md
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    visible: shown
    color: "transparent"
    implicitWidth: body.implicitWidth + Theme.md * 2
    implicitHeight: body.implicitHeight + Theme.sm * 2

    Rectangle {
        anchors.fill: parent
        color: Theme.popupBg
        radius: Theme.radiusLg
        border.width: Theme.hairline
        border.color: Theme.borderStrong
        Text {
            id: body
            anchors.centerIn: parent
            text: tip.text
            color: Theme.fg
            font.family: Theme.fontUi
            font.pointSize: Theme.fontSm
            lineHeight: 1.2
        }
    }
}
