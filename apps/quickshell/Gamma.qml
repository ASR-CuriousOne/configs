import QtQuick

// Night light in the bar (Night.qml does the work).
// Click: on / off, until the schedule next changes it. Scroll: warmer / cooler.
BarItem {
    id: root
    signal report(string label, string value, real frac)
    icon: "sun-moon"
    iconColor: Theme.iconLight
    prefix: "CCT"                                // correlated colour temperature, K
    text: String(Night.temp)
    tooltip: `Night light ${Night.on ? "on" : "off"}: click to turn it ${Night.on ? "off" : "on"}, scroll for warmth`

    function announce() {                        // gauge: how warm, neutral .. warmest
        report(Theme.sport ? "CCT" : "NIGHT LIGHT", Night.on ? `${Night.temp}K` : "OFF",
               (Night.neutral - Night.temp) / (Night.neutral - Night.warmest))
    }
    onClicked: { Night.toggle(); announce() }
    onScrolled: d => { Night.warmer(d > 0 ? -100 : 100); announce() }
}
