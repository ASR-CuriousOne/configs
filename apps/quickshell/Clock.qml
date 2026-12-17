import Quickshell
import Quickshell.Io
import QtQuick

// Left click: calendar. Right click: toggle long date.
// zen: 18:55  ·  sport: T// 18:55  (long: 2026.12.17 // 18:55)
BarItem {
    id: root
    property bool long: false
    readonly property var barScreen: QsWindow.window?.screen ?? null
    SystemClock { id: clock; precision: SystemClock.Minutes }
    prefix: Theme.sport ? "T//" : ""
    text: Qt.formatDateTime(clock.date, long
        ? (Theme.sport ? "yyyy.MM.dd  //  HH:mm" : "dddd, MMMM d, yyyy   HH:mm") : "HH:mm")
    bold: true
    onClicked: m => {
        if (m.button === Qt.RightButton) long = !long
        else cal.shown = !cal.shown
    }
    IpcHandler {
        target: "calendar"
        function toggle(): void { cal.shown = !cal.shown }
        function close(): void { cal.shown = false }
    }
    CalendarPopup { id: cal; target: root; screen: root.barScreen }
}
