import QtQuick
import QtQuick.Controls

// The window's push button; `primary` fills it with the accent color.
Button {
    id: control
    property bool primary: false
    property bool flatLook: false

    leftPadding: 14; rightPadding: 14
    topPadding: 7; bottomPadding: 7
    font.pixelSize: 13
    font.weight: Font.Medium
    Accessible.name: text

    contentItem: Text {
        text: control.text
        font: control.font
        color: control.primary ? "white" : Theme.text
        opacity: control.enabled ? 1 : 0.4
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: 7
        color: control.primary
            ? Qt.darker(Theme.accent, control.down ? 1.18 : control.hovered ? 1.07 : 1)
            : control.down ? Theme.line
            : control.hovered ? Theme.hover
            : control.flatLook ? "transparent" : Theme.card
        opacity: control.enabled ? 1 : 0.5
        border.width: control.visualFocus ? 2 : control.primary || control.flatLook ? 0 : 1
        border.color: control.visualFocus ? Theme.text : Theme.line
    }
}
