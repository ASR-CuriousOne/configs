import Quickshell
import Quickshell.Io
import QtQuick

// Telemetry strip (left of the bar): one fixed footprint, three pages, like
// the display pages on a race car's steering wheel.
//   click:       cycle  Idle -> Hardware -> Connectivity
//   right click: btop on Hardware; nmtui / bluetoothctl on their readouts
// Alert bubbling: the Idle anchor is a hollow ◇ while everything is nominal and
// becomes a solid accent ◆ with the reason when something on a page you're not
// looking at is abnormal (hot CPU, CPU or memory ≥ 90%, network down).
Rectangle {
    id: root
    property int page: 0
    readonly property bool hwAlert: hw.alert
    readonly property bool netAlert: !(net.wired || net.wifi)
    readonly property bool alert: (page !== 1 && hwAlert) || (page !== 2 && netAlert)
    readonly property string alertText: page !== 1 && hwAlert ? hw.alertText
        : page !== 2 && netAlert ? (Theme.sport ? "NET[--]" : "NET DOWN") : ""
    readonly property bool hovered: mouse.containsMouse

    implicitWidth: Math.max(idlePage.implicitWidth, hw.implicitWidth, connPage.implicitWidth) + Theme.sm * 2
    implicitHeight: Theme.barHeight - Theme.xs * 2
    color: "transparent"

    Panel {                                    // hover plate (rounded / chamfered)
        anchors.fill: parent
        fill: root.hovered ? Theme.surfaceHi : "transparent"
        radius: Theme.radiusSm
        chamfer: Theme.chamferSm
    }
    Behavior on implicitWidth { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }

    component Page: Item {
        property int index
        anchors { left: parent.left; leftMargin: Theme.sm; verticalCenter: parent.verticalCenter }
        opacity: root.page === index ? 1 : 0
        visible: opacity > 0
        enabled: root.page === index
        Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
    }

    // ── 0: Idle — one quiet anchor; bubbles alerts from the other pages
    Page {
        index: 0
        implicitWidth: idlePage.implicitWidth
        implicitHeight: idlePage.implicitHeight
        Row {
            id: idlePage
            spacing: Theme.xs + 2
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.alert ? "◆" : "◇"
                color: root.alert ? Theme.accent : Theme.fgFaint
                font.family: Theme.fontBar; font.pointSize: Theme.fontData
                Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.sport ? (root.alert ? "SYS//ALRT" : "SYS//NOM") : "SYS"
                color: root.alert ? Theme.fg : Theme.fgFaint
                font.family: Theme.fontBar; font.pointSize: Theme.fontMicro
                font.weight: Font.Medium; font.letterSpacing: Theme.microSpacing
            }
            Readout {
                visible: root.alert
                anchors.verticalCenter: parent.verticalCenter
                text: root.alertText
                color: Theme.accent
                font.family: Theme.fontBar; font.pointSize: Theme.fontData
                font.weight: Font.DemiBold
            }
        }
    }

    // ── 1: Hardware
    Page {
        index: 1
        implicitWidth: hw.implicitWidth
        implicitHeight: hw.implicitHeight
        SysStats { id: hw; showAll: true; anchors.verticalCenter: parent.verticalCenter; x: -Theme.sm }
    }

    // ── 2: Connectivity (shown even when nominal: you asked for this page)
    Page {
        index: 2
        implicitWidth: connPage.implicitWidth
        implicitHeight: connPage.implicitHeight
        Row {
            id: connPage
            x: -Theme.sm
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            NetworkStatus { id: net; idle: false; hoverAccent: false }
            BluetoothStatus { idle: false; hoverAccent: false }
        }
    }

    // page ticks along the bottom edge: which page is showing
    Row {
        anchors { right: parent.right; rightMargin: Theme.sm; bottom: parent.bottom; bottomMargin: 1 }
        spacing: 3
        Repeater {
            model: 3
            Rectangle {
                required property int index
                width: index === root.page ? 10 : 4
                height: 2
                radius: Theme.radiusSm > 0 ? 1 : 0
                color: index === root.page ? Theme.fg : Theme.fgFaint
                opacity: root.hovered || root.page !== 0 ? 1 : 0.0
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
                Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            }
        }
    }

    // `quickshell ipc call strip next` (keybindable), `... strip page 1`
    IpcHandler {
        target: "strip"
        function next(): void { root.page = (root.page + 1) % 3 }
        function page(n: int): void { root.page = Math.max(0, Math.min(2, n)) }
    }

    // left click cycles; other buttons fall through to the readouts below
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.page = (root.page + 1) % 3
    }
}
