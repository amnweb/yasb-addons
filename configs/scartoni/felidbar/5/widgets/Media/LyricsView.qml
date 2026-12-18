pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects

ListView {
    id: lyricsList

    required property LyricsController controller
    required property QtObject settings

    clip: true
    spacing: 8
    topMargin: lyricsList.controller.synced ? height / 2 : 0
    bottomMargin: topMargin
    boundsBehavior: Flickable.StopAtBounds
    model: lyricsList.controller.lines
    cacheBuffer: height
    ScrollBar.vertical: ScrollBar {}

    onMovementStarted: focusAnimation.stop()
    onVisibleChanged: {
        if (visible)
            initialLyricsFocus.restart()
        else {
            initialLyricsFocus.stop()
            focusAnimation.stop()
        }
    }

    Timer {
        id: initialLyricsFocus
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
        readonly property bool current: lyricsList.controller.synced && index === lyricsList.controller.lineIndex
            && modelData.text.trim() !== ""
        readonly property var tokenPositions: {
            const text = lyricLayout.text
            if (!lyricsList.controller.synced || lyricLayout.width <= 0 || lyricLayout.contentHeight <= 0)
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
        readonly property bool onScreen: y + height > lyricsList.contentY
            && y < lyricsList.contentY + lyricsList.height
        property real verseBlur: {
            if (!lyricsList.controller.synced || lyricsList.controller.lineIndex < 0 || index === lyricsList.controller.lineIndex)
                return 0
            return Math.abs(index - lyricsList.controller.lineIndex) === 1 ? 0.16 : 0.30
        }

        width: lyricsList.width - 12
        height: modelData.text.trim() === "" ? 3 : lyricLayout.contentHeight + 14
        Accessible.role: Accessible.StaticText
        Accessible.name: modelData.text
        layer.enabled: lyricsList.visible && onScreen && verseBlur > 0.01 && height > 3
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 8
            blur: lyricLine.verseBlur
        }
        Behavior on verseBlur {
            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: Qt.alpha(lyricsList.settings.accentColor, 0.11)
            border.width: 1
            border.color: Qt.alpha(lyricsList.settings.accentColor, 0.24)
            opacity: lyricLine.current ? 1 : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }
        }

        TextEdit {
            id: lyricLayout
            x: 10
            y: 7
            width: parent.width - 20
            text: lyricLine.modelData.text
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            readOnly: true
            activeFocusOnPress: false
            selectByMouse: false
            Accessible.ignored: true
            color: lyricLine.animateWords ? "transparent"
                : lyricLine.singing ? lyricsList.settings.lyricWordColor
                : lyricsList.controller.synced ? lyricsList.settings.popupSecondaryTextColor : lyricsList.settings.popupTextColor
            font: lyricsList.settings.lyricFont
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
                font: lyricsList.settings.lyricFont
                color: activeWord ? lyricsList.settings.lyricWordColor
                    : !lyricLine.singing ? lyricsList.settings.popupSecondaryTextColor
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
