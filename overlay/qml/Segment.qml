import QtQuick
import QtQuick.Window

// Icon + label of one ring segment, centered on the segment's middle. The ring
// and the moving highlight behind it are drawn by RadialMenu.
Item {
    id: seg

    // --- inputs -----------------------------------------------------------
    property real angle: 0         // middle of the segment, degrees CW from top
    property real radius: 150      // distance of the content from the center
    property real maxWidth: 100    // room for the label at that radius
    property int iconSize: 34
    property int fontSize: 13
    property bool highlighted: false
    property color textColor: "white"
    property color highlightedTextColor: "white"
    property string label: ""
    property string iconName: ""

    readonly property real rad: angle * Math.PI / 180.0
    x: parent.width / 2 + radius * Math.sin(rad)
    y: parent.height / 2 - radius * Math.cos(rad)

    Column {
        anchors.centerIn: parent
        width: seg.maxWidth
        spacing: 6
        scale: seg.highlighted ? 1.06 : 1.0
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: seg.iconSize; height: seg.iconSize
            // Ask for the exact device size: a rescaled icon looks blurry.
            sourceSize: Qt.size(width * Screen.devicePixelRatio,
                                height * Screen.devicePixelRatio)
            source: seg.iconName.length ? ("image://theme/" + seg.iconName) : ""
            // A missing icon is a 1px placeholder: hide it so the label centers.
            visible: status === Image.Ready && implicitWidth > 1
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.95
            text: seg.label
            color: seg.highlighted ? seg.highlightedTextColor : seg.textColor
            font.pixelSize: seg.fontSize
            font.weight: Font.Medium
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }
}
