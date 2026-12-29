import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A short question or notice with buttons (the default children).
Popup {
    id: message
    property string heading: ""
    property string body: ""
    default property alias buttons: row.data
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 400
    modal: true
    focus: true
    padding: 20
    Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.4) }
    background: Rectangle { radius: 12; color: Theme.card; border.color: Theme.line }
    contentItem: ColumnLayout {
        spacing: 10
        Text {
            text: message.heading
            color: Theme.text
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        Text {
            Layout.fillWidth: true
            text: message.body
            color: Theme.dim
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }
        RowLayout {
            id: row
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: 8
            spacing: 8
        }
    }
}
