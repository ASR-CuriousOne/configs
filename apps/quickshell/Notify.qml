pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

// The desktop's notification server and its queue. Notifications.qml draws
// `cards`; Bell.qml counts `held` in the bar.
//   zen (mode.notify_hold): notifications are held silently; critical ones
//     still show at once
//   sport: everything shows
// Held ones come out oldest first, `maxVisible` at a time, when the mode
// stops holding or on request: click the bell, SUPER + N, or
// `quickshell ipc call notify release` (`clear` drops them).
Singleton {
    id: root

    readonly property int maxVisible: 3
    property var cards: []                       // on screen, oldest first
    property var held: []                        // waiting, oldest first
    property var arrived: ({})                   // notification id -> arrival time
    property bool releasing: false               // asked to show the held ones
    readonly property bool hold: Theme.notifyHold && !releasing
    onHoldChanged: fill()

    function critical(n) { return n?.urgency === NotificationUrgency.Critical }
    function show() { if (held.length) releasing = true }
    function clear() { for (const n of [...held]) n.dismiss() }

    // move held ones into the free places
    function fill() {
        while (!hold && held.length && cards.filter(n => !critical(n)).length < maxVisible) {
            const n = held[0]
            held = held.slice(1)
            cards = [...cards, n]
        }
        if (!held.length) releasing = false
    }
    // critical ones have their own places: they neither push out nor wait for others
    function add(n) {
        const urgent = critical(n)
        if (!urgent && (hold || held.length)) {
            held = [...held, n]
            fill()
            return
        }
        cards = [...cards, n]
        const same = cards.filter(o => critical(o) === urgent)
        for (const old of same.slice(0, -maxVisible)) old.expire()
    }
    function drop(n, id) {
        cards = cards.filter(o => o !== n)
        held = held.filter(o => o !== n)
        delete arrived[id]
        fill()
    }

    // app name -> the bar's category hue (media, browsers, chat, power, network, system)
    function hue(app) {
        const a = (app ?? "").toLowerCase()
        if (/spotify|mpv|vlc|celluloid|music|player/.test(a)) return Theme.iconMedia
        if (/firefox|zen|chrom|brave|networkmanager|nm-applet|blueman|bluetooth/.test(a)) return Theme.iconNet
        if (/discord|vesktop|telegram|signal|slack|whatsapp|element/.test(a)) return Theme.iconBt
        if (/battery|upower|power/.test(a)) return Theme.iconPower
        return Theme.iconCpu
    }

    NotificationServer {
        keepOnReload: false
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true               // held ones wait in the bar
        onNotification: n => {
            const id = n.id
            n.tracked = true
            root.arrived[id] = new Date()
            n.closed.connect(() => root.drop(n, id))
            root.add(n)
        }
    }

    IpcHandler {
        target: "notify"
        function release(): void { root.show() }     // not "show": the CLI takes that for `ipc show`
        function clear(): void { root.clear() }
        function status(): string { return `${root.cards.length} shown, ${root.held.length} held` }
    }
}
