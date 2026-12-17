import Quickshell
import QtQuick

// Small popup under a bar item. Same surface language as rofi and the launcher.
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

    Item {
        anchors.fill: parent
        Panel {
            anchors.fill: parent
            fill: Theme.popupBg
            radius: Theme.radiusLg
            chamfer: Theme.chamferLg
            strokeWidth: Theme.hairline
            stroke: Theme.borderStrong
        }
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
