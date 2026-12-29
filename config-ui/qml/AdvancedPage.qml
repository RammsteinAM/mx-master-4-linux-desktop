import QtQuick
import QtQuick.Layouts

// Settings few people need.
SettingsPage {
    title: qsTr("Advanced")

    Card {
        title: qsTr("Desktop events")
        SettingRow {
            label: qsTr("Pause vibrations")
            hint: qsTr("Silences desktop events without changing their settings.")
            Toggle {
                checked: Config.quietHours
                Accessible.name: qsTr("Pause vibrations")
                onToggled: Config.quietHours = checked
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        SettingRow {
            label: qsTr("Shortest time between vibrations")
            hint: qsTr("In seconds, up to 10. Desktop events that follow each other faster are "
                       + "skipped, so a burst of notifications feels like one. The button and "
                       + "ring are not affected.")
            Field {
                readonly property real longest: 10
                Layout.preferredWidth: 80
                name: qsTr("Shortest time between vibrations, in seconds")
                horizontalAlignment: Text.AlignRight
                validator: RegularExpressionValidator { regularExpression: /\d{0,2}([.,]\d{0,2})?/ }
                // Tidied up only when done, not under the user's cursor.
                value: activeFocus ? text : Config.debounceInterval.toFixed(2)
                onEdited: (text) => {
                    const seconds = parseFloat(text.replace(",", "."));
                    if (!isNaN(seconds))
                        Config.debounceInterval = Math.min(longest, seconds);
                }
            }
        }
    }
    Card {
        title: qsTr("Ring")
        SettingRow {
            label: qsTr("Menu to open")
            hint: qsTr("The id of a [radial:…] section in the settings file.")
            Field {
                Layout.preferredWidth: 180
                name: qsTr("Menu to open")
                value: Config.defaultMenu
                onEdited: (text) => Config.defaultMenu = text
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        SettingRow {
            label: qsTr("Ring program")
            hint: qsTr("Started when you first open the ring.")
            Field {
                Layout.preferredWidth: 280
                font.family: "monospace"
                name: qsTr("Ring program")
                value: Config.overlayCommand
                onEdited: (text) => Config.overlayCommand = text
            }
        }
    }
    Card {
        title: qsTr("Settings file")
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            text: Config.configPath
            color: Theme.dim
            font.pixelSize: 13
            wrapMode: Text.WrapAnywhere
        }
    }
}
