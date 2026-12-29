import QtQuick
import QtQuick.Controls

// 0..100 % slider with its value beside it.
Item {
    id: root
    property int value: 0
    property string name: ""
    signal edited(int value)

    implicitWidth: 170
    implicitHeight: 24

    Slider {
        id: slider
        anchors.left: parent.left
        anchors.right: readout.left
        anchors.verticalCenter: parent.verticalCenter
        padding: 0
        from: 0; to: 100; stepSize: 1
        value: root.value
        Accessible.name: root.name
        onMoved: root.edited(Math.round(value))

        background: Rectangle {
            y: (slider.height - height) / 2
            width: slider.width; height: 4; radius: 2
            color: Theme.control
            opacity: slider.enabled ? 1 : 0.4
            Rectangle {
                width: slider.visualPosition * parent.width
                height: parent.height; radius: 2
                color: Theme.accent
            }
        }
        handle: Rectangle {
            x: slider.visualPosition * (slider.width - width)
            y: (slider.height - height) / 2
            implicitWidth: 16; implicitHeight: 16; radius: 8
            color: slider.enabled ? "white" : Theme.control
            border.width: slider.visualFocus ? 2 : 1
            border.color: slider.visualFocus ? Theme.text : Theme.control
        }
    }
    Text {
        id: readout
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        horizontalAlignment: Text.AlignRight
        text: root.value + "%"
        color: Theme.dim
        font.pixelSize: 12
        opacity: root.enabled ? 1 : 0.4
    }
}
