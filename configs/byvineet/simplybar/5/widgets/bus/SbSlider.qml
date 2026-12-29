import QtQuick
import Yasb.Themes

// Thick segmented track with a bar handle, and a value bubble while dragging.
// Arrow keys step the value once the slider has focus.
Item {
    id: slider

    required property Theme theme
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real value: 0
    property var format: v => String(v)
    signal moved(real newValue)

    implicitWidth: 180
    implicitHeight: 28
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: format(value)

    readonly property real norm: Math.max(0, Math.min(1, (value - from) / Math.max(0.0001, to - from)))
    readonly property real handleX: 3 + norm * (width - 6)
    readonly property bool engaged: area.pressed || area.containsMouse || activeFocus

    function commit(raw: real): void {
        let next = from + Math.round((raw - from) / stepSize) * stepSize
        next = Math.max(from, Math.min(to, Number(next.toFixed(4))))
        if (Math.abs(next - value) > 1e-6)
            moved(next)
    }

    Keys.onLeftPressed: commit(value - stepSize)
    Keys.onRightPressed: commit(value + stepSize)

    // Filled part
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, slider.handleX - 6)
        height: 14
        topLeftRadius: 7
        bottomLeftRadius: 7
        topRightRadius: 2
        bottomRightRadius: 2
        color: slider.theme.colors.accent
    }
    // Remaining part, with a stop dot at the end
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: slider.handleX + 6
        width: Math.max(0, slider.width - x)
        height: 14
        topLeftRadius: 2
        bottomLeftRadius: 2
        topRightRadius: 7
        bottomRightRadius: 7
        color: Qt.alpha(slider.theme.colors.accent, 0.18)

        Rectangle {
            visible: parent.width > 12
            anchors.right: parent.right
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: 4
            radius: 2
            color: slider.theme.colors.accent
        }
    }
    // Handle
    Rectangle {
        x: slider.handleX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: area.pressed ? 2 : 4
        height: slider.engaged ? 28 : 24
        radius: width / 2
        color: slider.theme.colors.accent
        Behavior on width { NumberAnimation { duration: ControlBus.motionPressDuration } }
        Behavior on height { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
    }
    // Value bubble
    Rectangle {
        x: Math.max(0, Math.min(slider.width - width, slider.handleX - width / 2))
        y: -height - 4
        width: bubbleText.implicitWidth + 18
        height: 24
        radius: 12
        color: slider.theme.colors.text
        opacity: area.pressed ? 1 : 0
        scale: area.pressed ? 1 : 0.8
        visible: opacity > 0
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration } }
        Behavior on scale { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutBack } }

        Text {
            id: bubbleText
            anchors.centerIn: parent
            text: slider.format(slider.value)
            color: slider.theme.colors.background
            font.family: slider.theme.popup.font.family
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function follow(x: real): void {
            const ratio = Math.max(0, Math.min(1, (x - 3) / Math.max(1, width - 6)))
            slider.commit(slider.from + ratio * (slider.to - slider.from))
        }
        onPressed: mouse => { slider.forceActiveFocus(); follow(mouse.x) }
        onPositionChanged: mouse => { if (pressed) follow(mouse.x) }
    }
}
