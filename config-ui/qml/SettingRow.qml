import QtQuick
import QtQuick.Layouts

// One setting: label (and optional explanation) left, its controls right.
RowLayout {
    id: root
    property string label: ""
    property string hint: ""
    default property alias controls: slot.data
    spacing: 16
    Layout.fillWidth: true
    Layout.minimumHeight: 46

    ColumnLayout {
        spacing: 2
        Layout.fillWidth: true
        Layout.topMargin: 7
        Layout.bottomMargin: 7
        Text {
            visible: root.label.length > 0
            Layout.fillWidth: true
            text: root.label
            color: Theme.text
            opacity: root.enabled ? 1 : 0.45
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }
        Text {
            visible: root.hint.length > 0
            Layout.fillWidth: true
            text: root.hint
            color: Theme.dim
            opacity: root.enabled ? 1 : 0.6
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }
    RowLayout {
        id: slot
        spacing: 12
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
    }
}
