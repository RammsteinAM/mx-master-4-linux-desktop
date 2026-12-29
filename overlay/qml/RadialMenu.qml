import QtQuick
import QtQuick.Window
import mx4 1.0

// Root overlay surface. Transparent, just larger than the centered ring. Pointer
// angle drives Radial.highlightFromAngle; release commits; Escape / outside
// click cancels (clicks beyond this window are handled in main.cpp). "Radial"
// is the RadialController context property from C++.
Rectangle {
    id: root
    color: "transparent"
    focus: true

    // Geometry of the ring. The space outside it is for the shadow.
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real innerRadius: 72
    readonly property real outerRadius: Math.min(width, height) / 2 - 34
    // Dead-zone radius: pointer inside this targets the center hub.
    readonly property real deadZone: innerRadius
    readonly property int count: Radial.segments.length
    readonly property real step: 360 / Math.max(1, count)
    readonly property int current: Radial.highlightedIndex
    readonly property bool crowded: count > 8 // smaller content, further out

    // --- colors: dark glass plus the desktop's own accent (AccentColor is a
    // context property from main.cpp) ----------------------------------------
    readonly property color accent: AccentColor
    readonly property color accentTop: Qt.lighter(accent, 1.14)
    readonly property color textColor: "#eef0f4"

    // Open animation driver (0 -> 1), replayed when a submenu opens.
    property real openProgress: 0.0
    NumberAnimation on openProgress {
        id: openAnimation
        from: 0.0; to: 1.0
        duration: 170
        easing.type: Easing.OutCubic
    }
    Connections {
        target: Radial
        function onMenuChanged() { openAnimation.restart(); }
    }

    // The whole ring scales/fades in.
    Item {
        id: ring
        anchors.fill: parent
        opacity: root.openProgress
        scale: 0.92 + 0.08 * root.openProgress

        // --- base disc ------------------------------------------------------
        RingShape {
            anchors.fill: parent
            outerRadius: root.outerRadius
            shadowSize: 30
            topColor: Qt.rgba(0.145, 0.155, 0.185, 0.96)
            bottomColor: Qt.rgba(0.085, 0.092, 0.115, 0.96)
            borderColor: Qt.rgba(1, 1, 1, 0.13)
        }

        // --- hairlines between segments (hidden beside the highlight) --------
        Repeater {
            model: root.count > 1 ? root.count : 0
            delegate: Item {
                required property int index
                x: root.cx; y: root.cy
                rotation: (index + 0.5) * root.step
                Rectangle {
                    readonly property bool besideCurrent: root.current >= 0
                        && (index === root.current
                            || (index + 1) % root.count === root.current)
                    width: 1
                    height: root.outerRadius - root.innerRadius - 34
                    x: -width / 2
                    y: -root.outerRadius + 17
                    antialiasing: true
                    color: "white"
                    opacity: besideCurrent ? 0 : 0.10
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }
            }
        }

        // --- highlight: one accent segment that glides between positions -----
        RingShape {
            id: highlight
            anchors.fill: parent
            innerRadius: root.innerRadius + 4
            outerRadius: root.outerRadius - 7
            sweep: root.step
            inset: 3.5
            cornerRadius: 13
            topColor: root.accentTop
            bottomColor: root.accent
            borderColor: Qt.rgba(1, 1, 1, 0.22)

            opacity: root.current >= 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 110 } }

            // Jump into place when appearing, glide the short way otherwise.
            property int shown: -1
            function follow() {
                const next = root.current;
                if (next >= 0) {
                    glide.enabled = shown >= 0;
                    rotation = next * root.step;
                }
                shown = next;
            }
            Behavior on rotation {
                id: glide
                RotationAnimation {
                    duration: 150
                    direction: RotationAnimation.Shortest
                    easing.type: Easing.OutCubic
                }
            }
            Connections {
                target: Radial
                function onHighlightChanged() { highlight.follow(); }
            }
        }

        // --- segments -------------------------------------------------------
        Repeater {
            model: Radial.segments
            delegate: Segment {
                required property int index
                required property var modelData

                angle: index * root.step
                radius: (root.innerRadius + root.outerRadius) / 2
                        + (root.crowded ? 16 : 2)
                // The straight distance between neighbours, minus a margin.
                maxWidth: root.count < 3 ? 120
                    : Math.min(112, 2 * radius * Math.sin(Math.PI / root.count) - 12)
                iconSize: root.crowded ? 28 : 36
                fontSize: root.crowded ? 11 : 13
                label: modelData.label
                iconName: modelData.icon
                highlighted: root.current === index
                textColor: root.textColor
            }
        }

        // --- center hub -----------------------------------------------------
        Item {
            id: hub
            readonly property bool active: Radial.centerHighlighted
                                           && !Radial.flickMode
            anchors.fill: parent

            RingShape {
                anchors.fill: parent
                outerRadius: root.innerRadius - 6
                topColor: Qt.rgba(0.23, 0.245, 0.29, 1)
                bottomColor: Qt.rgba(0.165, 0.175, 0.21, 1)
                borderColor: Qt.rgba(1, 1, 1, 0.12)
            }
            RingShape {
                anchors.fill: parent
                outerRadius: root.innerRadius - 6
                topColor: root.accentTop
                bottomColor: root.accent
                borderColor: Qt.rgba(1, 1, 1, 0.22)
                opacity: hub.active ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 110 } }
            }

            Column {
                anchors.centerIn: parent
                width: root.innerRadius * 2 - 36
                spacing: 5
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 34; height: 34
                    sourceSize: Qt.size(width * Screen.devicePixelRatio,
                                        height * Screen.devicePixelRatio)
                    source: Radial.centerIcon.length
                            ? ("image://theme/" + Radial.centerIcon) : ""
                    visible: !Radial.flickMode && status === Image.Ready
                             && implicitWidth > 1
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    lineHeight: 0.95
                    // While steering with a thumb-slide the center is not a
                    // target, so it explains the gesture instead.
                    text: !Radial.flickMode ? Radial.centerLabel
                        : root.current >= 0 ? qsTr("Release to pick")
                                            : qsTr("Slide to aim")
                    color: hub.active ? "white" : root.textColor
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
        }
    }

    // --- pointer tracking -------------------------------------------------
    MouseArea {
        id: tracker
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        function feed(px, py) {
            const dx = px - root.cx;
            const dy = py - root.cy;
            const radius = Math.sqrt(dx * dx + dy * dy);
            // Angle measured CW from 12 o'clock, in [0,360).
            let deg = Math.atan2(dx, -dy) * 180 / Math.PI;
            if (deg < 0) deg += 360;
            Radial.highlightFromAngle(deg, radius, root.deadZone);
        }

        onPositionChanged: (mouse) => feed(mouse.x, mouse.y)

        onReleased: (mouse) => {
            // A click outside the ring cancels; otherwise commit the highlight.
            const dx = mouse.x - root.cx;
            const dy = mouse.y - root.cy;
            const radius = Math.sqrt(dx * dx + dy * dy);
            if (radius > root.outerRadius + 20) {
                Radial.cancel();
            } else {
                Radial.commit();
            }
        }
    }

    // --- keyboard ---------------------------------------------------------
    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Escape:
            Radial.cancel();
            event.accepted = true;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            Radial.commit();
            event.accepted = true;
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
        case Qt.Key_Tab:
            Radial.highlightNext();
            event.accepted = true;
            break;
        case Qt.Key_Left:
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            Radial.highlightPrev();
            event.accepted = true;
            break;
        }
    }
}
