import QtQuick
import QtQuick.Window
import mx4 1.0

// The ring as it will look, used to pick which item to edit. `selected` is a
// segment index, or -1 for the center.
Item {
    id: root
    property int selected: 0
    signal picked(int index)

    readonly property var segments: Config.segments
    readonly property int count: segments.length
    readonly property real step: 360 / Math.max(1, count)
    readonly property real innerRadius: width * 0.155
    readonly property real outerRadius: width / 2 - 18
    readonly property bool crowded: count > 8

    // Which item is under a point: index, -1 for the center, -2 for none.
    function itemAt(px, py) {
        const dx = px - width / 2, dy = py - height / 2;
        const distance = Math.sqrt(dx * dx + dy * dy);
        if (distance < innerRadius)
            return -1;
        if (distance > outerRadius || count === 0)
            return -2;
        const angle = (Math.atan2(dx, -dy) * 180 / Math.PI + 360) % 360;
        return Math.round(angle / step) % count;
    }

    component Glyph: Column {
        property string icon: ""
        property string label: ""
        property int size: 28
        spacing: 4
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.size; height: parent.size
            sourceSize: Qt.size(width * Screen.devicePixelRatio,
                                height * Screen.devicePixelRatio)
            source: parent.icon.length ? "image://ring/" + parent.icon : ""
            visible: status === Image.Ready && implicitWidth > 1
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.95
            text: parent.label
            color: "#eef0f4"
            font.pixelSize: root.crowded ? 9 : 11
            font.weight: Font.Medium
        }
    }

    RingShape {
        anchors.fill: parent
        outerRadius: root.outerRadius
        shadowSize: 15
        topColor: "#25282f"
        bottomColor: "#16181d"
        borderColor: Qt.rgba(1, 1, 1, 0.13)
    }
    Repeater {
        model: root.count > 1 ? root.count : 0
        delegate: Item {
            required property int index
            x: root.width / 2; y: root.height / 2
            rotation: (index + 0.5) * root.step
            Rectangle {
                width: 1
                height: root.outerRadius - root.innerRadius - 24
                y: -root.outerRadius + 12
                antialiasing: true
                color: "white"
                opacity: 0.1
            }
        }
    }

    component Wedge: RingShape {
        property int item: 0
        anchors.fill: parent
        innerRadius: root.innerRadius + 3
        outerRadius: root.outerRadius - 5
        sweep: root.step
        inset: 2.5
        cornerRadius: 9
        rotation: item * root.step
        visible: item >= 0 && item < root.count
    }
    Wedge {
        item: pointer.hovered
        opacity: item !== root.selected ? 0.09 : 0
        topColor: "white"
        bottomColor: "white"
    }
    Wedge {
        item: root.selected
        topColor: Qt.lighter(Theme.accent, 1.14)
        bottomColor: Theme.accent
        borderColor: Qt.rgba(1, 1, 1, 0.22)
    }

    Repeater {
        model: root.count
        delegate: Glyph {
            required property int index
            readonly property var item: root.segments[index] || ({})
            readonly property real angle: index * root.step * Math.PI / 180
            readonly property real distance: (root.innerRadius + root.outerRadius) / 2
                                             + (root.crowded ? 10 : 1)
            width: root.count < 3 ? 84
                : Math.min(80, 2 * distance * Math.sin(Math.PI / root.count) - 8)
            size: root.crowded ? 20 : 26
            icon: item.icon || ""
            label: item.label || ""
            // An item without a command does nothing: show it faded.
            opacity: item.actionType === "noop" ? 0.5 : 1
            x: root.width / 2 + distance * Math.sin(angle) - width / 2
            y: root.height / 2 - distance * Math.cos(angle) - height / 2
        }
    }

    // Center.
    RingShape {
        readonly property bool current: root.selected === -1
        anchors.fill: parent
        outerRadius: root.innerRadius - 4
        topColor: current ? Qt.lighter(Theme.accent, 1.14)
                          : pointer.hovered === -1 ? "#4a4e5a" : "#3b3f4a"
        bottomColor: current ? Theme.accent
                             : pointer.hovered === -1 ? "#3a3e48" : "#2a2d36"
        borderColor: Qt.rgba(1, 1, 1, 0.14)
    }
    Glyph {
        anchors.centerIn: parent
        width: root.innerRadius * 2 - 22
        size: 24
        icon: Config.centerIcon
        label: Config.centerLabel
    }

    MouseArea {
        id: pointer
        property int hovered: -2
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: hovered > -2 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: (mouse) => hovered = root.itemAt(mouse.x, mouse.y)
        onExited: hovered = -2
        onClicked: (mouse) => {
            const item = root.itemAt(mouse.x, mouse.y);
            if (item > -2)
                root.picked(item);
        }
    }

    // Keyboard: arrows go around the ring, C jumps to the center.
    activeFocusOnTab: true
    Accessible.role: Accessible.List
    Accessible.name: qsTr("Ring items")
    Keys.onPressed: (event) => {
        const forward = event.key === Qt.Key_Right || event.key === Qt.Key_Down;
        const back = event.key === Qt.Key_Left || event.key === Qt.Key_Up;
        if (event.key === Qt.Key_C)
            root.picked(-1);
        else if ((forward || back) && root.count > 0)
            root.picked(root.selected < 0 ? 0
                : (root.selected + (forward ? 1 : -1) + root.count) % root.count);
        else
            return;
        event.accepted = true;
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 6
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: root.activeFocus
    }
}
