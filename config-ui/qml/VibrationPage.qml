import QtQuick
import QtQuick.Layouts

// When the mouse vibrates, and how.
SettingsPage {
    title: qsTr("Vibration")
    intro: Daemon.available
        ? qsTr("Press Try to feel a pattern on your mouse.")
        : qsTr("The background app isn't running, so patterns can't be tried right now.")

    Card {
        title: qsTr("Desktop events")

        SettingRow {
            label: qsTr("Vibrate for desktop events")
            Toggle {
                checked: Config.ambientEnabled
                Accessible.name: qsTr("Vibrate for desktop events")
                onToggled: Config.ambientEnabled = checked
            }
        }
        Repeater {
            model: Config.sources.length
            delegate: ColumnLayout {
                id: event
                required property int index
                readonly property var source: Config.sources[index]
                    || { kind: "", enabled: false, waveform: "", intensity: 0 }
                readonly property string label: ({
                    notification: qsTr("Notifications"),
                    focus: qsTr("Switching windows"),
                    sound: qsTr("Sounds")
                })[source.kind] || source.kind
                spacing: 0
                Layout.fillWidth: true
                visible: Config.ambientEnabled

                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
                PatternRow {
                    label: event.label
                    value: event.source.waveform
                    patternEnabled: event.source.enabled
                    onEdited: (pattern) => Config.setSourceWaveform(event.source.kind, pattern)
                    Toggle {
                        checked: event.source.enabled
                        Accessible.name: event.label
                        onToggled: Config.setSourceEnabled(event.source.kind, checked)
                    }
                }
                SettingRow {
                    visible: event.source.enabled
                    Layout.topMargin: -8
                    Layout.minimumHeight: 36
                    label: ""
                    hint: qsTr("Strength")
                    Strength {
                        Layout.preferredWidth: 220
                        name: qsTr("%1 strength").arg(event.label)
                        value: event.source.intensity
                        onEdited: (value) => Config.setSourceIntensity(event.source.kind, value)
                    }
                }
            }
        }
    }

    Card {
        title: qsTr("Button and ring")

        PatternRow {
            label: qsTr("Opening the ring")
            value: Config.triggerWaveform
            onEdited: (pattern) => Config.triggerWaveform = pattern
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        PatternRow {
            label: qsTr("Moving between items")
            allowOff: true
            value: Config.ringHoverWaveform
            onEdited: (pattern) => Config.ringHoverWaveform = pattern
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        PatternRow {
            label: qsTr("Choosing an item")
            allowOff: true
            value: Config.ringClickWaveform
            onEdited: (pattern) => Config.ringClickWaveform = pattern
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        PatternRow {
            label: qsTr("Closing without choosing")
            allowOff: true
            value: Config.ringCancelWaveform
            onEdited: (pattern) => Config.ringCancelWaveform = pattern
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        SettingRow {
            label: qsTr("Strength")
            Strength {
                Layout.preferredWidth: 220
                name: qsTr("Button and ring strength")
                value: Config.hapticLevel
                onEdited: (value) => {
                    Config.hapticLevel = value;
                    Daemon.setLevel(value); // felt with the next vibration
                }
            }
        }
    }
}
