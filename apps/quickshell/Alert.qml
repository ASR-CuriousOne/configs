import QtQuick

// One thing the telemetry strip watches (Strip.qml). It fires only when `level`
// has been above 0 for `after` seconds, so spikes stay quiet, and clears after
// `settle` seconds of calm, so a value hovering at its limit doesn't flicker.
// Dismissed: stays quiet until it clears, or gets worse than it was.
Item {
    id: root
    property int level: 0                    // now: 0 fine, 1 warning, 2 critical
    property string text                     // short, for the bar
    property string detail                   // a line for the tooltip
    property int page: 1                     // the strip page that shows it
    property int after: 10
    property int settle: 6

    property int firing: 0                   // the level it is raised at; 0 = not raised
    property int dismissed: 0
    readonly property bool shown: firing > dismissed

    function dismiss() { dismissed = firing }
    function raise() { if (level > firing) firing = level }

    Timer {                                  // critical: at most 3 s
        interval: (root.level === 2 ? Math.min(3, root.after) : root.after) * 1000
        running: root.level > root.firing
        onTriggered: root.raise()
    }
    Timer {                                  // better for a while: step down, or clear
        interval: root.settle * 1000
        running: root.level < root.firing
        onTriggered: { root.firing = root.level; if (root.firing === 0) root.dismissed = 0 }
    }
}
