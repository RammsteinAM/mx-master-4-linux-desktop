import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Who handles the thumb panel: this app or Solaar.
SettingsPage {
    title: qsTr("Thumb panel")
    intro: qsTr("Tap the panel for the ring, or hold it for media controls.")

    Card {
        title: qsTr("Who handles the panel")

        Repeater {
            model: [
                { value: "auto", label: qsTr("Automatic"),
                  hint: qsTr("Solaar handles it while Solaar is running, this app otherwise.") },
                { value: "true", label: qsTr("This app"),
                  hint: qsTr("Works without setting anything up in Solaar.") },
                { value: "false", label: qsTr("Solaar"),
                  hint: qsTr("This app never takes over the panel.") }
            ]
            delegate: RadioButton {
                id: option
                required property int index
                required property var modelData
                Layout.fillWidth: true
                padding: 0
                topPadding: 9; bottomPadding: 9
                checked: Config.divertPanel === modelData.value
                Accessible.name: modelData.label
                onToggled: if (checked) Config.divertPanel = modelData.value

                indicator: Rectangle {
                    y: (option.height - height) / 2
                    implicitWidth: 18; implicitHeight: 18
                    radius: 9
                    color: option.checked ? Theme.accent : "transparent"
                    border.width: option.checked ? 0 : 2
                    border.color: option.visualFocus ? Theme.text : Theme.control
                    Rectangle {
                        anchors.centerIn: parent
                        width: 8; height: 8; radius: 4
                        color: "white"
                        visible: option.checked
                    }
                }
                contentItem: Column {
                    leftPadding: 32
                    spacing: 2
                    Text {
                        text: option.modelData.label
                        color: Theme.text
                        font.pixelSize: 13
                    }
                    Text {
                        width: option.width - 32
                        text: option.modelData.hint
                        color: Theme.dim
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    Card {
        visible: Config.divertPanel !== "true"
        title: qsTr("Setting up Solaar")
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 10
            Layout.bottomMargin: 10
            wrapMode: Text.WordWrap
            color: Theme.text
            font.pixelSize: 13
            lineHeight: 1.25
            text: qsTr("While Solaar handles the panel, open Solaar, select the mouse, and under "
                       + "Key/Button Diversion set Haptic to Diverted. Older versions list it as "
                       + "unknown:01A0. Choose Mouse Gestures instead, if offered, to also press "
                       + "and slide to an item.")
        }
    }
}
