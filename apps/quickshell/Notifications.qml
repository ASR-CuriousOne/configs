import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick

// Notifications (the desktop's notification server; replaces mako).
// Cards of the terminal's own glass (Theme.notifyBg = bg at kitty's opacity,
// blurred behind by the Hyprland layer rule), set apart by a light rim and a faint wash of the app's hue behind the header row (icon · app
// · time), then a bright title and a softer body. They slide in under the bar.
//   zen:   the windows' rounding (radius_md: corners line up), light rim, hue wash
//   sport: a chamfered plate outlined in the light accent, an uppercase
//          `APP //` header and a timer line that runs down
// Click: the default action (or dismiss) · right-click: dismiss · hover: pause.
PanelWindow {
    id: win

    readonly property int cardWidth: 380
    readonly property int timeout: 5000          // ms; critical ones stay
    readonly property int maxVisible: 3

    NotificationServer {
        id: server
        keepOnReload: false
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: false
        onNotification: n => {
            n.tracked = true
            win.live++
            n.closed.connect(() => win.live--)
            const all = server.trackedNotifications.values
            for (let i = 0; i < all.length - win.maxVisible; i++) all[i].expire()
        }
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

    screen: Quickshell.screens[0]
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusiveZone: 0                              // sits below the bar's zone, reserves nothing
    anchors { top: true; right: true }
    color: "transparent"
    // mapped only while there are cards (a count kept here: ListView.count
    // doesn't re-evaluate a window's visibility while it's unmapped)
    property int live: 0
    visible: live > 0
    // inset by the window gap plus the border width: a card sits just inside a
    // window's frame, so the frame's border stays unbroken around it
    readonly property int inset: Theme.gapOuter + Theme.borderWidth
    implicitWidth: cardWidth + inset
    implicitHeight: Math.max(1, list.contentHeight + inset + Theme.gapOuter)
    mask: Region { item: list }                   // clicks pass between and around cards

    ListView {
        id: list
        y: win.inset
        width: win.cardWidth
        height: contentHeight
        interactive: false
        spacing: Theme.sm
        model: server.trackedNotifications
        verticalLayoutDirection: ListView.BottomToTop     // newest on top

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal; easing.type: Theme.easing }
                NumberAnimation { property: "x"; from: 48; to: 0; duration: Theme.slow; easing.type: Theme.easing }
                NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.slow; easing.type: Theme.easing }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.InCubic }
                NumberAnimation { property: "x"; to: 64; duration: Theme.normal; easing.type: Easing.InCubic }
            }
        }
        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: Theme.normal; easing.type: Theme.easing }
        }

        delegate: Item {
            id: card
            required property var modelData
            readonly property var n: modelData
            readonly property bool critical: n?.urgency === NotificationUrgency.Critical
            readonly property color tone: critical ? Theme.error : win.hue(n?.appName)
            readonly property var defaultAction: (n?.actions ?? []).find(a => a.identifier === "default")
            readonly property var buttons: (n?.actions ?? []).filter(a => a.identifier !== "default")
            // an app icon sent as the picture (notify-send -i) is an icon, not a picture
            readonly property string img: n?.image ?? ""
            readonly property bool imgIsIcon: img.startsWith("image://icon/")
            readonly property string iconName: n?.appIcon || (imgIsIcon ? img.slice(13) : "")
            readonly property string iconSrc: !iconName ? ""
                : iconName.startsWith("/") ? "file://" + iconName
                : iconName.includes("://") ? iconName
                : Quickshell.iconPath(iconName, true)
            readonly property date born: new Date()
            property string age: "now"

            width: list.width
            height: content.implicitHeight + Theme.md * 2

            Timer {
                interval: 30000; repeat: true; running: true
                onTriggered: {
                    const m = Math.floor((Date.now() - card.born.getTime()) / 60000)
                    card.age = m < 1 ? "now" : m + "m"
                }
            }
            Timer {
                id: life
                interval: win.timeout
                running: !card.critical && !hover.hovered
                onTriggered: card.n?.expire()
            }
            HoverHandler { id: hover }
            TapHandler {
                acceptedButtons: Qt.LeftButton
                onTapped: card.defaultAction ? card.defaultAction.invoke() : card.n?.dismiss()
            }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: card.n?.dismiss() }

            // ── the card: a lighter material + rim
            Panel {
                id: plate
                anchors.fill: parent
                fill: hover.hovered ? Qt.lighter(Theme.notifyBg, 1.12) : Theme.notifyBg
                radius: Theme.radiusMd              // the windows' rounding: corners line up
                chamfer: Theme.chamferLg
                strokeWidth: Theme.hairline
                // zen: a light glass rim · sport: the plate's outline
                stroke: card.critical ? Theme.error
                      : Theme.sport ? Theme.accentSoft : Qt.alpha(Theme.fgStrong, 0.18)
            }
            // a faint wash of the app's hue behind the header, fading out by the
            // title (zen; sport's chamfered plate keeps its outline instead)
            Rectangle {
                visible: !Theme.sport
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.hairline
                height: Theme.md + 18 + Theme.md
                radius: Math.max(0, Theme.radiusMd - Theme.hairline)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(card.tone, 0.12) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // sport: the time left, as a line along the bottom edge
            Rectangle {
                visible: Theme.sport && !card.critical
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.bottomMargin: 1
                anchors.leftMargin: 1
                height: 2
                color: card.tone
                width: (parent.width - Theme.chamferLg - 2) * fill
                property real fill: 1
                NumberAnimation on fill {
                    from: 1; to: 0; duration: win.timeout
                    running: Theme.sport && !card.critical
                    paused: running && hover.hovered
                }
            }

            Row {
                id: content
                x: Theme.lg
                y: Theme.md
                width: parent.width - Theme.lg * 2
                spacing: Theme.md

                Column {
                    width: parent.width - (thumb.visible ? thumb.width + parent.spacing : 0)
                    spacing: Theme.xs

                    // header: icon · app · time
                    Item {
                        width: parent.width
                        height: 18
                        Item {
                            id: badge
                            width: 18; height: 18
                            anchors.verticalCenter: parent.verticalCenter
                            IconImage {
                                id: appIcon
                                anchors.fill: parent
                                source: card.iconSrc
                                visible: status === Image.Ready
                            }
                            Icon {
                                anchors.centerIn: parent
                                visible: !appIcon.visible
                                name: "bell"; size: 15; tone: card.tone
                            }
                        }
                        Text {
                            anchors.left: badge.right
                            anchors.leftMargin: Theme.sm
                            anchors.right: when.left
                            anchors.rightMargin: Theme.sm
                            anchors.verticalCenter: parent.verticalCenter
                            text: Theme.sport ? (card.n?.appName || "system").toUpperCase() + " //"
                                              : (card.n?.appName || "System")
                            color: card.tone
                            elide: Text.ElideRight
                            font.family: Theme.fontBar
                            font.pointSize: Theme.fontSm
                            font.weight: Font.Medium
                            font.letterSpacing: Theme.sport ? 1.2 : 0.2
                        }
                        Text {
                            id: when
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.critical ? (Theme.sport ? "URGENT" : "urgent") : card.age
                            color: card.critical ? Theme.error : Theme.fgFaint
                            font.family: Theme.fontBar
                            font.pointSize: Theme.fontSm
                            font.letterSpacing: Theme.sport ? 1.2 : 0
                        }
                    }

                    Item { width: 1; height: 2 }

                    Text {
                        width: parent.width
                        text: card.n?.summary ?? ""
                        visible: text.length > 0
                        color: Theme.fgStrong
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        font.family: Theme.fontBar
                        font.pointSize: Theme.fontLg
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: card.n?.body ?? ""
                        visible: text.length > 0
                        color: Theme.fgMuted
                        elide: Text.ElideRight
                        maximumLineCount: 3
                        wrapMode: Text.Wrap
                        textFormat: Text.StyledText
                        lineHeight: 1.15
                        font.family: Theme.fontBar
                        font.pointSize: Theme.fontMd
                    }

                    // action buttons
                    Row {
                        visible: card.buttons.length > 0
                        topPadding: Theme.xs
                        spacing: Theme.sm
                        Repeater {
                            model: card.buttons
                            delegate: Item {
                                id: btn
                                required property var modelData
                                width: label.implicitWidth + Theme.md * 2
                                height: label.implicitHeight + Theme.xs * 2 + 2
                                HoverHandler { id: bh }
                                TapHandler { onTapped: btn.modelData.invoke() }
                                Panel {
                                    anchors.fill: parent
                                    fill: bh.hovered ? Theme.selection : Qt.alpha(Theme.fgStrong, 0.07)
                                    radius: Theme.radiusMd
                                    chamfer: Theme.chamferSm
                                    strokeWidth: Theme.sport ? Theme.hairline : 0
                                    stroke: Theme.border
                                }
                                Text {
                                    id: label
                                    anchors.centerIn: parent
                                    text: Theme.sport ? btn.modelData.text.toUpperCase() : btn.modelData.text
                                    color: Theme.fg
                                    font.family: Theme.fontBar
                                    font.pointSize: Theme.fontSm
                                    font.letterSpacing: Theme.sport ? 1 : 0
                                }
                            }
                        }
                    }
                }

                // a picture the notification carries (album art, a screenshot, an avatar)
                ClippingRectangle {
                    id: thumb
                    visible: card.img.length > 0 && !card.imgIsIcon
                    width: 48; height: 48
                    radius: Theme.sport ? 0 : Theme.radiusLg
                    color: "transparent"
                    anchors.verticalCenter: parent.verticalCenter
                    Image {
                        anchors.fill: parent
                        source: thumb.visible ? card.img : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(96, 96)
                        asynchronous: true
                    }
                }
            }
        }
    }
}
