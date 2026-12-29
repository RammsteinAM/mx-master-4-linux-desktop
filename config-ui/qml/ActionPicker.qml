import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

// Searchable list of ready-made actions and installed applications.
Popup {
    id: root
    signal chosen(var entry)

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(460, parent ? parent.width - 40 : 460)
    height: Math.min(560, parent ? parent.height - 40 : 560)
    modal: true
    focus: true
    padding: 14

    readonly property var matches: {
        if (!visible)
            return [];
        const words = search.text.toLowerCase().split(/\s+/).filter((w) => w.length);
        return Catalog.entries.filter((entry) => {
            const name = entry.name.toLowerCase();
            return words.every((word) => name.includes(word));
        });
    }
    function choose(index) {
        if (index < 0 || index >= matches.length)
            return;
        const entry = matches[index];
        close();
        chosen(entry);
    }

    onOpened: {
        search.clear();
        list.currentIndex = 0;
        list.positionViewAtBeginning();
        search.forceActiveFocus();
    }

    Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.4) }
    background: Rectangle {
        radius: 12
        color: Theme.window
        border.color: Theme.line
    }

    contentItem: ColumnLayout {
        spacing: 10
        Field {
            id: search
            Layout.fillWidth: true
            name: qsTr("Search")
            placeholderText: qsTr("Search apps and actions")
            onTextChanged: list.currentIndex = 0
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onReturnPressed: root.choose(list.currentIndex)
            Keys.onEnterPressed: root.choose(list.currentIndex)
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            // Drag to scroll by touch only; with a mouse it would glide.
            interactive: !mouse.hovered
            HoverHandler {
                id: mouse
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            }
            DesktopScroll { view: list }
            model: root.matches
            delegate: ItemDelegate {
                id: row
                required property int index
                required property var modelData
                // The first entry of each kind carries the heading above it.
                readonly property bool first: index === 0
                    || root.matches[index - 1].kind !== modelData.kind
                width: ListView.view.width
                height: first ? 68 : 40
                topPadding: first ? 28 : 0
                bottomPadding: 0
                highlighted: ListView.isCurrentItem
                onClicked: root.choose(index)
                Accessible.name: modelData.name
                contentItem: RowLayout {
                    spacing: 12
                    Item {
                        implicitWidth: 24; implicitHeight: 24
                        Image {
                            anchors.fill: parent
                            asynchronous: false
                            sourceSize: Qt.size(24 * Screen.devicePixelRatio,
                                                24 * Screen.devicePixelRatio)
                            source: row.modelData.icon.length
                                    ? "image://icon/" + row.modelData.icon : ""
                            visible: status === Image.Ready && implicitWidth > 1
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        color: Theme.text
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                }
                background: Item {
                    Text {
                        visible: row.first
                        x: 8; y: 7
                        text: row.modelData.kind === "action" ? qsTr("Actions") : qsTr("Apps")
                        color: Theme.dim
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        width: parent.width; height: 40
                        anchors.bottom: parent.bottom
                        radius: 7
                        color: row.highlighted ? Theme.line
                                               : row.hovered ? Theme.hover : "transparent"
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: list.count === 0
                text: qsTr("Nothing found")
                color: Theme.dim
                font.pixelSize: 13
            }
        }
    }
}
