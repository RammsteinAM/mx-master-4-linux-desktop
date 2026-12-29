pragma Singleton
import QtQuick

// Colors and names used across the settings window. Follows the desktop's
// light/dark choice and accent color (DesktopDark, AccentColor from main.cpp).
QtObject {
    readonly property bool dark: DesktopDark
    readonly property color accent: AccentColor
    readonly property color window: dark ? "#1b1d22" : "#f3f4f6"
    readonly property color side: dark ? "#212329" : "#e9ebef"
    readonly property color card: dark ? "#26292f" : "#ffffff"
    readonly property color line: dark ? "#363a42" : "#dfe2e7"
    readonly property color field: dark ? "#1d1f24" : "#f7f8fa"
    readonly property color hover: dark ? "#30343b" : "#eef0f3"
    readonly property color control: dark ? "#4a4f59" : "#c3c8d0"
    readonly property color text: dark ? "#eceef2" : "#1c1f24"
    readonly property color dim: dark ? "#a2a8b3" : "#5d6470"
    readonly property color good: dark ? "#4cc38a" : "#218358"

    // Readable names for the firmware's vibration patterns.
    readonly property var patternNames: ({
        NONE: qsTr("Off"),
        SHARP_COLLISION: qsTr("Sharp tap"),
        DAMP_COLLISION: qsTr("Soft tap"),
        SUBTLE_COLLISION: qsTr("Light tap"),
        HAPPY_ALERT: qsTr("Happy"),
        ANGRY_ALERT: qsTr("Angry"),
        SHARP_STATE_CHANGE: qsTr("Sharp click"),
        DAMP_STATE_CHANGE: qsTr("Soft click"),
        COMPLETED: qsTr("Completed"),
        SQUARE: qsTr("Square"),
        WAVE: qsTr("Wave"),
        FIREWORK: qsTr("Firework"),
        MAD: qsTr("Mad"),
        KNOCK: qsTr("Knock"),
        JINGLE: qsTr("Jingle"),
        RINGING: qsTr("Ringing"),
        WHISPER_COLLISION: qsTr("Whisper")
    })
    function patternName(id) { return patternNames[id] || id; }
}
