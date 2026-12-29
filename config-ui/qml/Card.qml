import QtQuick
import QtQuick.Layouts

// A titled group of rows on a card.
ColumnLayout {
    id: root
    property string title: ""
    property string hint: ""
    default property alias rows: body.data
    spacing: 8
    Layout.fillWidth: true

    Text {
        visible: root.title.length > 0
        text: root.title
        color: Theme.text
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }
    Text {
        visible: root.hint.length > 0
        Layout.fillWidth: true
        Layout.topMargin: -4
        text: root.hint
        color: Theme.dim
        font.pixelSize: 13
        wrapMode: Text.WordWrap
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: body.height + 8
        radius: 10
        color: Theme.card
        border.color: Theme.line

        ColumnLayout {
            id: body
            x: 14; y: 4
            width: parent.width - 28
            spacing: 0
        }
    }
}
