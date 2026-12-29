import QtQuick

Rectangle {
    required property real progress

    opacity: progress
    // Software rendering resamples the entire panel on each scale change.
    scale: GraphicsInfo.api === GraphicsInfo.Software ? 1 : 0.95 + progress * 0.05
    transformOrigin: Item.Top
}
