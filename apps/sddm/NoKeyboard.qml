import QtQuick
import QtQuick.VirtualKeyboard

// SDDM turns on Qt's on-screen keyboard (InputMethod=qtvirtualkeyboard), and Qt
// opens a full-size one of its own as soon as the password is focused, unless
// the theme has a panel. This is that panel, never shown.
InputPanel {
    visible: false
    width: 1; height: 1
}
