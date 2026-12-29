import QtQuick
import QtQuick.Controls

// Text box that shows `value` and reports typing through edited(). Assigning
// `value` never moves the cursor while the user types.
TextField {
    id: control
    property string value: ""
    property string name: ""
    signal edited(string text)

    onValueChanged: if (text !== value) text = value
    Component.onCompleted: text = value
    onTextEdited: control.edited(text)

    selectByMouse: true
    leftPadding: 10; rightPadding: 10
    topPadding: 7; bottomPadding: 7
    font.pixelSize: 13
    color: Theme.text
    placeholderTextColor: Theme.dim
    selectionColor: Theme.accent
    selectedTextColor: "white"
    Accessible.name: name

    background: Rectangle {
        radius: 7
        color: Theme.field
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? Theme.accent : Theme.line
    }
}
