pragma ComponentBehavior: Bound

import QtQuick
import Yasb

QtObject {
    id: lyrics

    required property bool active
    required property NowPlaying player
    signal followRequested()
    signal resetRequested()
    readonly property string trackKey: player.available && player.title.trim() && player.artist.trim()
        ? JSON.stringify([player.title.trim(), player.artist.trim(), player.albumTitle, Math.round(player.duration)]) : ""
    property var request: null
    property var cache: new Map()
    property string state: "idle"
    property var lines: []
    property bool synced: false
    property real playhead: 0
    property real positionAtAnchor: 0
    property real anchorTime: 0
    readonly property bool wordTimed: synced && lines.some(line => (line.marks?.length ?? 0) !== 0)
    readonly property int lineIndex: {
        if (!active || !synced)
            return -1
        let first = 0
        let last = lines.length
        while (first < last) {
            const middle = Math.floor((first + last) / 2)
            if (lines[middle].time <= playhead)
                first = middle + 1
            else
                last = middle
        }
        return first - 1
    }

    onActiveChanged: refresh()
    onTrackKeyChanged: { if (active) refresh() }
    onLineIndexChanged: followRequested()

    function estimatePosition(): real {
        const elapsed = player.playing ? Math.max(0, Date.now() - anchorTime) / 1000 : 0
        const position = positionAtAnchor + elapsed
        return player.duration > 0 ? Math.min(position, player.duration) : position
    }

    function anchorPosition() {
        positionAtAnchor = player.position
        anchorTime = Date.now()
        playhead = positionAtAnchor
    }

    function cancel() {
        fetchDelay.stop()
        requestDeadline.stop()
        const previous = request
        request = null
        previous?.abort()
    }

    function apply(result: var) {
        if (result.synced && !synced)
            anchorPosition()
        lines = result.lines
        synced = result.synced
        state = result.state
        resetRequested()
        followRequested()
    }

    function refresh() {
        cancel()
        apply({ lines: [], synced: false, state: active && trackKey ? "loading" : "idle" })
        if (!active || !trackKey)
            return
        if (cache.has(trackKey))
            apply(cache.get(trackKey))
        else
            fetchDelay.restart()
    }

    function normalize(text: var): string {
        return String(text ?? "").trim().normalize("NFKC").toLowerCase().replace(/\s+/g, " ")
    }

    function parseTimed(text: string): var {
        const offset = Number(text.match(/\[offset:\s*([+-]?\d+)\s*\]/i)?.[1] ?? 0) / 1000
        const lines = []
        for (const line of text.split(/\r?\n/)) {
            const times = []
            const body = line.replace(/\[(\d+):(\d{2})(?:[.:](\d+))?\]/g, (_, minutes, seconds, fraction) => {
                times.push(toSeconds(minutes, seconds, fraction) - offset)
                return ""
            })
            if (times.length === 0)
                continue

            const wordTag = /<(\d+):(\d{2})(?:[.:](\d+))?>/g
            const marks = []
            let words = ""
            let end = 0
            let tag
            while ((tag = wordTag.exec(body)) !== null) {
                words += body.slice(end, tag.index)
                marks.push({ at: toSeconds(tag[1], tag[2], tag[3]) - offset - times[0], start: words.length })
                end = wordTag.lastIndex
            }
            words += body.slice(end)
            for (const time of times)
                lines.push({ time: time, text: words, marks: marks })
        }
        return lines.sort((left, right) => left.time - right.time)
    }

    function toSeconds(minutes: string, seconds: string, fraction: var): real {
        return Number(minutes) * 60 + Number(seconds) + Number("0." + (fraction ?? "0"))
    }

    function words(text: string): var {
        const tokens = []
        const pattern = /\S+/g
        let match
        while ((match = pattern.exec(text)) !== null)
            tokens.push({ start: match.index, end: pattern.lastIndex, text: match[0] })
        return tokens
    }

    function wordRange(line: var, tokens: var, index: int, position: real): point {
        const text = line.text
        const elapsed = position - line.time
        let start = 0
        let end = 0

        const marks = line.marks ?? []
        if (marks.length !== 0) {
            for (let i = 0; i < marks.length; ++i) {
                if (marks[i].at > elapsed)
                    break
                start = marks[i].start
                end = marks[i + 1]?.start ?? text.length
            }
        } else {
            // Without word timestamps, estimate the pace within this line's time window.
            const nextTime = lines[index + 1]?.time ?? line.time + 4
            const span = Math.max(0.45, Math.min((nextTime - line.time) * 0.92, text.length * 0.11))
            const character = Math.max(0, Math.min(text.length - 1, Math.floor(elapsed / span * text.length)))
            for (const word of tokens) {
                start = word.start
                end = word.end
                if (character < end)
                    break
            }
        }
        return Qt.point(start, end)
    }

    function matchingLyrics(results: var, track: var): var {
        const [title, artist, album, duration] = track
        const candidates = results.filter(result => normalize(result.trackName) === normalize(title)
            && normalize(result.artistName) === normalize(artist)
            && (!duration || Math.abs(result.duration - duration) <= 3))
        candidates.sort((left, right) => +(normalize(right.albumName) === normalize(album))
            - +(normalize(left.albumName) === normalize(album))
            || Math.abs(left.duration - duration) - Math.abs(right.duration - duration))
        for (const candidate of candidates) {
            const timed = parseTimed(candidate.syncedLyrics ?? "")
            if (timed.some(line => line.text))
                return { lines: timed, synced: true, state: "ready" }
        }
        const plain = candidates.find(candidate => candidate.plainLyrics?.trim())
        if (plain) {
            const lines = plain.plainLyrics.trim().split(/\r?\n/).map(text => ({ text: text }))
            return { lines: lines, synced: false, state: "ready" }
        }
        return { lines: [], synced: false, state: candidates.some(candidate => candidate.instrumental)
            ? "instrumental" : "missing" }
    }

    function fetch() {
        const key = trackKey
        const track = JSON.parse(key)
        const xhr = new XMLHttpRequest()
        request = xhr
        xhr.open("GET", `https://lrclib.net/api/search?track_name=${encodeURIComponent(track[0])}`
            + `&artist_name=${encodeURIComponent(track[1])}`)
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || request !== xhr)
                return
            request = null
            requestDeadline.stop()
            if (!active || trackKey !== key)
                return
            try {
                if (xhr.status !== 200)
                    throw new Error("LRCLIB HTTP " + xhr.status)
                const result = matchingLyrics(JSON.parse(xhr.responseText), track)
                if (cache.size >= 24)
                    cache.delete(cache.keys().next().value)
                cache.set(key, result)
                apply(result)
            } catch (failure) {
                state = "error"
            }
        }
        requestDeadline.restart()
        xhr.send()
    }

    Component.onDestruction: cancel()

    readonly property Connections playback: Connections {
        target: lyrics.player
        enabled: lyrics.active && lyrics.synced

        function onPlayingChanged() { lyrics.anchorPosition() }
        function onAppIdChanged() { lyrics.anchorPosition() }
        function onPositionChanged() {
            const drift = player.position - lyrics.estimatePosition()
            if (!player.playing || Math.abs(drift) >= 0.75)
                lyrics.anchorPosition()
            else if (Math.abs(drift) > 0.12)
                // Correct clock drift gradually without jumping back on small Windows updates.
                lyrics.positionAtAnchor += drift * 0.1
        }
    }

    readonly property Timer playTimer: Timer {
        interval: 33
        repeat: true
        running: lyrics.active && lyrics.synced && player.playing
        onTriggered: lyrics.playhead = Math.max(lyrics.playhead, lyrics.estimatePosition())
    }

    readonly property Timer fetchDelay: Timer {
        interval: 350
        onTriggered: lyrics.fetch()
    }

    readonly property Timer requestDeadline: Timer {
        interval: 10000
        onTriggered: {
            lyrics.cancel()
            lyrics.state = "error"
        }
    }
}
