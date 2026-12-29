pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects

ListView {
    id: lyricsList

    required property LyricsController controller
    required property QtObject settings
    readonly property int focusLine: controller.synced && controller.lines[controller.lineIndex]?.text.trim()
        ? controller.lineIndex : -1
    readonly property bool supportsBlur: GraphicsInfo.api !== GraphicsInfo.Software

    clip: true
    spacing: 12
    topMargin: lyricsList.controller.synced ? height / 2 : 0
    bottomMargin: topMargin
    boundsBehavior: Flickable.StopAtBounds
    model: lyricsList.controller.lines
    cacheBuffer: height
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }

    onMovementStarted: focusAnimation.stop()
    Component.onCompleted: followTimer.restart()
    onVisibleChanged: {
        if (visible)
            followTimer.restart()
        else {
            followTimer.stop()
            focusAnimation.stop()
        }
    }

    // Keep deferred scrolling tied to this view's lifetime, including during shutdown.
    Connections {
        target: lyricsList.controller
        function onFollowRequested() { followTimer.restart() }
        function onResetRequested() { lyricsList.resetFollow() }
    }

    Timer {
        id: followTimer
        interval: 34
        onTriggered: lyricsList.followPosition()
    }

    function resetFollow() {
        focusAnimation.stop()
        positionViewAtBeginning()
    }

    function followPosition() {
        if (!visible || !lyricsList.controller.synced || moving)
            return
        const index = lyricsList.controller.lineIndex
        if (index < 0) {
            resetFollow()
            return
        }
        // The previous verse can lose a wrapped row when its font shrinks.
        forceLayout()
        if (!itemAtIndex(index)) {
            focusAnimation.stop()
            positionViewAtIndex(index, ListView.Contain)
            forceLayout()
        }
        const line = itemAtIndex(index)
        if (!line)
            return
        const start = originY - topMargin
        const end = originY + contentHeight + bottomMargin - height
        const destination = Math.max(start, Math.min(end, line.y + (line.height - height) / 2))
        if (focusAnimation.running && Math.abs(focusAnimation.to - destination) < 0.5)
            return
        focusAnimation.stop()
        if (Math.abs(contentY - destination) > height)
            contentY = destination
        else if (Math.abs(contentY - destination) >= 0.5) {
            focusAnimation.from = contentY
            focusAnimation.to = destination
            focusAnimation.start()
        }
    }

    NumberAnimation {
        id: focusAnimation
        target: lyricsList
        property: "contentY"
        duration: 600
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.25, 0.65, 0.25, 1, 1, 1]
    }

    delegate: Item {
        id: lyricLine

        required property int index
        required property var modelData
        readonly property bool singing: current && tokenPositions.length !== 0
        readonly property bool current: index === lyricsList.focusLine && index >= 0
        readonly property int distance: lyricsList.focusLine < 0 ? 0 : Math.abs(index - lyricsList.focusLine)
        readonly property var tokenPositions: {
            const text = lyricLayout.text
            if (!current || lyricLayout.width <= 0 || lyricLayout.contentHeight <= 0)
                return []
            // TextEdit can expose its text before the QTextDocument contains it.
            if (lyricLayout.length !== text.length)
                return []
            return lyricsList.controller.words(text).map(word => {
                const start = lyricLayout.positionToRectangle(word.start)
                const last = lyricLayout.positionToRectangle(word.end - 1)
                return {
                    start: word.start,
                    end: word.end,
                    text: word.text,
                    x: start.x,
                    y: start.y,
                    rtl: lyricLayout.isRightToLeft(word.start, word.end),
                    wraps: start.y !== last.y
                }
            })
        }
        // Keep words that wrap, or mix right-to-left runs, in Qt's normal text layout.
        readonly property bool animateWords: tokenPositions.length !== 0
            && tokenPositions.every(word => !word.wraps && word.rtl === tokenPositions[0].rtl)
        readonly property point activeRange: singing
            ? lyricsList.controller.wordRange(modelData, tokenPositions, index, lyricsList.controller.playhead) : Qt.point(0, 0)
        width: lyricsList.width
        height: modelData.text.trim() === "" ? 3 : lyricLayout.contentHeight + (current ? 14 : 8)
        Accessible.role: Accessible.StaticText
        Accessible.name: modelData.text
        opacity: distance === 0 ? 1 : Math.max(0.2, 0.68 - (distance - 1) * 0.16)
        scale: distance === 0 ? 1 : 0.92
        Behavior on scale {
            NumberAnimation { duration: 380; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
        }

        TextEdit {
            id: lyricLayout
            x: 10
            y: lyricLine.current ? 7 : 4
            width: parent.width - 20
            horizontalAlignment: TextEdit.AlignHCenter
            text: lyricLine.modelData.text
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            readOnly: true
            activeFocusOnPress: false
            selectByMouse: false
            Accessible.ignored: true
            color: lyricLine.animateWords ? "transparent"
                : lyricLine.current ? lyricsList.settings.lyricWordColor
                : lyricsList.controller.synced ? lyricsList.settings.popupSecondaryTextColor : lyricsList.settings.popupTextColor
            font: lyricLine.current ? lyricsList.settings.currentLyricFont : lyricsList.settings.lyricFont
            // Keep the animated words and the offscreen cache out of the blur pass.
            layer.enabled: lyricsList.supportsBlur && lyricLine.distance > 0 && lyricLine.distance <= 3 && text.length > 0
                && lyricLine.y < lyricsList.contentY + lyricsList.height
                && lyricLine.y + lyricLine.height > lyricsList.contentY
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 12
                blur: Math.min(1, lyricLine.distance * 0.3)
            }
        }

        Repeater {
            model: lyricLine.animateWords ? lyricLine.tokenPositions : []

            delegate: Text {
                id: lyricWord

                required property var modelData
                readonly property bool activeWord: lyricLine.singing
                    && modelData.start < lyricLine.activeRange.y
                    && modelData.end > lyricLine.activeRange.x

                x: lyricLayout.x + modelData.x - (modelData.rtl ? implicitWidth : 0)
                y: lyricLayout.y + modelData.y
                z: activeWord ? 1 : 0
                text: modelData.text
                textFormat: Text.PlainText
                renderType: Text.QtRendering
                Accessible.ignored: true
                font: lyricLayout.font
                color: activeWord ? lyricsList.settings.lyricWordColor
                    : modelData.end <= lyricLine.activeRange.x ? lyricsList.settings.popupTextColor
                    : lyricsList.settings.lyricUpcomingColor
                transform: Scale {
                    origin.x: lyricWord.implicitWidth / 2
                    origin.y: lyricWord.baselineOffset
                    xScale: lyricWord.activeWord ? 1 + Math.min(0.12, 4 / Math.max(lyricWord.implicitWidth, 1)) : 1
                    yScale: lyricWord.activeWord ? 1.14 : 1
                    Behavior on xScale {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }
                    Behavior on yScale {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }
                }
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }
}
