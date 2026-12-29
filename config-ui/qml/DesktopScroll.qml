import QtQuick

// Makes a Flickable's wheel scroll like a desktop list: by the wheel's own
// distance, stopping when the wheel stops. By default Qt keeps gliding, as on a
// touchscreen. Declare one inside the Flickable and point `view` at it.
WheelHandler {
    required property Flickable view
    readonly property real lineHeight: 24

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    target: null // moves the view itself, below

    onWheel: (wheel) => {
        // A touchpad reports pixels; a wheel reports 120 units per notch, less
        // for high-resolution wheels.
        const distance = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y
            : wheel.angleDelta.y / 120 * Qt.styleHints.wheelScrollLines * lineHeight;
        const top = view.originY;
        const bottom = Math.max(top, top + view.contentHeight - view.height);
        view.contentY = Math.max(top, Math.min(bottom, view.contentY - distance));
    }
}
