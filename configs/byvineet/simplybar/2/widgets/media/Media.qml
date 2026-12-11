pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../bus"

// ─────────────────────────────────────────────────────────────
// Premium Media — the bar's compact now-playing island.
//
// On hover the WIDGET stretches a little (the track's name gets
// room to breathe) and the shared hover panel opens as a clean,
// rounded glass card: a circular cover, track details, seek bar,
// controls and horizontal spectrum bars. The LYRICS pill widens the island
// sideways with the same spring, and the synced words fill in
// dashboard media tab carried over whole. A click plays or pauses.
// ─────────────────────────────────────────────────────────────
Item {
    id: root

    required property BarBase bar

    // Shared popout shape and its artwork-backed surface.
    property real popoutConnectorGap: 10
    property real popoutCornerRadius: bar.theme.popup.radius
    property real popoutPadding: 0
    readonly property url popoutBackdropSource: nowPlaying.thumbnail || ""

    // Bar widgets are measured from their root implicit size. Without these
    // dimensions the centred RowLayout has no footprint, so the widget can
    // silently collapse to zero width/height and disappear from the bar.
    readonly property bool hasTrack: ControlBus.mediaEnabled && nowPlaying.available && (nowPlaying.title || "").trim().length > 0
    visible: hasTrack
    implicitWidth: hasTrack ? Math.max(148, Math.min(292, barRow.implicitWidth + 18)) : 0
    implicitHeight: hasTrack ? 28 : 0

    onHasTrackChanged: {
        ControlBus.hasMediaAccent = hasTrack
        if (!hasTrack) {
            lyricsExpanded = false
            lyricsWidth = 0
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
            else if (!ControlBus.isOnline && root.activeLyricsRequest) {
                root.abortLyricsRequest()
                root.lyricsState = "error"
            }
        }
    }
    readonly property real songProgress: nowPlaying.duration > 0
        ? Math.min(1, Math.max(0, nowPlaying.position / nowPlaying.duration))
        : 0

    property real smoothProgress: songProgress

    Behavior on accent {
        ColorAnimation { duration: 280; easing.type: Easing.InOutCubic }
    }

    // The shared hover panel — the island's life support
    readonly property var popoutPanel: bar.popout ?? null
    readonly property bool popoutShown: popoutPanel !== null
        && popoutPanel.visible && popoutPanel.widget === root
    onPopoutShownChanged: {
        if (popoutShown)
            fetchLyrics()
    }

    // ─────────────────────────────────────────
    // LYRICS — the pane that widens the island
    // ─────────────────────────────────────────

    // The lyrics pane's width, eased in and out to widen the whole
    // island with it, dynamic-island style
    property real lyricsWidth: 0
    Behavior on lyricsWidth {
        NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
    }
    property bool lyricsExpanded: false

    // The shared bar popout reads this property. Keeping the lyrics pane open
    // pins the player island in place while the playhead/lyrics are updating.
    readonly property bool keepOpen: lyricsExpanded

    onLyricsExpandedChanged: {
        // Expansion is user state, not a side effect of lyric availability.
        // Keep the pane's width even while a new track/session is loading.
        lyricsWidth = lyricsExpanded ? 320 : 0
        if (lyricsExpanded)
            Qt.callLater(() => {
                if (root.lyricsExpanded && root.popoutPanel?.visible)
                    root.popoutPanel.raise()
            })
    }

    // Look up synced lyrics using the current track title and artist.
    // Each line includes its time in seconds, or -1 when unsynced.
    property var lyrics: []
    property string lyricsKey: ""
    property string lyricsTrackKey: ""
    property var lyricsCache: ({})
    property var activeLyricsRequest: null
    // loading, ready, error or none
    property string lyricsState: "none"
    // Where the track is, on a clock of its own: it runs from the last
    // anchor while playing and only takes Windows' position again when
    // that differs by more than resyncThreshold seconds (a seek, a new
    // track), because the position Windows reports often lags a little
    // and would make the lyrics step back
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

    // Seconds the lyrics wait behind the track; synced lyrics mark when a
    // line starts, so a little delay keeps the fill on the voice instead
    // of ahead of it
    readonly property real lyricsDelay: ControlBus.mediaLyricsOffsetMs / 1000
    readonly property real lyricTime: playhead - lyricsDelay

    readonly property int lyricIndex: {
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

    // Synced lyrics: [mm:ss.xx] starts a line; enhanced ones also carry
    // <mm:ss.xx> before words, kept as marks with the character they
    // start at, so those lines fill word by word on time
    function parseLrc(text: string): var {
        const lines = []
        const lineTag = /\[(\d+):(\d{1,2})(?:\.(\d{1,3}))?\]/g
        const wordTag = /<(\d+):(\d{1,2})(?:\.(\d{1,3}))?>/g
        const secondsFromParts = (minutes, seconds, fraction) => {
            const fractionText = String(fraction || "")
            const decimal = fractionText.length > 0 ? Number("0." + fractionText) : 0
            return Number(minutes) * 60 + Number(seconds) + decimal
        }
        for (const rawLine of String(text || "").split(/\r?\n/)) {
            const raw = rawLine.trim()
            if (!raw)
                continue
            const body = raw.replace(/\[[^\]]*\]/g, "")
            const marks = []
            let words = ""
            let last = 0
            let match
            wordTag.lastIndex = 0
            while ((match = wordTag.exec(body)) !== null) {
                words += body.slice(last, match.index)
                marks.push({
                    time: secondsFromParts(match[1], match[2], match[3]),
                    offset: words.length
                })
                last = match.index + match[0].length
            }
            words += body.slice(last)
            const trimmed = words.replace(/^\s+/, "")
            const shift = words.length - trimmed.length
            words = trimmed.replace(/\s+$/, "")
            if (!words)
                continue
            for (const mark of marks)
                mark.offset = Math.max(0, Math.min(words.length, mark.offset - shift))
            lineTag.lastIndex = 0
            while ((match = lineTag.exec(raw)) !== null) {
                lines.push({
                    time: secondsFromParts(match[1], match[2], match[3]),
                    text: words,
                    marks: marks
                })
            }
        }
        return lines.sort((a, b) => a.time - b.time)
    }

    // Character timing used by the synced karaoke line. Keep this helper
    // alongside parseLrc: the lyric Text delegates depend on all three
    // rendering helpers below.
    property real charSeconds: 0.11

    function sungChars(index: int, at: real): real {
        const line = lyrics[index]
        if (!line || Number(line.time) < 0)
            return 0

        const text = String(line.text || "")
        const length = text.length
        const marks = Array.isArray(line.marks) ? line.marks : []
        if (marks.length > 0) {
            let chars = 0
            for (let i = 0; i < marks.length; i++) {
                const mark = marks[i]
                const next = marks[i + 1]
                if (at < Number(mark.time))
                    break
                const start = Math.max(0, Math.min(length, Number(mark.offset) || 0))
                const end = next ? Math.max(start, Math.min(length, Number(next.offset) || 0)) : length
                const span = next
                    ? Math.max(0.05, Number(next.time) - Number(mark.time))
                    : Math.max(0.3, (end - start) * charSeconds)
                chars = start + (end - start) * Math.min(1, Math.max(0, (at - Number(mark.time)) / span))
            }
            return chars
        }

        const nextLine = lyrics[index + 1]
        const gap = nextLine && Number(nextLine.time) >= 0
            ? Number(nextLine.time) - Number(line.time) : 4
        const span = Math.max(0.6, Math.min(gap * 0.9, length * charSeconds))
        return length * Math.max(0, Math.min(1, (at - Number(line.time)) / span))
    }

    function escapeHtml(text: string): string {
        return String(text || "").replace(/&/g, "&amp;")
            .replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function karaoke(text: string, chars: real, lit: color, dim: color): string {
        const safeText = String(text || "")
        const whole = Math.max(0, Math.min(safeText.length, Math.floor(Number(chars) || 0)))
        const edge = safeText.charAt(whole)
        const tint = Qt.tint(dim, Qt.alpha(lit, Math.max(0, Math.min(1, (Number(chars) || 0) - whole))))
        return `<span style=\"color:${lit}\">${escapeHtml(safeText.slice(0, whole))}</span>`
            + (edge ? `<span style=\"color:${tint}\">${escapeHtml(edge)}</span>` : "")
            + `<span style=\"color:${dim}\">${escapeHtml(safeText.slice(whole + 1))}</span>`
    }

    function abortLyricsRequest() {
        if (!activeLyricsRequest)
            return
        try {
            activeLyricsRequest.onreadystatechange = null
            activeLyricsRequest.onerror = null
            activeLyricsRequest.abort()
        } catch (e) { }
        activeLyricsRequest = null
    }

    function currentLyricsTrackKey(): string {
        return nowPlaying.available && nowPlaying.title
            ? `${String(nowPlaying.artist || "").trim()}|${String(nowPlaying.title || "").trim()}`
            : ""
    }

    function handleTrackChanged() {
        const key = currentLyricsTrackKey()
        if (key === lyricsTrackKey)
            return
        lyricsTrackKey = key
        abortLyricsRequest()
        lyricsKey = ""
        lyrics = []
        lyricsState = "none"
        anchor(nowPlaying.position)
        if (key !== "" && (popoutShown || lyricsExpanded))
            fetchLyrics()
    }

    function normalizedMetadata(value): string {
        return String(value || "").toLowerCase()
            .normalize("NFD").replace(/[\u0300-\u036f]/g, "")
            .replace(/[^a-z0-9]+/g, " ")
            .replace(/\s+/g, " ").trim()
    }

    function chooseLyricsResult(results: var): var {
        if (!Array.isArray(results) || results.length === 0)
            return null
        const wantedTitle = normalizedMetadata(nowPlaying.title)
        const wantedArtist = normalizedMetadata(nowPlaying.artist)
        const wantedDuration = Number(nowPlaying.duration) || 0
        let best = null
        let bestScore = -Infinity
        for (let i = 0; i < results.length; i++) {
            const item = results[i]
            if (!item || (!item.syncedLyrics && !item.plainLyrics))
                continue
            const title = normalizedMetadata(item.trackName)
            const artist = normalizedMetadata(item.artistName)
            const exactTitle = title === wantedTitle
            const partialTitle = title && wantedTitle && (title.includes(wantedTitle) || wantedTitle.includes(title))
            const exactArtist = artist === wantedArtist && wantedArtist !== ""
            const partialArtist = artist && wantedArtist && (artist.includes(wantedArtist) || wantedArtist.includes(artist))
            // A nearby title or artist is not enough by itself. Search results can
            // include covers, live editions, and same-name tracks.
            if (!exactTitle && !partialTitle)
                continue
            if (wantedArtist && artist && !exactArtist && !partialArtist)
                continue
            let score = exactTitle ? 100 : 48
            if (exactArtist) score += 65
            else if (partialArtist) score += 28
            if (item.syncedLyrics) score += 35
            if (wantedDuration > 0 && Number(item.duration) > 0)
                score -= Math.min(60, Math.abs(Number(item.duration) - wantedDuration) * 1.6)
            if (score > bestScore) {
                bestScore = score
                best = item
            }
        }
        return bestScore >= 42 ? best : null
    }

    function rememberLyrics(key: string, lines: var, state: string) {
        const next = Object.assign({}, lyricsCache)
        next[key] = { lines: lines, state: state, savedAt: Date.now() }
        const keys = Object.keys(next).sort((a, b) => next[a].savedAt - next[b].savedAt)
        while (keys.length > 24)
            delete next[keys.shift()]
        lyricsCache = next
    }

    // A retry bypasses a cached empty result and starts a fresh request.
    function retryLyrics() {
        const key = currentLyricsTrackKey()
        if (key) {
            const next = Object.assign({}, lyricsCache)
            delete next[key]
            lyricsCache = next
        }
        lyricsKey = ""
        fetchLyrics()
    }

    function fetchLyrics() {
        if (!ControlBus.mediaShowLyrics) {
            abortLyricsRequest()
            lyricsKey = ""
            lyrics = []
            lyricsState = "none"
            return
        }
        const key = currentLyricsTrackKey()
        if (key === lyricsKey)
            return
        abortLyricsRequest()
        lyricsKey = key
        lyrics = []
        if (key === "") {
            lyricsState = "none"
            return
        }

        const cached = lyricsCache[key]
        if (cached && Date.now() - Number(cached.savedAt || 0) < (cached.state === "ready" ? 7 * 86400000 : 60 * 60 * 1000)) {
            lyrics = cached.lines || []
            lyricsState = cached.state === "ready" && lyrics.length > 0 ? "ready" : "none"
            return
        }
        if (!ControlBus.isOnline) {
            lyricsState = "error"
            return
        }
        lyricsState = "loading"
        const request = new XMLHttpRequest()
        activeLyricsRequest = request
        request.timeout = 12000
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE || activeLyricsRequest !== request)
                return
            activeLyricsRequest = null
            if (key !== lyricsKey || key !== currentLyricsTrackKey())
                return
            if (request.status === 0 || request.status >= 500) {
                lyricsState = "error"
                return
            }
            let results = []
            try {
                results = request.status === 200 ? JSON.parse(request.responseText) : []
            } catch (error) {
                lyricsState = "error"
                return
            }
            const best = chooseLyricsResult(results)
            let nextLyrics = []
            if (best?.syncedLyrics)
                nextLyrics = parseLrc(best.syncedLyrics)
            else if (best?.plainLyrics)
                nextLyrics = String(best.plainLyrics).split(/\r?\n/)
                    .map(line => ({ time: -1, text: line.trim(), marks: [] }))
                    .filter(line => line.text.length > 0)
            lyrics = nextLyrics
            lyricsState = nextLyrics.length > 0 ? "ready" : "none"
            rememberLyrics(key, nextLyrics, lyricsState)
        }
        request.onerror = () => {
            if (activeLyricsRequest !== request || key !== lyricsKey)
                return
            activeLyricsRequest = null
            lyricsState = "error"
        }
        request.ontimeout = () => {
            if (activeLyricsRequest !== request || key !== lyricsKey)
                return
            activeLyricsRequest = null
            lyricsState = "error"
        }
        const artistQuery = nowPlaying.artist
            ? `&artist_name=${encodeURIComponent(nowPlaying.artist)}` : ""
        request.open("GET", `https://lrclib.net/api/search?track_name=${encodeURIComponent(nowPlaying.title)}${artistQuery}`)
        try {
            request.setRequestHeader("X-User-Agent", "SimplyBar/2.0.0 (https://github.com/byvineet/simplybar)")
        } catch (error) { }
        request.send()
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
    property bool accentGlow: false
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
        layer.enabled: true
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

            Behavior on color { ColorAnimation { duration: 150 } }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: playerButton.clicked()
        }

        scale: playerButton.pressed ? 0.88 : 1.0
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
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
        colorSampler.requestPaint()
    }

    NowPlaying {
        id: nowPlaying
        positionInterval: 500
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
        visible: false

        Image {
            id: sampleSource
            source: nowPlaying.thumbnail
            sourceSize: Qt.size(24, 24)
            asynchronous: true
            visible: false
            onStatusChanged: {
                if (status === Image.Ready)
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
        sensitivity: 74
        smoothness: 60
        autoGain: true
        framerate: 30
        running: root.hasTrack && nowPlaying.playing
    }

    // Higher-resolution analyser only runs while the media popout is open
    // and its visualizer is enabled, keeping idle CPU use low.
    AudioLevels {
        id: popupAudioLevels
        source: "auto"
        bands: 36
        stereo: false
        sensitivity: 74
        smoothness: 60
        autoGain: true
        framerate: 45
        running: root.hasTrack && nowPlaying.playing && root.popoutShown && ControlBus.mediaShowVisualizer
    }

    // The playhead, on the clock of its own, while the island shows
    Timer {
        interval: 33
        repeat: true
        running: root.popoutShown
        onTriggered: root.playhead = root.estimate()
    }

    // ── Scroll the island to change the system volume ──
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

    MouseArea {
        id: barMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function(mouse) {
            if (root.hasTrack)
                nowPlaying.playPause()
        }
        onWheel: function(wheel) {
            root.scrollVolume(wheel.angleDelta.y)
        }
    }

    // Keep the compact title row stable; the full player island opens on hover.
    property real titleMaxWidth: 150

    RowLayout {
        id: barRow
        anchors.centerIn: parent
        spacing: 7

        // Circular artwork with smooth 240ms OutQuad progress ring
        Item {
            width: 22
            height: 22
            Layout.alignment: Qt.AlignVCenter
            visible: root.hasTrack

            Canvas {
                id: thumbProgressRing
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

        // The track's name — the widget's width eases out for it on hover.
        // While scrolling, the volume level takes its place for a moment
        Item {
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: root.titleMaxWidth
            implicitWidth: Math.max(titleLabel.implicitWidth,
                root.volumeHintShown ? volumeLabel.implicitWidth : 0)
            implicitHeight: titleLabel.implicitHeight

            Label {
                id: titleLabel
                anchors.fill: parent
                visible: !root.volumeHintShown
                text: (nowPlaying.title || qsTr("Playing")) + (nowPlaying.artist ? " · " + nowPlaying.artist : "")
                color: root.bar.theme.colors.text
                font: root.bar.theme.bar.font
                elide: Text.ElideRight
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
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            Row {
                anchors.centerIn: parent
                spacing: 2

                Repeater {
    model: 5

    delegate: Rectangle {
        id: miniBar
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
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }
}
            }
        }
    }

    // ─────────────────────────────────────────
    // THE PLAYER POPUP — one shared glass surface. The circular
    // cover, controls and spectrum bars sit directly on it; lyrics
    // widen the same surface without creating a second card.
    // ─────────────────────────────────────────
    property Component popout: Component {
        Item {
            id: island

            implicitWidth: 486 + root.lyricsWidth
            implicitHeight: 190

            Component.onCompleted: {
                root.fetchLyrics()
                root.anchor(nowPlaying.position)
            }

            // The shared Popout window paints the only card surface. The album
            // art supplied through popoutBackdropSource is blurred behind it;
            // there is no inset card or second border.
            
Item {
    id: artworkBackdrop
    anchors.fill: parent
    anchors.margins: 1
    visible: root.hasTrack && nowPlaying.thumbnail !== ""

    // Rounded clipping for the entire backdrop
    layer.enabled: true
    layer.smooth: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: artworkBackdropMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    Image {
        id: artworkBackdropImage
        anchors.fill: parent
        source: nowPlaying.thumbnail
        sourceSize: Qt.size(640, 280)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true

        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 0.92
            blurMax: 64
            saturation: 0.42
            brightness: root.bar.theme.dark ? -0.25 : -0.12
            contrast: 0.08
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.max(0, root.popoutCornerRadius - 1)
        color: Qt.alpha(
            root.bar.theme.colors.background,
            root.bar.theme.dark ? 0.48 : 0.40
        )
    }

    Rectangle {
        id: artworkBackdropMask
        anchors.fill: parent
        radius: Math.max(0, root.popoutCornerRadius - 1)
        color: "white"
        antialiasing: true
        visible: false
    }
}

            // ── THE VISUALIZER — horizontal music levels behind the controls ──
            Item {
                id: visualizer

                anchors.fill: parent
                clip: true
                visible: ControlBus.mediaShowVisualizer
                opacity: nowPlaying.playing ? 1 : 0.25

                Behavior on opacity { NumberAnimation { duration: 300 } }

                // The bars — the music's levels rising from the island's floor
                Repeater {
                    model: 36

                    delegate: Rectangle {
                        id: spectrumBar

                        required property int index

                        readonly property real level: popupAudioLevels.levels[index] ?? 0

                        visible: true
                        x: Math.round(index * visualizer.width / 36)
                        width: Math.max(2, Math.floor(visualizer.width / 36) - 3)
                        height: 2 + level * 110
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        radius: 2
                        color: root.accent
                        opacity: 0.28
                    }
                }

            }

            // ── THE CONTENTS — the cover at the left, the track at the
            // right, the lyrics pane widening the island when it opens ──
            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 18
                visible: root.hasTrack

                // The expanded cover uses the same antialiased circular mask as the bar thumb.
                CircularArtwork {
                    id: coverArea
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
                    accentGlow: true
                }

                ColumnLayout {
                    id: trackColumn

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
                            font.pixelSize: 17
                            font.weight: Font.DemiBold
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
                        font.family: root.bar.theme.popup.font.family
                        font.pixelSize: 13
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

                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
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
                            font.pixelSize: 10
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.formatTime(nowPlaying.duration)
                            color: root.bar.theme.colors.textTertiary
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: 10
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
                            id: playBtn

                            implicitWidth: 46
                            implicitHeight: 46
                            radius: 23
                            color: playArea.pressed
                                ? Qt.alpha(root.accent, 0.82)
                                : playArea.containsMouse
                                    ? Qt.alpha(root.accent, 0.92)
                                    : root.accent
                            scale: playArea.pressed ? 0.92 : 1

                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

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

                            // Keep the pill clickable while expanded, even if a track swap
                            // temporarily moves the state back to loading/empty; a fetch
                            // error keeps it clickable so the press retries it.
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

                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                            Row {
                                id: lyricsRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "lyrics"
                                    textFormat: Text.PlainText
                                    color: root.lyricsExpanded ? root.accent : root.bar.theme.colors.textSecondary
                                    font.family: root.bar.theme.popup.iconFont.family
                                    font.pixelSize: 13
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.lyricsState === "loading" ? qsTr("Finding..") : qsTr("Lyrics")
                                    textFormat: Text.PlainText
                                    color: root.lyricsExpanded ? root.accent : root.bar.theme.colors.textSecondary
                                    font.family: root.bar.theme.popup.font.family
                                    font.pixelSize: 11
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

                // ── THE LYRICS — synced word by word, the pane
                // the island widens sideways to carry at its right end ──
                Item {
                    id: lyricsPane

                    Layout.preferredWidth: root.lyricsWidth
                    Layout.fillHeight: true
                    visible: root.lyricsWidth > 1
                    clip: true

                    // The bass, 0 to 1, for the current line's glow
                    readonly property real beat: {
                        const levels = popupAudioLevels.levels || []
                        const count = Math.min(6, levels.length)
                        let sum = 0
                        for (let i = 0; i < count; i++)
                            sum += levels[i]
                        return count > 0 ? sum / count : 0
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

                    // The pane's own card, fixed wide, revealed by the clip as
                    // the island widens — so the words never reflow mid-grow
                    Item {
                        id: lyricsPage

                        x: 0
                        width: 320
                        height: parent.height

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

                            anchors.fill: parent
                            anchors.margins: 14
                            contentWidth: width
                            contentHeight: lyricColumn.height
                            // Room above the first line and below the last, so either can sit in the middle
                            topMargin: height / 2
                            bottomMargin: height / 2
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            NumberAnimation {
                                id: scroll

                                target: lyricFlick
                                property: "contentY"
                                duration: 650
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
                            }

                            Column {
                                id: lyricColumn

                                width: lyricFlick.width
                                spacing: 14

                                Repeater {
                                    id: lyricRepeater

                                    model: root.lyrics

                                    delegate: Text {
                                        id: line

                                        required property var modelData
                                        required property int index
                                        readonly property bool synced: modelData.time >= 0
                                        readonly property bool current: index === root.lyricIndex
                                        readonly property int distance: synced && root.lyricIndex >= 0
                                            ? Math.abs(index - root.lyricIndex) : 0

                                        // Narrower than the column, so the grown current line still fits
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: lyricColumn.width / 1.15
                                        text: current ? root.karaoke(modelData.text || "♪",
                                                root.sungChars(index, root.lyricTime), root.accent,
                                                Qt.alpha(root.bar.theme.colors.text, 0.3))
                                            : root.escapeHtml(modelData.text || "♪")
                                        textFormat: Text.RichText
                                        wrapMode: Text.Wrap
                                        horizontalAlignment: Text.AlignHCenter
                                        color: synced && index < root.lyricIndex ? root.bar.theme.colors.textTertiary
                                            : root.bar.theme.colors.textSecondary
                                        font.family: root.bar.theme.popup.font.family
                                        font.pixelSize: 16
                                        font.weight: current ? Font.Bold : Font.Medium
                                        transformOrigin: Item.Center
                                        // The current line stands out: bigger and fully lit; the others step back
                                        scale: current ? 1.15 : distance === 0 ? 1 : 0.9
                                        opacity: current || distance === 0 ? 1 : Math.max(0.15, 0.6 - (distance - 1) * 0.15)

                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: 500
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
                                            }
                                        }
                                        Behavior on opacity {
                                            NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                                        }

                                        // Blur for the lines around, a glow for the current one; far lines are faint
                                        // enough without either
                                        layer.enabled: synced && distance <= 3
                                        layer.effect: MultiEffect {
                                            blurEnabled: !line.current
                                            blur: Math.min(1, line.distance * 0.3)
                                            blurMax: 12
                                            shadowEnabled: line.current
                                            shadowColor: root.accent
                                            shadowHorizontalOffset: 0
                                            shadowVerticalOffset: 0
                                            shadowBlur: 0.6
                                            shadowOpacity: 0.2 + 0.5 * lyricsPane.beat
                                        }

                                        TapHandler {
                                            enabled: line.synced && nowPlaying.duration > 0
                                            onTapped: nowPlaying.seek(line.modelData.time)
                                        }
                                    }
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
                                font.pixelSize: 12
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

                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    id: lyricRetryLbl
                                    anchors.centerIn: parent
                                    text: qsTr("Retry")
                                    color: root.accent
                                    font.family: root.bar.theme.popup.font.family
                                    font.pixelSize: 11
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
