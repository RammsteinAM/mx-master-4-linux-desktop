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
            label: qsTr("Minimum gap")
            hint: qsTr("Seconds between two vibrations, so a burst feels like one.")
            Field {
                Layout.preferredWidth: 80
                name: qsTr("Minimum gap in seconds")
                horizontalAlignment: Text.AlignRight
                value: Config.debounceInterval.toFixed(2)
                validator: RegularExpressionValidator { regularExpression: /[01]?([.,]\d{0,2})?/ }
                onEditingFinished: {
                    const seconds = Number(text.replace(",", "."));
                    Config.debounceInterval = Math.max(0, Math.min(1, seconds || 0));
                    text = Config.debounceInterval.toFixed(2);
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
