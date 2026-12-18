import QtQuick
import QtQuick.Shapes
import "LucideIcons.js" as Lucide

// SDDM login screen: the lock screen's layout (design-system/templates/hyprlock.conf,
// same sizes and positions) over its own picture.
//   centre:       the header text, lock mark, clock, date, password
//   bottom left:  user and session (click: the next one)
//   bottom right: suspend, reboot, power off
// Runs as the sddm user, before login: it can't read $HOME, so everything it
// needs is installed next to it (packages/sddm-theme.sh).
Rectangle {
    id: root
    width: 1920; height: 1080
    readonly property real u: height / 1080                 // the lock screen's pixels
    readonly property real pt: u * 4 / 3                    // … and points

    function c(key, fallback) { return config[key] || fallback }
    readonly property color bg: c("bg", "#05080e")
    readonly property color fg: c("fg", "#d8dee9")
    readonly property color muted: c("muted", "#9aa5b5")
    readonly property color faint: c("faint", "#66707f")
    readonly property color line: c("line", "#3b4656")
    readonly property color accent: c("accent", "#54acaf")
    readonly property color warning: c("warning", "#e0a050")
    readonly property color error: c("error", "#e06060")
    readonly property bool sport: c("mode", "zen") === "sport"
    readonly property int corner: Number(c("radius", "0"))
    readonly property string face: c("font", "Space Grotesk")

    property bool busy: false
    property bool failed: false
    property int user: Math.max(0, userModel.lastIndex)
    property int session: Math.max(0, sessionModel.lastIndex)
    property var now: new Date()

    color: bg
    Loader { source: "NoKeyboard.qml" }             // a Loader: no error without the Qt module
    FontLoader { source: "fonts/SpaceGrotesk.ttf" }
    FontLoader { source: "fonts/ChakraPetch-Regular.ttf" }
    FontLoader { source: "fonts/ChakraPetch-Medium.ttf" }

    // the models only speak through delegates
    Repeater { id: users; model: userModel; delegate: Item { required property string name } }
    Repeater { id: sessions; model: sessionModel; delegate: Item { required property string name } }
    readonly property string userName: users.count ? users.itemAt(Math.min(user, users.count - 1))?.name ?? "" : userModel.lastUser
    readonly property string sessionName: sessions.count ? sessions.itemAt(Math.min(session, sessions.count - 1))?.name ?? "" : ""

    function login() {
        if (busy || password.text === "") return
        busy = true; failed = false
        sddm.login(userName, password.text, session)
    }
    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; root.failed = true; password.text = ""; password.forceActiveFocus() }
        function onLoginSucceeded() { root.failed = false }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    component Label: Text {
        property real size: 13
        textFormat: Text.PlainText
        font.family: root.face
        font.pixelSize: Math.round(size * root.pt)
    }
    // at the lock screen's `position` (y up from the centre)
    component Centred: Label {
        property real up
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -up * root.u
    }
    component LineIcon: Item {
        id: icon
        property string name
        property color tone
        property real size: 18
        width: size * root.u; height: width
        Shape {
            width: 24; height: 24
            scale: icon.width / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: icon.tone; strokeWidth: 2; fillColor: "transparent"
                capStyle: root.sport ? ShapePath.SquareCap : ShapePath.RoundCap
                joinStyle: root.sport ? ShapePath.MiterJoin : ShapePath.RoundJoin
                PathSvg { path: Lucide.paths[icon.name] ?? "" }
            }
        }
    }

    Image {
        anchors.fill: parent
        source: config.Background ? Qt.resolvedUrl(config.Background) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
    }
    Rectangle { anchors.fill: parent; color: root.bg; opacity: Number(root.c("dim", "0.35")) }
    MouseArea { anchors.fill: parent; onClicked: password.forceActiveFocus() }

    // the header text, large, inside the top of the moon
    Centred { up: 322; size: 36; color: root.fg; text: config.HeaderText || "" }

    // ── centre, as on the lock screen
    LineIcon {
        name: "lock-keyhole"; tone: root.accent; size: 26
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -260 * root.u
    }
    Centred { up: 150; size: 96; color: root.fg; text: Qt.formatTime(root.now, "HH:mm") }
    Centred { up: 60; color: root.fg; text: Qt.locale().toString(root.now, root.c("date", "dddd  dd MMMM")).toUpperCase() }

    Rectangle {
        id: field
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 40 * root.u
        width: 300 * root.u; height: 46 * root.u
        radius: root.corner * root.u
        color: Qt.alpha(root.bg, 0.65)          // the lock screen's 0.45, for a sharp picture
        border.width: 1
        border.color: root.failed ? root.error : keyboard.capsLock ? root.warning
                    : root.busy || password.text !== "" ? root.accent : root.line
        Behavior on border.color { ColorAnimation { duration: 150 } }

        TextInput {
            id: password
            anchors { fill: parent; leftMargin: 16 * root.u; rightMargin: 16 * root.u }
            focus: true
            enabled: !root.busy
            clip: true
            echoMode: TextInput.Password
            passwordCharacter: "●"
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            color: root.fg
            selectionColor: root.accent
            font.family: root.face
            font.pixelSize: Math.round(10 * root.pt)
            font.letterSpacing: 4 * root.u
            cursorDelegate: Item {}
            onTextEdited: root.failed = false
            onAccepted: root.login()
            Component.onCompleted: forceActiveFocus()
        }
        Label {
            anchors.centerIn: parent
            visible: password.text === ""
            text: root.failed ? root.c("fail", "try again")
                : keyboard.capsLock ? "caps lock" : root.c("placeholder", "password")
            color: root.failed ? root.error : keyboard.capsLock ? root.warning : root.muted
        }
    }

    // ── corners
    Label {                                                  // sport: SYS//LOGIN
        anchors { left: parent.left; top: parent.top; leftMargin: 32 * root.u; topMargin: 28 * root.u }
        size: 11; color: root.faint
        text: root.c("status", "")
    }
    component Pick: Label {                                  // a name; click for the next one
        id: pick
        property int choices: 1
        signal next()
        size: 11
        color: choices > 1 && over.containsMouse ? root.fg : root.muted
        MouseArea {
            id: over
            anchors.fill: parent; anchors.margins: -8 * root.u
            enabled: pick.choices > 1
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { pick.next(); password.forceActiveFocus() }
        }
    }
    Row {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 32 * root.u; bottomMargin: 28 * root.u }
        spacing: 24 * root.u
        Pick {
            text: root.sport ? "USR//" + root.userName.toUpperCase() : root.userName
            choices: users.count
            onNext: root.user = (root.user + 1) % users.count
        }
        Pick {
            text: root.sport ? "SES//" + root.sessionName.toUpperCase() : root.sessionName
            choices: sessions.count
            onNext: root.session = (root.session + 1) % sessions.count
        }
    }
    component PowerButton: LineIcon {
        id: button
        signal pressed()
        tone: area.containsMouse ? root.fg : root.muted
        MouseArea {
            id: area
            anchors.fill: parent; anchors.margins: -10 * root.u
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.pressed()
        }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 32 * root.u; bottomMargin: 28 * root.u }
        spacing: 24 * root.u
        PowerButton { name: "moon"; visible: sddm.canSuspend; onPressed: sddm.suspend() }
        PowerButton { name: "rotate-cw"; visible: sddm.canReboot; onPressed: sddm.reboot() }
        PowerButton { name: "power"; visible: sddm.canPowerOff; onPressed: sddm.powerOff() }
    }
}
