pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../bus"

// Media: compact now-playing island on the bar. Hovering opens the player
// card with artwork, seek bar, controls, visualizer and synced lyrics.
Item {
    id: root

    required property BarBase bar

    // Shared popout shape and its artwork-backed surface.
    property real popoutCornerRadius: bar.theme.popup.radius
    property real popoutPadding: 0
    readonly property url popoutBackdropSource: nowPlaying.thumbnail || ""

    readonly property bool hasTrack: ControlBus.mediaEnabled && nowPlaying.available && (nowPlaying.title || "").trim().length > 0
    readonly property bool barShown: hasTrack && (!ControlBus.prefs.mediaHidePaused || nowPlaying.playing)
    visible: barShown
    implicitWidth: barShown ? Math.max(ControlBus.prefs.mediaTitle ? 148 : 40, Math.min(ControlBus.prefs.mediaTitleWidth + 142, barRow.implicitWidth + 18)) : 0
    implicitHeight: hasTrack ? 28 : 0

    onHasTrackChanged: {
        ControlBus.hasMediaAccent = hasTrack
        if (!hasTrack) {
            lyricsExpanded = false
            lyricsWidth = 0
            lyricsHeight = 0
            if (popoutPanel?.widget === root)
                popoutPanel.close()
        }
    }

    onAccentChanged: {
        ControlBus.mediaAccent = accent
        ControlBus.hasMediaAccent = hasTrack
    }

    Component.onDestruction: {
        root.abortLyricsRequest()
        ControlBus.hasMediaAccent = false
    }

    readonly property color fallbackAccent: root.bar.theme.colors.accent
    property color accent: fallbackAccent
    readonly property color brightAccent: Qt.lighter(root.accent, root.bar.theme.dark ? 1.24 : 1.18)
    onFallbackAccentChanged: {
        if (!ControlBus.mediaDynamicAccent)
            root.accent = root.fallbackAccent
    }
    Connections {
        target: ControlBus
        function onMediaDynamicAccentChanged() {
            root.extractArtworkAccent()
        }
        function onMediaShowLyricsChanged() {
            if (!ControlBus.mediaShowLyrics) {
                root.lyricsExpanded = false
                root.fetchLyrics()   // clears, and drops any reply in flight
            } else if (root.popoutShown) {
                root.fetchLyrics()
            }
        }
        function onOnlineStatusChanged() {
            if (ControlBus.isOnline && root.lyricsState === "error" && root.hasTrack && ControlBus.mediaShowLyrics)
                root.retryLyrics()
            else if (!ControlBus.isOnline && root.lyricsState === "loading")
                root.abortLyricsRequest()
        }
    }
    readonly property real songProgress: nowPlaying.duration > 0
        ? Math.min(1, Math.max(0, nowPlaying.position / nowPlaying.duration))
        : 0

    property real smoothProgress: songProgress

    Behavior on accent {
        ColorAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.InOutQuad }
    }

    // The shared hover panel — the island's life support
    readonly property var popoutPanel: bar.popout ?? null
    readonly property bool popoutShown: popoutPanel !== null
        && popoutPanel.visible && popoutPanel.widget === root
    onPopoutShownChanged: {
        if (popoutShown)
            fetchLyrics()
    }

    // LYRICS — the pane that widens the island

    readonly property bool lyricsVertical: ControlBus.mediaLyricsLayout === "vertical"
    property real lyricsWidth: 0
    property real lyricsHeight: 0
    Behavior on lyricsWidth {
        NumberAnimation { duration: Math.round(ControlBus.motionSpatialDuration * 1.4); easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve }
    }
    Behavior on lyricsHeight {
        NumberAnimation { duration: Math.round(ControlBus.motionSpatialDuration * 1.4); easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve }
    }
    property bool lyricsExpanded: false

    function syncLyricsDimensions() {
        lyricsWidth = (lyricsExpanded && !lyricsVertical) ? 350 : 0
        lyricsHeight = (lyricsExpanded && lyricsVertical) ? 248 : 0
    }

    // The shared bar popout reads this property. Keeping the lyrics pane open
    // pins the player island in place while the playhead/lyrics are updating.
    readonly property bool keepOpen: lyricsExpanded

    onLyricsVerticalChanged: syncLyricsDimensions()

    onLyricsExpandedChanged: {
        syncLyricsDimensions()
        if (lyricsExpanded)
            Qt.callLater(() => {
                if (root.lyricsExpanded && root.popoutPanel?.visible)
                    root.popoutPanel.raise()
            })
    }

    // Dedicated dual-source lyrics fetcher (Lastwave Lyrics + LRCLIB) with DataFolder cache.
    readonly property LyricsService lyricsService: LyricsService {
        id: lyricsSvc
        enabled: ControlBus.mediaShowLyrics
        online: ControlBus.isOnline
        available: nowPlaying.available
        title: nowPlaying.title || ""
        artist: nowPlaying.artist || ""
        duration: nowPlaying.duration || 0
    }

    readonly property var lyrics: lyricsSvc.lyrics
    readonly property string lyricsState: lyricsSvc.state
    readonly property string lyricsSyncMode: lyricsSvc.syncMode
    readonly property string lyricsSource: lyricsSvc.source
    readonly property string lyricsSourceUrl: lyricsSvc.sourceUrl
    readonly property bool lyricsRequiresCredit: lyricsSvc.requiresCredit
    property real playhead: 0
    property real anchorPosition: 0
    property real anchorTime: 0
    property real resyncThreshold: 1.5

    function estimate(): real {
        return nowPlaying.playing ? anchorPosition + (Date.now() - anchorTime) / 1000 : anchorPosition
    }

    function anchor(positionSeconds: real) {
        anchorPosition = positionSeconds
        anchorTime = Date.now()
        playhead = anchorPosition
    }

    readonly property real lyricsDelay: ControlBus.mediaLyricsOffsetMs / 1000
    readonly property real lyricTime: playhead - lyricsDelay

    readonly property int lyricIndex: {
        if (lyrics.length === 0)
            return -1
        let found = -1
        for (let i = 0; i < lyrics.length; i++) {
            if (lyrics[i].time < 0)
                continue
            if (lyrics[i].time > lyricTime)
                break
            found = i
        }
        return found
    }

    function lyricWordTiming(lineIndex: int, wordIndex: int): var {
        const line = lyrics[lineIndex]
        if (!line)
            return { start: 0, end: 0 }
        const words = (line.words && line.words.length > 0) ? line.words : []
        const w = words[wordIndex]
        if (!w)
            return { start: 0, end: 0 }
        const wStart = Number(w.start)
        if (!isFinite(wStart) || wStart < 0)
            return { start: -1, end: -1 }
        const nextLine = lineIndex + 1 < lyrics.length ? lyrics[lineIndex + 1] : null
        const lineEndFallback = Number(line.endTime) >= Number(line.time)
            ? Number(line.endTime)
            : (nextLine && Number(nextLine.time) > Number(line.time)
                ? Number(nextLine.time)
                : Number(line.time) + 4)
        const nextW = wordIndex + 1 < words.length ? words[wordIndex + 1] : null
        const rawEnd = Number(w.end)
        const wEnd = (isFinite(rawEnd) && rawEnd > wStart)
            ? rawEnd
            : (nextW && isFinite(Number(nextW.start)) && Number(nextW.start) > wStart
                ? Number(nextW.start)
                : Math.max(wStart + 0.35, lineEndFallback))
        return { start: wStart, end: Math.max(wStart + 0.04, wEnd) }
    }

    function abortLyricsRequest() {
        lyricsSvc.abortRequest()
    }

    function handleTrackChanged() {
        lyricsSvc.handleTrackChanged()
        anchor(nowPlaying.position)
        extractArtworkAccent()
        if (nowPlaying.available && (nowPlaying.title || "").trim().length > 0 && (popoutShown || lyricsExpanded))
            fetchLyrics()
    }

    function retryLyrics() {
        lyricsSvc.retry()
    }

    function fetchLyrics() {
        lyricsSvc.fetch()
    }

    function rgbaCss(c, alpha) {
        const r = Math.round(c.r * 255)
        const g = Math.round(c.g * 255)
        const b = Math.round(c.b * 255)
        return "rgba(" + r + "," + g + "," + b + "," + alpha.toFixed(3) + ")"
    }

    function formatTime(sec) {
        if (!sec || sec <= 0 || !isFinite(sec))
            return "0:00"
        const total = Math.floor(sec)
        const mins = Math.floor(total / 60)
        const rem = total % 60
        return mins + ":" + (rem < 10 ? "0" : "") + rem
    }

    // Reusable circular artwork. Both the 14px bar thumbnail and the 128px
    // expanded cover use this exact mask path, so their clipping stays identical.
    
component CircularArtwork: Item {
    id: circularArtwork

    required property url artworkSource
    property real diameter: 24
    property int iconSize: 12
    property real cornerRadius: diameter / 2

    implicitWidth: diameter
    implicitHeight: diameter
    width: diameter
    height: diameter

    // Fallback artwork shown whenever a media session has no usable cover image.
    Rectangle {
        anchors.fill: parent
        radius: circularArtwork.cornerRadius
        color: root.bar.theme.colors.card
        visible: artworkImage.status !== Image.Ready

        Text {
            anchors.centerIn: parent
            text: "music_note"
            textFormat: Text.PlainText
            color: root.accent
            font.family: root.bar.theme.popup.iconFont.family
            font.pixelSize: circularArtwork.iconSize
        }
    }

    // Artwork with clean MultiEffect mask (no shadowEnabled on the same pass so mask clipping works reliably)
    Item {
        anchors.fill: parent
        visible: artworkImage.status === Image.Ready
        layer.enabled: visible
        layer.smooth: true

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: artworkMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Image {
            id: artworkImage
            anchors.fill: parent
            source: circularArtwork.artworkSource
            sourceSize: Qt.size(
                Math.max(64, Math.round(circularArtwork.diameter * 2)),
                Math.max(64, Math.round(circularArtwork.diameter * 2))
            )
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            mipmap: true
        }
    }

    // Mask
    Rectangle {
        id: artworkMask
        anchors.fill: parent
        radius: circularArtwork.cornerRadius
        color: "#FFFFFF"
        antialiasing: true
        visible: false
        layer.enabled: artworkImage.status === Image.Ready
        layer.smooth: true
    }

    // Glass rim
    Rectangle {
        anchors.fill: parent
        radius: circularArtwork.cornerRadius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(
            "#FFFFFF",
            root.bar.theme.dark ? 0.14 : 0.35
        )
    }
}

    // One of the island's round buttons — a glyph in a hover pill that
    // squashes a little when pressed
    component PlayerButton: Item {
        id: playerButton

        required property string icon
        required property int iconSize
        property bool lit: false
        property real boxSize: 34
        signal clicked()
        readonly property alias hovered: buttonMouse.containsMouse
        readonly property alias pressed: buttonMouse.pressed

        implicitWidth: boxSize
        implicitHeight: boxSize

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: playerButton.hovered
                ? Qt.alpha(root.bar.theme.colors.text, 0.10)
                : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: playerButton.icon
            textFormat: Text.PlainText
            color: playerButton.lit ? root.accent : root.bar.theme.colors.text
            font.family: root.bar.theme.popup.iconFont.family
            font.pixelSize: playerButton.iconSize

            Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: playerButton.clicked()
        }

        scale: playerButton.pressed ? 0.88 : 1.0
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic } }
    }

    function rgbToHsl(r, g, b) {
        r /= 255; g /= 255; b /= 255
        const max = Math.max(r, g, b), min = Math.min(r, g, b)
        let h = 0, s = 0, l = (max + min) / 2
        if (max !== min) {
            const d = max - min
            s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
            switch (max) {
            case r: h = (g - b) / d + (g < b ? 6 : 0); break
            case g: h = (b - r) / d + 2; break
            case b: h = (r - g) / d + 4; break
            }
            h /= 6
        }
        return [h, s, l]
    }

    function hslToRgb(h, s, l) {
        function hue2rgb(p, q, t) {
            if (t < 0) t += 1
            if (t > 1) t -= 1
            if (t < 1 / 6) return p + (q - p) * 6 * t
            if (t < 1 / 2) return q
            if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6
            return p
        }
        let r, g, b
        if (s === 0) {
            r = g = b = l
        } else {
            const q = l < 0.5 ? l * (1 + s) : l + s - l * s
            const p = 2 * l - q
            r = hue2rgb(p, q, h + 1 / 3)
            g = hue2rgb(p, q, h)
            b = hue2rgb(p, q, h - 1 / 3)
        }
        return Qt.rgba(r, g, b, 1.0)
    }

    function extractArtworkAccent() {
        if (!ControlBus.mediaDynamicAccent || !nowPlaying.available || nowPlaying.thumbnail === "") {
            root.accent = root.fallbackAccent
            return
        }
        if (sampleSource.status === Image.Ready && colorSampler.available) {
            colorSampler.requestPaint()
        } else {
            accentRetryTimer.restart()
        }
    }

    Timer {
        id: accentRetryTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (!ControlBus.mediaDynamicAccent || !nowPlaying.available || nowPlaying.thumbnail === "")
                return
            if (sampleSource.status === Image.Ready && colorSampler.available)
                colorSampler.requestPaint()
            else if (sampleSource.status === Image.Loading)
                accentRetryTimer.restart()
        }
    }

    NowPlaying {
        id: nowPlaying
        positionInterval: root.popoutShown ? 500 : 1500
        onThumbnailChanged: root.extractArtworkAccent()
        onAvailableChanged: {
            root.extractArtworkAccent()
            // Invalidate any in-flight lookup as soon as Windows replaces a
            // session. A hidden popup must never let old-track lyrics win a race.
            root.handleTrackChanged()
        }
        onTitleChanged: root.handleTrackChanged()
        onArtistChanged: root.handleTrackChanged()
        onPlayingChanged: root.anchor(nowPlaying.position)
        onPositionChanged: {
            if (!nowPlaying.playing || Math.abs(nowPlaying.position - root.estimate()) > root.resyncThreshold)
                root.anchor(nowPlaying.position)
        }
    }

    Canvas {
        id: colorSampler
        width: 24
        height: 24
        visible: true
        opacity: 0.001
        enabled: false
        z: -10
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onAvailableChanged: {
            if (available && sampleSource.status === Image.Ready)
                colorSampler.requestPaint()
        }

        Image {
            id: sampleSource
            source: nowPlaying.thumbnail
            sourceSize: Qt.size(24, 24)
            asynchronous: false
            cache: false
            visible: false
            onStatusChanged: {
                if (status === Image.Ready && colorSampler.available)
                    colorSampler.requestPaint()
                else if (status === Image.Error || status === Image.Null)
                    root.accent = root.fallbackAccent
            }
        }

        onPaint: {
            if (sampleSource.status !== Image.Ready || nowPlaying.thumbnail === "") {
                root.accent = root.fallbackAccent
                return
            }
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.drawImage(sampleSource, 0, 0, width, height)

            try {
                const imgData = ctx.getImageData(0, 0, width, height)
                const data = imgData.data
                let bestScore = -1
                let bestHsl = null
                let sumR = 0, sumG = 0, sumB = 0, count = 0

                for (let i = 0; i < data.length; i += 16) {
                    const a = data[i + 3]
                    if (a < 128)
                        continue
                    const r = data[i], g = data[i + 1], b = data[i + 2]
                    sumR += r; sumG += g; sumB += b; count++

                    const hsl = root.rgbToHsl(r, g, b)
                    const sat = hsl[1]
                    const light = hsl[2]
                    if (light > 0.12 && light < 0.88) {
                        const score = sat * 1.4 + (1.0 - Math.abs(light - 0.55)) * 0.4
                        if (score > bestScore) {
                            bestScore = score
                            bestHsl = hsl
                        }
                    }
                }

                if (bestHsl && bestScore > 0.18) {
                    const clampedS = Math.max(0.45, Math.min(0.92, bestHsl[1]))
                    const clampedL = root.bar.theme.dark
                        ? Math.max(0.56, Math.min(0.76, bestHsl[2]))
                        : Math.max(0.28, Math.min(0.46, bestHsl[2]))
                    root.accent = root.hslToRgb(bestHsl[0], clampedS, clampedL)
                    return
                }

                if (count > 0) {
                    const avgHsl = root.rgbToHsl(sumR / count, sumG / count, sumB / count)
                    const clampedS = Math.max(0.35, Math.min(0.75, avgHsl[1]))
                    const clampedL = root.bar.theme.dark
                        ? Math.max(0.56, Math.min(0.75, avgHsl[2]))
                        : Math.max(0.28, Math.min(0.46, avgHsl[2]))
                    root.accent = root.hslToRgb(avgHsl[0], clampedS, clampedL)
                    return
                }
            } catch (e) {
                console.warn("Media: artwork color sample failed:", e)
            }
            root.accent = root.fallbackAccent
        }
    }

    // Lightweight 5-band analyser for the compact bar visualizer.
    AudioLevels {
        id: compactAudioLevels
        source: "auto"
        bands: 5
        stereo: false
        sensitivity: ControlBus.mediaVisualizerSensitivity
        smoothness: 60
        autoGain: true
        framerate: 18
        running: root.hasTrack && nowPlaying.playing && ControlBus.mediaShowVisualizer && ControlBus.mediaVisualizerPreset !== "none"
    }

    // Higher-resolution analyser only runs while the media popout is open
    // and its visualizer is enabled, keeping idle CPU use low.
    AudioLevels {
        id: popupAudioLevels
        source: "auto"
        bands: 36
        stereo: false
        sensitivity: ControlBus.mediaVisualizerSensitivity
        smoothness: 60
        autoGain: true
        framerate: 60
        running: root.hasTrack && nowPlaying.playing && root.popoutShown && ControlBus.mediaShowVisualizer && ControlBus.mediaVisualizerPreset !== "none"
    }

    // The playhead, on the clock of its own, while the island shows
    Timer {
        interval: root.lyricsExpanded ? (root.lyricsSyncMode === "word" ? 33 : 120) : 280
        repeat: true
        running: root.popoutShown && nowPlaying.playing
        onTriggered: root.playhead = root.estimate()
    }

    // Scroll the island to change the system volume
    // Shares the step size and scroll direction of the hot corners
    AudioOutput { id: speakers }

    property bool volumeHintShown: false
    property int volumeHintLevel: 0
    property real wheelRemainder: 0

    function scrollVolume(deltaY: real) {
        if (!speakers.available || deltaY === 0)
            return
        // Touchpads send many small deltas: step once per full notch
        wheelRemainder += deltaY
        const notches = Math.trunc(wheelRemainder / 120)
        if (notches === 0)
            return
        wheelRemainder -= notches * 120
        const dir = ControlBus.hotCornersInvertWheel ? -1 : 1
        const base = volumeHintShown ? volumeHintLevel : Math.round(speakers.volume)
        volumeHintLevel = Math.max(0, Math.min(100, base + notches * dir * ControlBus.hotCornersVolumeStep))
        speakers.setVolume(volumeHintLevel)
        volumeHintShown = true
        volumeHintTimer.restart()
    }

    Timer {
        id: volumeHintTimer
        interval: 900
        onTriggered: root.volumeHintShown = false
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "transparent"
        scale: barMouse.pressed ? 0.97 : 1.0

        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: barMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                if (root.popoutPanel)
                    root.popoutPanel.togglePin(root)
            } else if (root.hasTrack) {
                nowPlaying.playPause()
            }
        }
        onWheel: function(wheel) {
            root.scrollVolume(wheel.angleDelta.y)
        }
    }

    // Keep the compact title row stable; the full player island opens on hover.
    property real titleMaxWidth: ControlBus.prefs.mediaTitleWidth

    RowLayout {
        id: barRow
        anchors.centerIn: parent
        spacing: 7
        scale: barMouse.pressed ? 0.97 : 1.0
        Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic } }

        // Circular artwork with smooth 240ms OutQuad progress ring
        Item {
            width: 22
            height: 22
            Layout.alignment: Qt.AlignVCenter
            visible: root.hasTrack && ControlBus.prefs.mediaArtwork

            Canvas {
                id: thumbProgressRing
                visible: ControlBus.prefs.mediaRing
                anchors.fill: parent
                readonly property real progress: root.smoothProgress

                onProgressChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                Connections {
                    target: root
                    function onAccentChanged() { thumbProgressRing.requestPaint() }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    const cx = width / 2
                    const cy = height / 2
                    const radius = 10
                    const lineWidth = 2
                    const startAngle = -Math.PI / 2

                    ctx.beginPath()
                    ctx.arc(cx, cy, radius, 0, Math.PI * 2)
                    ctx.strokeStyle = root.rgbaCss(root.bar.theme.colors.text, 0.14)
                    ctx.lineWidth = lineWidth
                    ctx.stroke()

                    if (progress > 0) {
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, startAngle, startAngle + Math.PI * 2 * progress)
                        ctx.strokeStyle = root.rgbaCss(root.accent, 1.0)
                        ctx.lineWidth = lineWidth
                        ctx.lineCap = "round"
                        ctx.stroke()
                    }
                }
            }

            // The same reusable circular mask used by the expanded cover.
            CircularArtwork {
                anchors.centerIn: parent
                diameter: 14
                artworkSource: nowPlaying.thumbnail
                iconSize: 9
            }
        }

        // The track's name — smooth marquee when overflowing and crossfade+slide on track change.
        // While scrolling, the volume level takes its place for a moment
        Item {
            id: titleViewport
            visible: ControlBus.prefs.mediaTitle
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: root.titleMaxWidth
            clip: true

            property string targetText: (nowPlaying.title || qsTr("Playing")) + (ControlBus.prefs.mediaArtist && nowPlaying.artist ? " · " + nowPlaying.artist : "")
            property string renderedText: targetText
            property real swapOpacity: 1.0
            property real swapY: 0.0
            readonly property bool overflows: !root.volumeHintShown && titleMetrics.implicitWidth > root.titleMaxWidth + 2
            readonly property int marqueeGap: 28
            readonly property int marqueeSpan: Math.round(titleMetrics.implicitWidth) + marqueeGap

            implicitWidth: Math.min(root.titleMaxWidth, Math.max(titleMetrics.implicitWidth,
                root.volumeHintShown ? volumeLabel.implicitWidth : 0))
            implicitHeight: titleMetrics.implicitHeight

            Behavior on implicitWidth {
                NumberAnimation { duration: ControlBus.ms(200); easing.type: Easing.OutCubic }
            }

            onTargetTextChanged: {
                if (renderedText === targetText)
                    return
                if (root.volumeHintShown || !root.visible) {
                    renderedText = targetText
                    marqueeRow.x = 0
                    return
                }
                trackSwapAnim.restart()
            }

            SequentialAnimation {
                id: trackSwapAnim
                ParallelAnimation {
                    NumberAnimation { target: titleViewport; property: "swapOpacity"; to: 0.0; duration: ControlBus.ms(110); easing.type: Easing.InCubic }
                    NumberAnimation { target: titleViewport; property: "swapY"; to: -5; duration: ControlBus.ms(110); easing.type: Easing.InCubic }
                }
                ScriptAction {
                    script: {
                        titleViewport.renderedText = titleViewport.targetText
                        marqueeRow.x = 0
                    }
                }
                PropertyAction { target: titleViewport; property: "swapY"; value: 5 }
                ParallelAnimation {
                    NumberAnimation { target: titleViewport; property: "swapOpacity"; to: 1.0; duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
                    NumberAnimation { target: titleViewport; property: "swapY"; to: 0; duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
                }
            }

            Label {
                id: titleMetrics
                visible: false
                text: titleViewport.renderedText
                font: root.bar.theme.bar.font
            }

            Item {
                anchors.fill: parent
                visible: !root.volumeHintShown
                opacity: titleViewport.swapOpacity
                transform: Translate { y: titleViewport.swapY }

                Row {
                    id: marqueeRow
                    spacing: titleViewport.marqueeGap
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        text: titleViewport.renderedText
                        color: root.bar.theme.colors.text
                        font: root.bar.theme.bar.font
                    }

                    Label {
                        visible: titleViewport.overflows
                        text: titleViewport.renderedText
                        color: root.bar.theme.colors.text
                        font: root.bar.theme.bar.font
                    }

                    SequentialAnimation on x {
                        running: titleViewport.overflows && nowPlaying.playing && !trackSwapAnim.running
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) marqueeRow.x = 0
                        PauseAnimation { duration: 1600 }
                        NumberAnimation {
                            from: 0
                            to: -titleViewport.marqueeSpan
                            duration: Math.max(2500, Math.round(titleViewport.marqueeSpan * 36))
                            easing.type: Easing.Linear
                        }
                        PropertyAction { target: marqueeRow; property: "x"; value: 0 }
                    }
                }
            }

            Label {
                id: volumeLabel
                anchors.fill: parent
                visible: root.volumeHintShown
                text: speakers.muted ? qsTr("Muted · %1%").arg(root.volumeHintLevel)
                    : qsTr("Volume %1%").arg(root.volumeHintLevel)
                color: root.accent
                font: root.bar.theme.bar.font
                horizontalAlignment: Text.AlignHCenter
            }
        }

        // Compact 5-bar audio visualizer — smoothly hides when paused or stopped
        Item {
            id: barViz
            readonly property bool active: root.hasTrack && nowPlaying.playing
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: active ? 22 : 0
            Layout.preferredHeight: 15
            opacity: active ? 1 : 0
            visible: Layout.preferredWidth > 0.5
            clip: true

            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: ControlBus.ms(220); easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
            }

            Row {
                anchors.centerIn: parent
                spacing: 2

                Repeater {
    model: 5

    delegate: Rectangle {
        required property int index

        readonly property real lvl: compactAudioLevels.levels[index] ?? 0

        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: barViz.active
            ? Math.max(3, Math.min(14, Math.round(3 + lvl * 11)))
            : 3

        radius: 1
        color: root.accent

        Behavior on height {
            NumberAnimation {
                duration: ControlBus.ms(180)
                easing.type: Easing.OutCubic
            }
        }
    }
}
            }
        }
    }

    // THE PLAYER POPUP — one shared glass surface. The circular
    // cover, controls and spectrum bars sit directly on it; lyrics
    // widen the same surface without creating a second card.
    SbHotkey {
        action: "mediaHotkey"
        keys: ControlBus.mediaEnabled ? ControlBus.mediaHotkey.trim() : ""
        onActivated: if (root.barShown) root.popoutPanel?.togglePin(root)
    }

    property Component popout: Component {
        Item {
            id: island

            implicitWidth: 486 + root.lyricsWidth
            implicitHeight: 190 + root.lyricsHeight

            Component.onCompleted: {
                root.fetchLyrics()
                root.anchor(nowPlaying.position)
            }

            
// Pure-vector album-accent atmosphere (zero blur shader, zero offscreen FBO)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                visible: root.hasTrack && ControlBus.mediaShowDepthColor
                radius: Math.max(0, root.popoutCornerRadius - 1)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: Qt.alpha(root.accent, root.bar.theme.dark ? 0.26 : 0.17)
                        Behavior on color { ColorAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    }
                    GradientStop {
                        position: 0.48
                        color: Qt.alpha(root.bar.theme.colors.background, root.bar.theme.dark ? 0.08 : 0.05)
                        Behavior on color { ColorAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    }
                    GradientStop {
                        position: 1.0
                        color: Qt.alpha(root.brightAccent, root.bar.theme.dark ? 0.16 : 0.11)
                        Behavior on color { ColorAnimation { duration: 500; easing.type: Easing.InOutCubic } }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.alpha(root.brightAccent, root.bar.theme.dark ? 0.08 : 0.12) }
                        GradientStop { position: 0.65; color: "transparent" }
                        GradientStop { position: 1.0; color: Qt.alpha("#000000", root.bar.theme.dark ? 0.22 : 0.04) }
                    }
                }
            }

            // THE VISUALIZER — supports Bars, Mirror, Waves, Dots, and None
            Item {
                id: visualizer

                readonly property string preset: ControlBus.mediaVisualizerPreset
                anchors.fill: parent
                clip: true
                visible: ControlBus.mediaShowVisualizer && preset !== "none"
                opacity: nowPlaying.playing ? 1 : 0.22

                Behavior on opacity {
                    NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
                }

                // Preset: Bars / Mirror
                Repeater {
                    model: (visualizer.preset === "bars" || visualizer.preset === "mirror") ? 36 : 0

                    delegate: Rectangle {
                        required property int index
                        readonly property real level: Math.min(1, popupAudioLevels.levels[index] ?? 0)
                        readonly property bool mirrored: visualizer.preset === "mirror"

                        x: Math.round(index * visualizer.width / 36)
                        width: Math.max(2, Math.floor(visualizer.width / 36) - 3)
                        height: mirrored ? Math.max(4, 4 + level * visualizer.height * 0.72) : (2 + level * 110)
                        y: mirrored ? (visualizer.height - height) / 2 : (visualizer.height - height - 4)
                        radius: Math.min(2, width / 2)
                        color: mirrored ? root.brightAccent : root.accent
                        opacity: mirrored ? 0.22 + level * 0.18 : 0.28
                    }
                }

                // Preset: Dots
                Repeater {
                    model: visualizer.preset === "dots" ? 28 : 0

                    delegate: Item {
                        required property int index
                        readonly property real level: Math.min(1, popupAudioLevels.levels[Math.min(35, Math.floor(index * 36 / 28))] ?? 0)
                        readonly property int dotCount: Math.max(1, Math.round(level * 9))

                        x: Math.round(index * visualizer.width / 28)
                        width: Math.max(4, Math.floor(visualizer.width / 28) - 2)
                        height: visualizer.height

                        Repeater {
                            model: 9
                            delegate: Rectangle {
                                required property int index
                                readonly property bool lit: index < parent.dotCount
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 4
                                height: 4
                                radius: 2
                                y: visualizer.height - 10 - index * 9
                                color: index >= 6 ? root.brightAccent : root.accent
                                opacity: lit ? 0.42 : 0.0
                            }
                        }
                    }
                }

                // Preset: Waves (lightweight Canvas stroke + soft fill)
                Canvas {
                    id: waveCanvas
                    anchors.fill: parent
                    visible: visualizer.preset === "waves"

                    Connections {
                        target: popupAudioLevels
                        enabled: waveCanvas.visible && root.popoutShown && nowPlaying.playing
                        function onLevelsChanged() {
                            waveCanvas.requestPaint()
                        }
                    }

                    onVisibleChanged: if (visible) requestPaint()
                    onWidthChanged: if (visible) requestPaint()
                    onHeightChanged: if (visible) requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        const lv = popupAudioLevels.levels || []
                        const n = Math.max(2, lv.length || 36)
                        const baseY = height * 0.78
                        const amp = height * 0.44

                        const drawWave = (scale, alpha, strokeOnly) => {
                            ctx.beginPath()
                            if (!strokeOnly)
                                ctx.moveTo(0, height)
                            for (let i = 0; i < n; i++) {
                                const x = (i / (n - 1)) * width
                                const v = Math.min(1, lv[i] || 0) * scale
                                const y = baseY - v * amp
                                if (i === 0) {
                                    if (strokeOnly) ctx.moveTo(x, y)
                                    else ctx.lineTo(x, y)
                                } else {
                                    const prevX = ((i - 1) / (n - 1)) * width
                                    const prevV = Math.min(1, lv[i - 1] || 0) * scale
                                    const prevY = baseY - prevV * amp
                                    const midX = (prevX + x) * 0.5
                                    ctx.quadraticCurveTo(prevX, prevY, midX, (prevY + y) * 0.5)
                                }
                            }
                            if (!strokeOnly) {
                                ctx.lineTo(width, height)
                                ctx.closePath()
                                ctx.fillStyle = root.rgbaCss(root.accent, alpha)
                                ctx.fill()
                            } else {
                                ctx.strokeStyle = root.rgbaCss(root.brightAccent, alpha)
                                ctx.lineWidth = 2
                                ctx.stroke()
                            }
                        }
                        drawWave(0.82, 0.16, false)
                        drawWave(1.0, 0.34, true)
                    }
                }

            }

            // THE CONTENTS — switches cleanly between horizontal (side)
            // and vertical (below) expansion based on mediaLyricsLayout
            GridLayout {
                anchors.fill: parent
                anchors.margins: 18
                columns: root.lyricsVertical ? 1 : 2
                columnSpacing: root.lyricsVertical ? 0 : 18
                rowSpacing: root.lyricsVertical ? 14 : 0
                visible: root.hasTrack

                RowLayout {
                    Layout.fillWidth: root.lyricsVertical
                    Layout.preferredWidth: root.lyricsVertical ? -1 : 450
                    Layout.fillHeight: !root.lyricsVertical
                    Layout.preferredHeight: root.lyricsVertical ? 154 : -1
                    spacing: 18

                // The expanded cover uses the same antialiased circular mask as the bar thumb.
                CircularArtwork {
                    Layout.preferredWidth: 128
                    Layout.preferredHeight: 128
                    Layout.minimumWidth: 128
                    Layout.maximumWidth: 128
                    Layout.minimumHeight: 128
                    Layout.maximumHeight: 128
                    Layout.alignment: Qt.AlignVCenter
                    diameter: 128
                    cornerRadius: 16
                    artworkSource: nowPlaying.thumbnail
                    iconSize: 44
                    transformOrigin: Item.Center
                    scale: nowPlaying.playing ? 1.0 : 0.91
                    opacity: nowPlaying.playing ? 1.0 : 0.88
                    Behavior on scale {
                        NumberAnimation {
                            duration: 520
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: ControlBus.ms(360); easing.type: Easing.OutCubic }
                    }
                }

                ColumnLayout {

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 8

                    // The title
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: nowPlaying.title || qsTr("Now playing")
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.bar.theme.colors.text
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: ControlBus.fs(16)
                            font.weight: Font.DemiBold
                            font.letterSpacing: -0.25
                        }
                    }

                    // The artist, in the track's own accent
                    Text {
                        Layout.fillWidth: true
                        visible: (nowPlaying.artist || "").length > 0
                        text: nowPlaying.artist
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.accent
                        Behavior on color { ColorAnimation { duration: 420; easing.type: Easing.InOutCubic } }
                        font.family: root.bar.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(13)
                        font.weight: Font.Medium
                    }

                    // The seek bar — press and drag to seek, the knob follows
                    Item {
                        id: seekBar

                        readonly property real fraction: seekArea.pressed ? seekArea.fraction
                            : nowPlaying.duration > 0
                                ? Math.min(1, Math.max(0, root.playhead / nowPlaying.duration))
                                : 0

                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        implicitHeight: 14
                        enabled: nowPlaying.available && nowPlaying.duration > 0

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 4
                            radius: 2
                            color: Qt.alpha(root.bar.theme.colors.text, 0.16)

                            Rectangle {
                                width: parent.width * seekBar.fraction
                                height: parent.height
                                radius: 2
                                color: root.accent
                            }
                        }

                        Rectangle {
                            visible: seekBar.enabled
                            anchors.verticalCenter: parent.verticalCenter
                            x: (parent.width - width) * seekBar.fraction
                            width: 11
                            height: 11
                            radius: 6
                            color: root.accent
                            border.width: 2
                            border.color: root.bar.theme.dark ? Qt.alpha("#000000", 0.25) : "#FFFFFF"
                            scale: seekArea.pressed ? 1.18 : 1

                            Behavior on scale { NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic } }
                        }

                        MouseArea {
                            id: seekArea

                            property real fraction: 0

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => fraction = Math.max(0, Math.min(1, mouse.x / width))
                            onPositionChanged: mouse => fraction = Math.max(0, Math.min(1, mouse.x / width))
                            onReleased: {
                                if (nowPlaying.duration > 0)
                                    nowPlaying.seek(fraction * nowPlaying.duration)
                            }
                        }
                    }

                    // The times at the seek bar's ends
                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: root.formatTime(root.playhead)
                            color: root.bar.theme.colors.textTertiary
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: ControlBus.fs(10)
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.formatTime(nowPlaying.duration)
                            color: root.bar.theme.colors.textTertiary
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: ControlBus.fs(10)
                        }
                    }

                    // The controls — the big play circle between the skips
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        PlayerButton {
                            icon: "shuffle"
                            iconSize: 15
                            boxSize: 32
                            onClicked: nowPlaying.toggleShuffle()
                        }

                        PlayerButton {
                            icon: "skip_previous"
                            iconSize: 22
                            boxSize: 38
                            onClicked: nowPlaying.previous()
                        }

                        // Play / pause — the big accent circle
                        Rectangle {

                            implicitWidth: 46
                            implicitHeight: 46
                            radius: 23
                            color: playArea.pressed
                                ? Qt.alpha(root.accent, 0.82)
                                : playArea.containsMouse
                                    ? Qt.alpha(root.accent, 0.92)
                                    : root.accent
                            scale: playArea.pressed ? 0.89 : (playArea.containsMouse ? 1.06 : 1.0)

                            Behavior on color { ColorAnimation { duration: ControlBus.ms(180); easing.type: Easing.OutCubic } }
                            Behavior on scale {
                                NumberAnimation {
                                    duration: playArea.pressed ? 90 : 280
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: playArea.pressed ? [0.4, 0.0, 1.0, 1.0, 1, 1] : [0.22, 1.0, 0.36, 1.0, 1, 1]
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: nowPlaying.playing ? "pause" : "play_arrow"
                                textFormat: Text.PlainText
                                color: root.bar.theme.dark ? Qt.alpha("#000000", 0.85) : "#FFFFFF"
                                font.family: root.bar.theme.popup.iconFont.family
                                font.pixelSize: 24
                            }

                            MouseArea {
                                id: playArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: nowPlaying.playPause()
                            }
                        }

                        PlayerButton {
                            icon: "skip_next"
                            iconSize: 22
                            boxSize: 38
                            onClicked: nowPlaying.next()
                        }

                        PlayerButton {
                            icon: nowPlaying.repeat === "track" ? "repeat_one" : "repeat"
                            iconSize: 15
                            boxSize: 32
                            lit: nowPlaying.repeat !== "none"
                            opacity: nowPlaying.canRepeat ? 1 : 0.35
                            onClicked: nowPlaying.cycleRepeat()
                        }

                        Item { Layout.fillWidth: true }

                        // The lyrics pill — widens the island for the lyrics
                        Rectangle {
                            id: lyricsButton
                            visible: ControlBus.mediaShowLyrics

                            readonly property bool usable: root.lyricsState === "ready"
                                || root.lyricsState === "loading"
                                || root.lyricsState === "error"
                                || root.lyricsExpanded

                            implicitWidth: lyricsRow.implicitWidth + 20
                            implicitHeight: 28
                            radius: height / 2
                            color: root.lyricsExpanded
                                ? Qt.alpha(root.accent, 0.22)
                                : lyricsMouse.containsMouse && usable
                                    ? Qt.alpha(root.bar.theme.colors.text, 0.10)
                                    : "transparent"
                            border.width: 1
                            border.color: root.lyricsExpanded
                                ? Qt.alpha(root.accent, 0.40)
                                : Qt.alpha(root.bar.theme.colors.text, 0.14)
                            opacity: usable ? 1 : 0.45
                            scale: lyricsMouse.pressed ? 0.94 : 1

                            Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                            Behavior on scale { NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic } }

                            Row {
                                id: lyricsRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    id: lyricsPillGlyph
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.lyricsState === "loading" ? "progress_activity" : "lyrics"
                                    textFormat: Text.PlainText
                                    color: root.lyricsExpanded || root.lyricsState === "loading"
                                        ? root.accent
                                        : root.bar.theme.colors.textSecondary
                                    font.family: root.bar.theme.popup.iconFont.family
                                    font.pixelSize: 13
                                    RotationAnimation on rotation {
                                        running: root.lyricsState === "loading"
                                        from: 0
                                        to: 360
                                        duration: 850
                                        loops: Animation.Infinite
                                        onStopped: lyricsPillGlyph.rotation = 0
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Lyrics")
                                    textFormat: Text.PlainText
                                    color: root.lyricsExpanded ? root.accent : root.bar.theme.colors.textSecondary
                                    font.family: root.bar.theme.popup.font.family
                                    font.pixelSize: ControlBus.fs(11)
                                    font.weight: Font.Medium
                                }
                            }

                            MouseArea {
                                id: lyricsMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: lyricsButton.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (root.lyricsState === "error") {
                                        root.retryLyrics()
                                        return
                                    }
                                    if (!lyricsButton.usable)
                                        return
                                    root.lyricsExpanded = !root.lyricsExpanded
                                    if (root.lyricsExpanded && root.lyricsState !== "ready" && nowPlaying.available)
                                        root.fetchLyrics()
                                    if (root.lyricsExpanded)
                                        Qt.callLater(() => {
                                            if (root.lyricsExpanded && root.popoutPanel?.visible)
                                                root.popoutPanel.raise()
                                        })
                                }
                            }
                        }
                    }
                }

                }

                // THE LYRICS — original SimplyBar centered glowing style
                Item {
                    id: lyricsPane

                    Layout.fillWidth: root.lyricsVertical
                    Layout.preferredWidth: root.lyricsVertical ? -1 : root.lyricsWidth
                    Layout.fillHeight: !root.lyricsVertical
                    Layout.preferredHeight: root.lyricsVertical ? root.lyricsHeight : -1
                    visible: root.lyricsVertical ? (root.lyricsHeight > 1) : (root.lyricsWidth > 1)
                    opacity: root.lyricsExpanded ? 1.0 : 0.0
                    clip: true

                    Behavior on opacity {
                        NumberAnimation {
                            duration: ControlBus.motionFadeDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ControlBus.motionFadeInCurve
                        }
                    }

                    // The bass, 0 to 1, for the current line's glow
                    readonly property real beat: {
                        const levels = popupAudioLevels.levels || []
                        const count = Math.min(6, levels.length)
                        let sum = 0
                        for (let i = 0; i < count; i++)
                            sum += levels[i]
                        return count > 0 ? sum / count : 0
                    }

                    onVisibleChanged: {
                        if (visible && root.lyricIndex >= 0)
                            Qt.callLater(scrollToCurrent)
                    }

                    function scrollToCurrent() {
                        const item = lyricRepeater.itemAt(root.lyricIndex)
                        scroll.to = item ? Math.max(-lyricFlick.topMargin, Math.min(
                            lyricFlick.contentHeight - lyricFlick.height + lyricFlick.bottomMargin,
                            item.y + item.height / 2 - lyricFlick.height / 2)) : -lyricFlick.topMargin
                        scroll.restart()
                    }

                    Connections {
                        target: root

                        function onLyricIndexChanged() {
                            lyricsPane.scrollToCurrent()
                        }

                        function onLyricsChanged() {
                            scroll.stop()
                            lyricFlick.contentY = -lyricFlick.topMargin
                        }
                    }

                    Item {

                        x: 0
                        y: 0
                        width: root.lyricsVertical ? parent.width : Math.max(parent.width, 350)
                        height: root.lyricsVertical ? Math.max(parent.height, 248) : parent.height

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: 18
                            color: root.bar.theme.colors.card
                            border.width: 1
                            border.color: root.bar.theme.colors.cardBorder
                        }

                        Flickable {
                            id: lyricFlick

                            readonly property bool showCredit: root.lyrics.length > 0 && root.lyricsRequiresCredit && root.lyricsSource.length > 0
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            anchors.topMargin: 14
                            anchors.bottomMargin: showCredit ? 24 : 14
                            contentWidth: width
                            contentHeight: lyricColumn.height
                            topMargin: height / 2
                            bottomMargin: height / 2
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            NumberAnimation {
                                id: scroll

                                target: lyricFlick
                                property: "contentY"
                                duration: Math.round(ControlBus.motionSpatialDuration * 1.8)
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: ControlBus.motionSpatialCurve
                            }

                            Column {
                                id: lyricColumn

                                width: lyricFlick.width
                                spacing: 18

                                Repeater {
                                    id: lyricRepeater

                                    model: root.lyrics

                                    delegate: Item {
                                        id: line

                                        required property var modelData
                                        required property int index
                                        readonly property bool synced: modelData.time >= 0
                                        readonly property bool current: index === root.lyricIndex
                                        readonly property int distance: synced && root.lyricIndex >= 0
                                            ? Math.abs(index - root.lyricIndex) : 0
                                        readonly property bool past: synced && root.lyricIndex >= 0 && index < root.lyricIndex
                                        readonly property bool hasWords: Boolean(modelData.words && modelData.words.length > 0)
                                        readonly property bool showWordFlow: current && hasWords
                                        readonly property color lineActiveColor: root.brightAccent
                                        readonly property color linePastColor: Qt.alpha(root.brightAccent, 0.68)
                                        readonly property color lineUpcomingColor: Qt.alpha(root.bar.theme.colors.textSecondary, 0.46)
                                        readonly property color wordMutedColor: Qt.alpha(root.bar.theme.colors.textSecondary, 0.32)

                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: lyricColumn.width / 1.15
                                        implicitHeight: showWordFlow ? activeWordsFlow.implicitHeight : lyricText.implicitHeight
                                        height: implicitHeight
                                        transformOrigin: Item.Center
                                        scale: current ? 1.10 : (!synced || distance === 0 ? 1.0 : 0.92)
                                        opacity: current ? 1.0 : (!synced ? 0.85 : (distance === 0 ? 0.85 : Math.max(0.28, 0.62 - (distance - 1) * 0.12)))

                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: ControlBus.motionSpatialDuration
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: ControlBus.motionSpatialCurve
                                            }
                                        }
                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Math.round(ControlBus.motionFadeDuration * 1.5)
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: ControlBus.motionFadeInCurve
                                            }
                                        }

                                        layer.enabled: synced && distance <= 3
                                        layer.effect: MultiEffect {
                                            blurEnabled: !line.current
                                            blur: Math.min(1, line.distance * 0.28)
                                            blurMax: 12
                                            shadowEnabled: line.current
                                            shadowColor: root.brightAccent
                                            shadowHorizontalOffset: 0
                                            shadowVerticalOffset: 0
                                            shadowBlur: 0.68
                                            shadowOpacity: 0.22 + 0.46 * lyricsPane.beat
                                        }

                                        // Standard line view (inactive lines, line-synced, or plain lyrics)
                                        Text {
                                            id: lyricText

                                            visible: !line.showWordFlow
                                            width: parent.width
                                            text: line.modelData.text || "♪"
                                            textFormat: Text.PlainText
                                            wrapMode: Text.Wrap
                                            horizontalAlignment: Text.AlignHCenter
                                            color: line.current ? line.lineActiveColor
                                                : (line.past ? line.linePastColor : line.lineUpcomingColor)
                                            font.family: root.bar.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(16)
                                            font.weight: line.current ? Font.Bold : Font.Medium

                                            Behavior on color {
                                                ColorAnimation { duration: ControlBus.ms(280); easing.type: Easing.OutCubic }
                                            }
                                        }

                                        // Measures word widths so wrapped word-synced rows center like Text.AlignHCenter
                                        TextMetrics {
                                            id: wordMetrics

                                            font.family: root.bar.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(16)
                                            font.weight: Font.Bold
                                        }

                                        readonly property var wrappedWordRows: {
                                            if (!line.showWordFlow)
                                                return []
                                            const words = line.modelData.words
                                            const maxW = Math.max(40, line.width)
                                            const rows = []
                                            let cur = []
                                            let curW = 0
                                            for (let i = 0; i < words.length; i++) {
                                                const w = words[i]
                                                const txt = String(w.text || "").replace(/ /g, "\u00a0")
                                                wordMetrics.text = txt
                                                const wW = Math.ceil(wordMetrics.advanceWidth)
                                                if (cur.length > 0 && curW + wW > maxW) {
                                                    rows.push(cur)
                                                    cur = []
                                                    curW = 0
                                                }
                                                cur.push({ text: txt, wordIndex: i })
                                                curW += wW
                                            }
                                            if (cur.length > 0)
                                                rows.push(cur)
                                            return rows
                                        }

                                        // Word-synced line view: centered wrapped rows + sliding album-color wipe + gentle active-word zoom
                                        Column {
                                            id: activeWordsFlow

                                            visible: line.showWordFlow
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: parent.width
                                            spacing: 2

                                            Repeater {
                                                model: line.wrappedWordRows

                                                delegate: Row {
                                                    id: wordRow

                                                    required property var modelData
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    spacing: 0

                                                    Repeater {
                                                        model: wordRow.modelData

                                                        delegate: Item {
                                                            id: wordItem

                                                            required property var modelData

                                                            readonly property var timing: root.lyricWordTiming(line.index, wordItem.modelData.wordIndex)
                                                            readonly property real wStart: timing.start
                                                            readonly property real wEnd: timing.end
                                                            readonly property real rawProgress: wStart < 0 ? 0
                                                                : Math.max(0, Math.min(1, (root.lyricTime - wStart) / Math.max(0.04, wEnd - wStart)))
                                                            readonly property bool isWordActive: wStart >= 0 && root.lyricTime >= wStart && root.lyricTime < wEnd
                                                            readonly property real zoomPeak: isWordActive ? (1.0 + 0.08 * Math.sin(rawProgress * Math.PI)) : 1.0

                                                            width: wordBase.implicitWidth
                                                            height: wordBase.implicitHeight
                                                            transformOrigin: Item.Center
                                                            scale: zoomPeak
                                                            z: isWordActive ? 2 : 0

                                                            Behavior on scale {
                                                                NumberAnimation {
                                                                    duration: ControlBus.ms(140)
                                                                    easing.type: Easing.OutCubic
                                                                }
                                                            }

                                                            // Muted album-tinted base text (unsung portion)
                                                            Text {
                                                                id: wordBase

                                                                text: wordItem.modelData.text
                                                                textFormat: Text.PlainText
                                                                color: line.wordMutedColor
                                                                font.family: root.bar.theme.popup.font.family
                                                                font.pixelSize: ControlBus.fs(16)
                                                                font.weight: Font.Bold

                                                                Behavior on color {
                                                                    ColorAnimation { duration: ControlBus.ms(320); easing.type: Easing.OutCubic }
                                                                }
                                                            }

                                                            // Smooth sliding album-colored fill across actual word glyphs
                                                            Item {

                                                                anchors.top: wordBase.top
                                                                anchors.bottom: wordBase.bottom
                                                                anchors.left: wordBase.left
                                                                width: wordBase.implicitWidth * wordItem.rawProgress
                                                                clip: true

                                                                Behavior on width {
                                                                    NumberAnimation {
                                                                        duration: ControlBus.ms(45)
                                                                        easing.type: Easing.Linear
                                                                    }
                                                                }

                                                                Text {
                                                                    text: wordBase.text
                                                                    textFormat: Text.PlainText
                                                                    color: line.lineActiveColor
                                                                    font: wordBase.font

                                                                    Behavior on color {
                                                                        ColorAnimation { duration: ControlBus.ms(320); easing.type: Easing.OutCubic }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                                                                TapHandler {
                                            enabled: line.synced && nowPlaying.duration > 0
                                            onTapped: nowPlaying.seek(line.modelData.time)
                                        }
                                    }
                                }
                            }
                        }

                        // Clickable provider credit — only shown when the active provider requires attribution
                        Text {
                            visible: root.lyrics.length > 0 && root.lyricsRequiresCredit && root.lyricsSource.length > 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 7
                            text: qsTr("Lyrics · %1").arg(root.lyricsSource)
                            textFormat: Text.PlainText
                            color: creditMouse.containsMouse
                                ? root.accent
                                : Qt.alpha(root.bar.theme.colors.textTertiary, 0.78)
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: ControlBus.fs(10)
                            font.weight: Font.Medium

                            MouseArea {
                                id: creditMouse
                                anchors.fill: parent
                                anchors.margins: -3
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.lyricsSourceUrl.length > 0)
                                        Qt.openUrlExternally(root.lyricsSourceUrl)
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: root.lyrics.length === 0
                            spacing: 8

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.lyricsState === "loading" ? qsTr("Finding..")
                                    : root.lyricsState === "error"
                                        ? (ControlBus.isOnline ? qsTr("Couldn't reach the lyrics service")
                                            : qsTr("You're offline"))
                                        : qsTr("No lyrics found")
                                color: root.bar.theme.colors.textTertiary
                                font.family: root.bar.theme.popup.font.family
                                font.pixelSize: ControlBus.fs(12)
                            }

                            Rectangle {
                                visible: root.lyricsState === "error"
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: lyricRetryLbl.implicitWidth + 22
                                implicitHeight: 24
                                radius: 12
                                color: lyricRetryMouse.containsMouse
                                    ? Qt.alpha(root.accent, 0.22)
                                    : Qt.alpha(root.accent, 0.14)
                                border.width: 1
                                border.color: Qt.alpha(root.accent, 0.32)

                                Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }

                                Text {
                                    id: lyricRetryLbl
                                    anchors.centerIn: parent
                                    text: qsTr("Retry")
                                    color: root.accent
                                    font.family: root.bar.theme.popup.font.family
                                    font.pixelSize: ControlBus.fs(11)
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: lyricRetryMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.retryLyrics()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
