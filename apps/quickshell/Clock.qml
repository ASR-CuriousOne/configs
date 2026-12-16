import Quickshell
import Quickshell.Io
import QtQuick

// Left click: calendar. Right click: toggle long date.
BarItem {
    id: root
    property bool long: false
    readonly property var barScreen: QsWindow.window?.screen ?? null
    SystemClock { id: clock; precision: SystemClock.Minutes }
    text: Qt.formatDateTime(clock.date, long ? "dddd, MMMM d, yyyy   HH:mm" : "HH:mm")
    textColor: Theme.fg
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
