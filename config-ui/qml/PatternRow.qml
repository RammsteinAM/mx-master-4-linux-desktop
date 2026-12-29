import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A setting whose value is a vibration pattern: a menu of the patterns this
// mouse can play, and a button that plays the chosen one on the mouse.
SettingRow {
    id: root
    property string value: ""
    property bool allowOff: false
    property alias patternEnabled: chooser.enabled
    signal edited(string pattern)

    // Patterns the firmware lacks are left out, unless one is currently set.
    readonly property var choices: {
        void Daemon.capabilities; // re-evaluate when the mouse connects
        const known = Config.waveformNames.filter(
            (name) => Daemon.supportedWaveform(name) || name === root.value);
        return allowOff ? ["NONE"].concat(known) : known;
    }

    RowLayout {
        id: chooser
        spacing: 6

        ComboBox {
            id: combo
            implicitWidth: 150
            implicitHeight: 32
            font.pixelSize: 13
            model: root.choices
            currentIndex: root.choices.indexOf(root.value)
            Accessible.name: root.label
            onActivated: (choice) => root.edited(root.choices[choice])

            contentItem: Text {
                leftPadding: 10
                rightPadding: 24
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: Theme.patternName(root.value)
                color: Theme.text
                opacity: combo.enabled ? 1 : 0.4
                font: combo.font
            }
            indicator: Text {
                x: combo.width - width - 10
                y: (combo.height - height) / 2 - 2
                text: "⌄"
                color: Theme.dim
                font.pixelSize: 14
            }
            background: Rectangle {
                radius: 7
                color: combo.hovered || combo.popup.visible ? Theme.hover : Theme.field
                border.width: combo.visualFocus ? 2 : 1
                border.color: combo.visualFocus ? Theme.accent : Theme.line
            }
            delegate: ItemDelegate {
                id: option
                required property int index
                required property string modelData
                width: ListView.view ? ListView.view.width : 0
                height: 32
                highlighted: combo.highlightedIndex === index
                contentItem: Text {
                    leftPadding: 4
                    verticalAlignment: Text.AlignVCenter
                    text: Theme.patternName(option.modelData)
                    color: Theme.text
                    font.pixelSize: 13
                    font.weight: option.modelData === root.value ? Font.DemiBold : Font.Normal
                }
                background: Rectangle {
                    radius: 5
                    color: option.highlighted ? Theme.hover : "transparent"
                }
            }
            popup: Popup {
                y: combo.height + 4
                width: combo.width
                height: Math.min(contentItem.implicitHeight + 8, 300)
                padding: 4
                contentItem: ListView {
                    id: patterns
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    // Drag to scroll by touch only; with a mouse it would glide.
                    interactive: !mouse.hovered
                    HoverHandler {
                        id: mouse
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    }
                    DesktopScroll { view: patterns }
                    implicitHeight: contentHeight
                    model: combo.popup.visible ? combo.delegateModel : null
                    currentIndex: combo.highlightedIndex
                }
                background: Rectangle {
                    radius: 8
                    color: Theme.card
                    border.color: Theme.line
                }
            }
        }
        PushButton {
            text: qsTr("Try")
            flatLook: true
            enabled: Daemon.available && root.value !== "NONE"
            Accessible.name: qsTr("Try %1").arg(root.label)
            onClicked: Daemon.playHaptic(root.value)
        }
    }
}
