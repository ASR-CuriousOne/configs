import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls

// Calendar dropdown. While open, a transparent full-screen layer sits beneath it:
// any click outside the calendar (including on the clock again) closes it. Esc too.
Scope {
    id: pop
    required property Item target
    property var screen: null
    property bool shown: false
    property real leftPos: 0
    property date today: new Date()
    property int month: today.getMonth()
    property int year: today.getFullYear()

    function shift(n) {
        let m = month + n
        year += Math.floor(m / 12)
        month = ((m % 12) + 12) % 12
    }
    onShownChanged: if (shown) {
        today = new Date(); month = today.getMonth(); year = today.getFullYear()
        leftPos = Theme.gapOuter + target.mapToItem(null, 0, 0).x
    }

    // click-outside catcher (no blur rule for this namespace)
    PanelWindow {
        visible: pop.shown
        screen: pop.screen
        WlrLayershell.namespace: "quickshell-dismiss"
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: pop.shown = false
        }
    }

    PanelWindow {
        visible: pop.shown
        screen: pop.screen
        WlrLayershell.namespace: "quickshell-popup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: true }
        margins { top: Theme.gapOuter + Theme.barHeight + Theme.xs; left: pop.leftPos }
        implicitWidth: frame.implicitWidth
        implicitHeight: frame.implicitHeight
        color: "transparent"

        Item {
            id: frame
            implicitWidth: content.implicitWidth + Theme.md * 2
            implicitHeight: content.implicitHeight + Theme.md * 2
            Panel {
                anchors.fill: parent
                fill: Theme.popupBg
                radius: Theme.radiusLg
                chamfer: Theme.chamferLg
                strokeWidth: Theme.hairline
                stroke: Theme.borderStrong
            }
            focus: true
            Keys.onEscapePressed: pop.shown = false

            Column {
                id: content
                anchors.centerIn: parent
                spacing: Theme.sm

                Item {
                    width: grid.width
                    height: title.implicitHeight
                    Text {
                        id: title
                        anchors.centerIn: parent
                        text: Qt.locale().standaloneMonthName(pop.month) + " " + pop.year
                        color: Theme.fgStrong
                        font { family: Theme.fontUi; pointSize: Theme.fontMd; bold: true }
                    }
                    Text {
                        anchors.left: parent.left
                        text: "‹"; color: prev.containsMouse ? Theme.accent : Theme.fgMuted
                        font { family: Theme.fontUi; pointSize: Theme.fontLg }
                        MouseArea { id: prev; anchors.fill: parent; hoverEnabled: true; onClicked: pop.shift(-1) }
                    }
                    Text {
                        anchors.right: parent.right
                        text: "›"; color: next.containsMouse ? Theme.accent : Theme.fgMuted
                        font { family: Theme.fontUi; pointSize: Theme.fontLg }
                        MouseArea { id: next; anchors.fill: parent; hoverEnabled: true; onClicked: pop.shift(1) }
                    }
                }

                DayOfWeekRow {
                    width: grid.width
                    locale: grid.locale
                    delegate: Text {
                        required property string shortName
                        text: shortName.slice(0, 2)
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.accent
                        font { family: Theme.fontUi; pointSize: Theme.fontSm; bold: true }
                    }
                }

                MonthGrid {
                    id: grid
                    month: pop.month
                    year: pop.year
                    locale: Qt.locale()
                    spacing: Theme.xs
                    delegate: Rectangle {
                        required property var model
                        readonly property bool isToday: model.today
                        implicitWidth: 28
                        implicitHeight: 24
                        radius: Theme.radiusSm
                        color: isToday ? Theme.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: parent.model.day
                            color: parent.isToday ? Theme.textOnAccent
                                 : parent.model.month === grid.month ? Theme.fg : Theme.fgFaint
                            font { family: Theme.fontUi; pointSize: Theme.fontSm; bold: parent.isToday }
                        }
                    }
                    WheelHandler { onWheel: e => pop.shift(e.angleDelta.y > 0 ? -1 : 1) }
                }
            }
        }
    }
}
