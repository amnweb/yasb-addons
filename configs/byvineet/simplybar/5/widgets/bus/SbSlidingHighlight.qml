import QtQuick

// The selected pill of a segmented control. It glides to the new choice instead of jumping.
Rectangle {
    id: pill

    property color accent: "#7aa2f7"
    property bool animate: false

    radius: 8
    color: Qt.alpha(accent, 0.22)
    border.width: 1
    border.color: Qt.alpha(accent, 0.45)

    // No glide on first show, only on later changes
    Timer { interval: 100; running: pill.visible; onTriggered: pill.animate = true }
    onVisibleChanged: if (!visible) animate = false

    Behavior on x { enabled: pill.animate; NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: pill.animate; NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }
    Behavior on width { enabled: pill.animate; NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }
}
