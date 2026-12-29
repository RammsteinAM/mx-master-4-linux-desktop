import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

// MX Master 4 settings window: pages on the left, the current one on the right.
// "Config" is the C++ ConfigModel, "Daemon" the DaemonBridge, "Catalog" the
// ActionCatalog. Plain QtQuick Controls 2, no KDE Frameworks.
ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 700
    minimumWidth: 640
    minimumHeight: 480
    title: qsTr("MX Master 4 Settings")
    color: Theme.window

    property int page: 0

    function save() {
        if (Config.save())
            return true;
        saveError.open();
        return false;
    }

    Connections {
        target: Config
        function onSaved(daemonNeedsRestart) {
            if (daemonNeedsRestart)
                Daemon.restart();
            note.show(qsTr("Saved"));
        }
    }
    Connections {
        target: Daemon
        function onRestartFailed() {
            note.show(qsTr("Saved. Log out and back in to apply everything."));
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---- pages ----------------------------------------------------------
        Rectangle {
            Layout.fillHeight: true
            implicitWidth: 184
            color: Theme.side

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 2

                Text {
                    Layout.leftMargin: 10
                    Layout.topMargin: 12
                    Layout.bottomMargin: 14
                    text: "MX Master 4"
                    color: Theme.text
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Repeater {
                    model: [qsTr("Ring"), qsTr("Vibration"), qsTr("Thumb panel"), qsTr("Advanced")]
                    delegate: ItemDelegate {
                        id: tab
                        required property int index
                        required property string modelData
                        readonly property bool current: win.page === index
                        Layout.fillWidth: true
                        implicitHeight: 36
                        Accessible.name: modelData
                        onClicked: win.page = index
                        contentItem: Text {
                            verticalAlignment: Text.AlignVCenter
                            text: tab.modelData
                            color: tab.current ? "white" : Theme.text
                            font.pixelSize: 13
                            font.weight: tab.current ? Font.DemiBold : Font.Normal
                        }
                        background: Rectangle {
                            radius: 7
                            color: tab.current ? Theme.accent
                                               : tab.hovered ? Theme.line : "transparent"
                            border.width: tab.visualFocus ? 2 : 0
                            border.color: Theme.text
                        }
                    }
                }
                Item { Layout.fillHeight: true }
                RowLayout {
                    Layout.leftMargin: 10
                    Layout.bottomMargin: 6
                    spacing: 8
                    Rectangle {
                        implicitWidth: 8; implicitHeight: 8; radius: 4
                        color: Daemon.available ? Theme.good : Theme.control
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Daemon.available ? qsTr("Mouse connected")
                                               : qsTr("Not connected")
                        color: Theme.dim
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }

        // ---- current page + save bar -----------------------------------------
        ColumnLayout {
            spacing: 0
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: win.page
                RingPage {}
                VibrationPage {}
                ButtonPage {}
                AdvancedPage {}
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Config.dirty ? 56 : 0
                visible: implicitHeight > 0
                clip: true
                color: Theme.card
                Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Rectangle { width: parent.width; height: 1; color: Theme.line }
                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 28
                    anchors.rightMargin: 20
                    height: 56
                    spacing: 10
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("You have unsaved changes")
                        color: Theme.text
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    PushButton { text: qsTr("Discard"); onClicked: Config.revert() }
                    PushButton { text: qsTr("Save"); primary: true; onClicked: win.save() }
                }
            }
        }
    }

    Shortcut {
        sequences: [StandardKey.Save]
        enabled: Config.dirty
        onActivated: win.save()
    }

    // ---- short confirmation ------------------------------------------------
    Rectangle {
        id: note
        function show(message) {
            label.text = message;
            opacity = 1;
            hide.restart();
        }
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: label.implicitWidth + 32
        height: 36
        radius: 18
        color: Theme.dark ? "#eceef2" : "#23262d"
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Text {
            id: label
            anchors.centerIn: parent
            color: Theme.dark ? "#1c1f24" : "white"
            font.pixelSize: 13
        }
        Timer { id: hide; interval: 2600; onTriggered: note.opacity = 0 }
    }

    // ---- dialogs -----------------------------------------------------------
    onClosing: (close) => {
        if (Config.dirty) {
            close.accepted = false;
            closeDialog.open();
        }
    }

    MessageBox {
        id: closeDialog
        heading: qsTr("Save your changes?")
        body: qsTr("You have changes that aren't saved yet.")
        PushButton { text: qsTr("Cancel"); flatLook: true; onClicked: closeDialog.close() }
        PushButton {
            text: qsTr("Discard")
            onClicked: { Config.revert(); closeDialog.close(); win.close(); }
        }
        PushButton {
            text: qsTr("Save")
            primary: true
            onClicked: { closeDialog.close(); if (win.save()) win.close(); }
        }
    }
    MessageBox {
        id: saveError
        heading: qsTr("Couldn't save")
        body: qsTr("Check that you can write to %1.").arg(Config.configPath)
        PushButton { text: qsTr("OK"); primary: true; onClicked: saveError.close() }
    }
}
