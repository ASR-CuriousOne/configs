import Quickshell
import Quickshell.Io
import QtQuick

// Telemetry strip (left of the bar): one fixed footprint, three pages (four in sport), like
// the display pages on a race car's steering wheel.
//   click:       cycle  Idle -> Hardware -> Connectivity (-> Performance, sport)
//   right click: btop on Hardware and Performance; nmtui / bluetoothctl on their readouts
// Alerts: the Idle anchor is a hollow ◇ while all is well. Otherwise it is a
// solid ◆ in the alert's tone with the most serious one only, and +N for the
// others; what counts as an alert is in `alerts` below (see Alert.qml).
//   hover: all of them · click: go to the page of the one shown
//   right click on Idle: dismiss them until they clear or get worse
// On the other pages, the tick of a page with an alert takes its tone.
Rectangle {
    id: root
    property int page: 0
    readonly property int pages: Theme.sport ? 4 : 3
    onPagesChanged: if (page >= pages) page = 0

    // ── alerts, most serious first (then in the order listed)
    readonly property var alerts: [cpuTemp, gpuTemp, memory, network, cpuLoad]
        .filter(a => a.shown).sort((a, b) => b.firing - a.firing)
    readonly property var worst: alerts[0] ?? null
    function tone(level) { return level === 2 ? Theme.error : Theme.warning }
    function pageLevel(p) { return Math.max(0, ...alerts.filter(a => a.page === p).map(a => a.firing)) }
    function next() { page = page === 0 && worst ? worst.page : (page + 1) % pages }
    function dismiss() { for (const a of [...alerts]) a.dismiss() }

    readonly property real cpuNow: hw.last(hw.cpu)
    readonly property real memNow: hw.last(hw.mem)
    Alert {
        id: cpuTemp
        level: hw.hot ? 2 : hw.warm ? 1 : 0
        text: `CPU ${Math.round(hw.tempC)}°`
        detail: `CPU temperature ${Math.round(hw.tempC)}°`
    }
    Alert {
        id: gpuTemp
        level: perf.gpuTemp >= perf.hotC ? 2 : perf.gpuTemp >= perf.warnC ? 1 : 0
        text: `GPU ${Math.round(perf.gpuTemp)}°`
        detail: `GPU temperature ${Math.round(perf.gpuTemp)}°`
        page: root.pages > 3 ? 3 : 1
    }
    Alert {
        id: memory
        level: root.memNow >= 0.96 ? 2 : root.memNow >= 0.9 ? 1 : 0
        text: `MEM ${Math.round(root.memNow * 100)}%`
        detail: `Memory ${Math.round(root.memNow * 100)}% full`
    }
    Alert {
        id: network
        level: net.wired || net.wifi ? 0 : 1
        text: Theme.sport ? "NET[--]" : "NET DOWN"
        detail: "No network connection"
        page: 2
    }
    Alert {
        id: cpuLoad
        level: root.cpuNow >= 0.9 ? 1 : 0
        text: `CPU ${Math.round(root.cpuNow * 100)}%`
        detail: `CPU busy at ${Math.round(root.cpuNow * 100)}%`
    }

    readonly property bool hovered: mouse.containsMouse

    implicitWidth: Math.max(idlePage.implicitWidth, hw.implicitWidth, connPage.implicitWidth,
                            Theme.sport ? perf.implicitWidth : 0) + ticks.width + Theme.sm * 2   // the ticks get their own space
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
                text: root.worst ? "◆" : "◇"
                color: root.worst ? root.tone(root.worst.firing) : Theme.fgFaint
                font.family: Theme.fontBar; font.pointSize: Theme.fontData
                Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Theme.easing } }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.sport ? (root.worst ? "SYS//ALRT" : "SYS//NOM") : "SYS"
                color: root.worst ? Theme.fg : Theme.fgFaint
                font.family: Theme.fontBar; font.pointSize: Theme.fontMicro
                font.weight: Font.Medium; font.letterSpacing: Theme.microSpacing
            }
            Readout {
                visible: root.worst !== null
                anchors.verticalCenter: parent.verticalCenter
                text: root.worst?.text ?? ""
                color: root.worst ? root.tone(root.worst.firing) : Theme.fg
                font.family: Theme.fontBar; font.pointSize: Theme.fontData
                font.weight: Font.DemiBold
            }
            Text {                             // the others, as a count
                visible: root.alerts.length > 1
                anchors.verticalCenter: parent.verticalCenter
                text: `+${root.alerts.length - 1}`
                color: Theme.fgMuted
                font.family: Theme.fontBar; font.pointSize: Theme.fontMicro
                font.weight: Font.Medium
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

    // ── 3: Performance (sport only): GPU, fans, power draw
    Page {
        index: 3
        implicitWidth: perf.implicitWidth
        implicitHeight: perf.implicitHeight
        PerfStats { id: perf; active: root.page === 3; anchors.verticalCenter: parent.verticalCenter; x: -Theme.sm }
    }

    // page ticks along the bottom edge: which page is showing
    Row {
        id: ticks
        anchors { right: parent.right; rightMargin: Theme.sm; bottom: parent.bottom; bottomMargin: 1 }
        spacing: 3
        Repeater {
            model: root.pages
            Rectangle {
                required property int index
                readonly property int alertLevel: root.page !== 0 && index !== root.page ? root.pageLevel(index) : 0
                width: index === root.page ? 10 : 4
                height: 2
                radius: Theme.radiusSm > 0 ? 1 : 0
                color: alertLevel > 0 ? root.tone(alertLevel) : index === root.page ? Theme.fg : Theme.fgFaint
                opacity: root.hovered || root.page !== 0 ? 1 : 0.0
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
                Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Theme.easing } }
            }
        }
    }

    // `quickshell ipc call strip next` (keybindable), `... strip page 1`,
    // `... strip alerts` (what is raised), `... strip dismiss`
    IpcHandler {
        target: "strip"
        function next(): void { root.next() }
        function alerts(): string { return root.alerts.map(a => `${a.firing === 2 ? "critical" : "warning"}: ${a.detail}`).join("\n") || "none" }
        function dismiss(): void { root.dismiss() }
        function page(n: int): void { root.page = Math.max(0, Math.min(root.pages - 1, n)) }
    }

    // left click cycles; right click dismisses alerts on Idle, and falls through
    // to the readouts on the other pages
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: root.page === 0 ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => m.button === Qt.RightButton ? root.dismiss() : root.next()
    }
    Tooltip {
        target: root
        text: root.alerts.map(a => a.detail).join("\n")
        shown: root.hovered && root.page === 0 && root.worst !== null
    }
}
