import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

// Edit the ring: pick an item on the preview, change it beside it.
SettingsPage {
    id: page
    title: qsTr("Ring")
    intro: qsTr("Tap the thumb panel to open the ring. Click an item below to change it.")

    property int selected: 0
    readonly property int maxItems: 12
    readonly property int count: Config.segments.length
    readonly property bool center: selected < 0 || count === 0
    // The selected item, the center in the same shape as a segment.
    readonly property var item: center
        ? { label: Config.centerLabel, icon: Config.centerIcon, command: Config.centerCommand }
        : Config.segments[Math.min(selected, count - 1)]

    function setLabel(text) {
        if (center) Config.centerLabel = text;
        else Config.setSegmentField(selected, "label", text);
    }
    function setIcon(text) {
        if (center) Config.centerIcon = text;
        else Config.setSegmentField(selected, "icon", text);
    }
    // An empty command is what makes an item do nothing.
    function setCommand(text) {
        if (center) {
            Config.centerCommand = text;
            return;
        }
        const index = selected;
        Config.setSegmentField(index, "command", text);
        Config.setSegmentField(index, "actionType", text.trim().length ? "command" : "noop");
    }

    GridLayout {
        Layout.fillWidth: true
        // Side by side when there is room, stacked in a narrow window.
        columns: page.width > 700 ? 2 : 1
        columnSpacing: 24
        rowSpacing: 20

        ColumnLayout {
            Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
            spacing: 10
            RingPreview {
                Layout.preferredWidth: 340
                Layout.preferredHeight: 340
                selected: page.center ? -1 : page.selected
                onPicked: (index) => page.selected = index
            }
            PushButton {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("Add item")
                enabled: page.count < page.maxItems
                onClicked: {
                    Config.addSegment();
                    page.selected = page.count - 1;
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: page.center ? qsTr("Center")
                        : qsTr("Item %1 of %2").arg(page.selected + 1).arg(page.count)
                    color: Theme.text
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                PushButton {
                    visible: !page.center && page.count > 1
                    flatLook: true
                    text: "↺"
                    font.pixelSize: 16
                    Accessible.name: qsTr("Move counterclockwise")
                    ToolTip.visible: hovered
                    ToolTip.delay: 500
                    ToolTip.text: Accessible.name
                    onClicked: {
                        const to = page.selected - 1;
                        if (to < 0) return;
                        Config.moveSegment(page.selected, to);
                        page.selected = to;
                    }
                    enabled: page.selected > 0
                }
                PushButton {
                    visible: !page.center && page.count > 1
                    flatLook: true
                    text: "↻"
                    font.pixelSize: 16
                    Accessible.name: qsTr("Move clockwise")
                    ToolTip.visible: hovered
                    ToolTip.delay: 500
                    ToolTip.text: Accessible.name
                    onClicked: {
                        const to = page.selected + 1;
                        if (to >= page.count) return;
                        Config.moveSegment(page.selected, to);
                        page.selected = to;
                    }
                    enabled: page.selected < page.count - 1
                }
            }

            PushButton {
                Layout.fillWidth: true
                primary: true
                text: qsTr("Choose an app or action…")
                onClicked: picker.open()
            }

            component Caption: Text {
                color: Theme.dim
                font.pixelSize: 12
            }
            ColumnLayout {
                spacing: 5
                Layout.fillWidth: true
                Caption { text: qsTr("Name") }
                Field {
                    Layout.fillWidth: true
                    name: qsTr("Name")
                    value: page.item.label
                    onEdited: (text) => page.setLabel(text)
                }
            }
            ColumnLayout {
                spacing: 5
                Layout.fillWidth: true
                Caption { text: qsTr("Icon") }
                RowLayout {
                    spacing: 8
                    Layout.fillWidth: true
                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34
                        radius: 7
                        color: Theme.card
                        border.color: Theme.line
                        Image {
                            id: iconPreview
                            anchors.centerIn: parent
                            width: 24; height: 24
                            sourceSize: Qt.size(width * Screen.devicePixelRatio,
                                                height * Screen.devicePixelRatio)
                            source: page.item.icon.length ? "image://icon/" + page.item.icon : ""
                            visible: status === Image.Ready && implicitWidth > 1
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !iconPreview.visible
                            text: "?"
                            color: Theme.dim
                        }
                    }
                    Field {
                        Layout.fillWidth: true
                        name: qsTr("Icon")
                        placeholderText: qsTr("Icon name or image file")
                        value: page.item.icon
                        onEdited: (text) => page.setIcon(text)
                    }
                }
            }
            ColumnLayout {
                spacing: 5
                Layout.fillWidth: true
                Caption { text: qsTr("Command") }
                Field {
                    Layout.fillWidth: true
                    name: qsTr("Command")
                    placeholderText: page.center ? qsTr("System monitor (default)")
                                                 : qsTr("Does nothing")
                    font.family: "monospace"
                    value: page.item.command
                    onEdited: (text) => page.setCommand(text)
                }
                Caption {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: qsTr("A program and its options. For anything that needs a "
                               + "shell (~, |, &&), use a script.")
                }
            }
            PushButton {
                visible: !page.center
                text: qsTr("Remove item")
                enabled: page.count > 1
                onClicked: {
                    const index = page.selected;
                    page.selected = Math.max(0, Math.min(index, page.count - 2));
                    Config.removeSegment(index);
                }
            }
        }
    }

    ActionPicker {
        id: picker
        onChosen: (entry) => {
            page.setLabel(entry.name);
            page.setIcon(entry.icon);
            page.setCommand(entry.command);
        }
    }
}
