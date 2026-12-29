import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A scrolling page with a title.
Flickable {
    id: root
    property string title: ""
    property string intro: ""
    default property alias content: column.data

    contentWidth: width
    contentHeight: column.height + 48
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    ScrollBar.vertical: ScrollBar {}
    // Drag to scroll by touch only; with a mouse it would glide.
    interactive: !mouse.hovered
    HoverHandler {
        id: mouse
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    }
    DesktopScroll { view: root }

    ColumnLayout {
        id: column
        x: 28
        y: 24
        width: Math.min(root.width - 56, 760)
        spacing: 22

        ColumnLayout {
            spacing: 4
            Text {
                text: root.title
                color: Theme.text
                font.pixelSize: 21
                font.weight: Font.DemiBold
            }
            Text {
                visible: root.intro.length > 0
                Layout.fillWidth: true
                text: root.intro
                color: Theme.dim
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }
    }
}
