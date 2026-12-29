pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Common
import "../bus"

// LyricsService — streamlined dual-source lyrics fetcher with DataFolder cache.
//
// Providers queried in quality order (free, public, no API keys):
//   1. Lastwave Lyrics (clashgram.org) — TTML, lines[].words[], eLRC, LRC, plain
//      Attribution REQUIRED: credit "Lastwave Lyrics" linking to https://clashgram.org
//   2. LRCLIB          (lrclib.net)    — lyricsfile YAML word-sync, eLRC, LRC, plain
//      Attribution NOT required by API terms (no UI credit shown).
//
// Priority: word/syllable sync (rank 3) > line sync (rank 2) > plain (rank 1).
// Stops immediately once a provider returns word-synced lyrics.
QtObject {
    id: service

    property bool enabled: true
    property bool online: ControlBus.isOnline
    property string title: ""
    property string artist: ""
    property real duration: ControlBus.ms(0)
    property bool available: false

    // Normalized output consumed by Media.qml
    property var lyrics: []
    // "none" | "loading" | "ready" | "error"
    property string state: "none"
    // "none" | "plain" | "line" | "word"
    property string syncMode: "none"
    property string source: ""
    property string sourceUrl: ""
    property bool requiresCredit: false

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string cacheFilePath: {
        try {
            return dataFolder.file("lyrics-cache.json")
        } catch (e) {
            return ""
        }
    }

    property string currentKey: ""
    property string activeTrackKey: ""
    property var cache: ({})
    property bool cacheLoaded: false
    property var activeRequest: null
    property var expireRequest: null
    property var cooldowns: ({})

    readonly property int cacheVersion: 1
    readonly property int maxCacheEntries: 80
    readonly property double hitTtlMs: 14 * 86400000
    readonly property double missTtlMs: 2 * 3600000

    readonly property var providers: [
        { id: "lastwave", name: "Lastwave Lyrics", url: "https://clashgram.org", requiresCredit: true },
        { id: "lrclib", name: "LRCLIB", url: "https://lrclib.net", requiresCredit: false }
    ]

    property Timer requestWatchdog: Timer {
        interval: 8500
        running: service.activeRequest !== null
        onTriggered: service.expireRequest()
    }

    property Timer cacheSaveTimer: Timer {
        interval: 400
        repeat: false
        onTriggered: service.saveCacheNow()
    }

    Component.onCompleted: loadCache()
    Component.onDestruction: {
        abortRequest()
        if (service.cacheSaveTimer.running) {
            service.cacheSaveTimer.stop()
            saveCacheNow()
        }
    }

    function trackKey(): string {
        return available && title.trim().length > 0
            ? `${artist.trim()}|${title.trim()}`
            : ""
    }

    function resetOutput(nextState: string): void {
        lyrics = []
        syncMode = "none"
        source = ""
        sourceUrl = ""
        requiresCredit = false
        state = nextState
    }

    function loadCache(): void {
        if (cacheLoaded || !cacheFilePath)
            return
        cacheLoaded = true
        try {
            const raw = FileStore.read(cacheFilePath)
            if (!raw || String(raw).trim().length === 0)
                return
            const parsed = JSON.parse(String(raw))
            if (parsed && typeof parsed === "object" && !Array.isArray(parsed)
                && parsed.__cacheVersion === cacheVersion
                && parsed.entries && typeof parsed.entries === "object") {
                cache = parsed.entries
            } else {
                cache = ({})
            }
        } catch (e) {
            cache = ({})
        }
    }

    function scheduleCacheSave(): void {
        if (cacheFilePath)
            service.cacheSaveTimer.restart()
    }

    function saveCacheNow(): void {
        if (!cacheFilePath)
            return
        try {
            const trimmed = Object.assign({}, cache)
            const keys = Object.keys(trimmed)
            if (keys.length > maxCacheEntries) {
                keys.sort((a, b) => Number(trimmed[a].savedAt || 0) - Number(trimmed[b].savedAt || 0))
                while (keys.length > maxCacheEntries)
                    delete trimmed[keys.shift()]
                cache = trimmed
            }
            FileStore.write(cacheFilePath, JSON.stringify({ __cacheVersion: cacheVersion, entries: trimmed }))
        } catch (e) { }
    }

    function remember(key: string, candidate: var, resultState: string): void {
        const next = Object.assign({}, cache)
        next[key] = {
            lines: candidate ? (candidate.lines || []) : [],
            mode: candidate ? (candidate.mode || "none") : "none",
            source: candidate ? (candidate.source || "") : "",
            sourceUrl: candidate ? (candidate.sourceUrl || "") : "",
            requiresCredit: candidate ? !!candidate.requiresCredit : false,
            state: resultState,
            savedAt: Date.now()
        }
        cache = next
        scheduleCacheSave()
    }

    function abortRequest(): void {
        if (!activeRequest)
            return
        try {
            activeRequest.onreadystatechange = null
            activeRequest.onerror = null
            activeRequest.ontimeout = null
            activeRequest.abort()
        } catch (e) { }
        activeRequest = null
    }

    function handleTrackChanged(): void {
        const key = trackKey()
        if (key === activeTrackKey)
            return
        activeTrackKey = key
        abortRequest()
        currentKey = ""
        resetOutput("none")
    }

    function retry(): void {
        const key = trackKey()
        if (key) {
            const next = Object.assign({}, cache)
            delete next[key]
            cache = next
            scheduleCacheSave()
        }
        currentKey = ""
        fetch()
    }

    function fetch(): void {
        if (!enabled) {
            abortRequest()
            currentKey = ""
            resetOutput("none")
            return
        }
        loadCache()
        const key = trackKey()
        if (key === currentKey)
            return
        abortRequest()
        currentKey = key
        resetOutput("none")
        if (key === "")
            return

        const cached = cache[key]
        if (cached) {
            const age = Date.now() - Number(cached.savedAt || 0)
            const ttl = cached.state === "ready" ? hitTtlMs : missTtlMs
            if (age < ttl || (!online && cached.state === "ready")) {
                lyrics = Array.isArray(cached.lines) ? cached.lines : []
                syncMode = cached.mode || "none"
                source = cached.source || ""
                sourceUrl = cached.sourceUrl || ""
                requiresCredit = !!cached.requiresCredit
                state = cached.state === "ready" && lyrics.length > 0 ? "ready" : "none"
                return
            }
        }

        if (!online) {
            state = "error"
            return
        }

        state = "loading"
        runStep(key, title.trim(), artist.trim(), Math.round(Number(duration) || 0), 0,
            { rank: 0, mode: "none", source: "", sourceUrl: "", requiresCredit: false, lines: [] }, false, false)
    }

    // --- Shared helpers ---

    function emptyCandidate(): var {
        return { rank: 0, mode: "none", source: "", sourceUrl: "", requiresCredit: false, lines: [] }
    }

    function normalizedMetadata(value): string {
        return String(value || "").toLowerCase()
            .normalize("NFD").replace(/[\u0300-\u036f]/g, "")
            .replace(/[^a-z0-9]+/g, " ")
            .replace(/\s+/g, " ").trim()
    }

    function parseRetryAfterMs(request: var, defaultMs: int): int {
        try {
            const raw = String(request.getResponseHeader("Retry-After") || "").trim()
            if (raw.length > 0) {
                const sec = Number(raw)
                if (isFinite(sec) && sec >= 0)
                    return Math.min(300000, Math.round(sec * 1000 * (1 + Math.random() * 0.25)))
                const dateMs = Date.parse(raw)
                if (isFinite(dateMs))
                    return Math.max(1000, Math.min(300000, dateMs - Date.now()))
            }
        } catch (e) { }
        return defaultMs
    }

    function setCooldown(providerId: string, ms: int): void {
        const next = Object.assign({}, cooldowns)
        next[providerId] = Date.now() + ms
        cooldowns = next
    }

    // --- Format parsers ---

    function parseLrc(text: string): var {
        const lines = []
        const lineTag = /\[(\d+):(\d{1,2})(?:\.(\d{1,3}))?\]/g
        const wordTag = /<(\d+):(\d{1,2})(?:\.(\d{1,3}))?>/g
        const secFromParts = (minutes, seconds, fraction) => {
            const f = String(fraction || "")
            return Number(minutes) * 60 + Number(seconds) + (f.length > 0 ? Number("0." + f) : 0)
        }
        for (const rawLine of String(text || "").split(/\r?\n/)) {
            const raw = rawLine.trim()
            if (!raw)
                continue
            const body = raw.replace(/\[[^\]]*\]/g, "")
            const marks = []
            let plain = ""
            let last = 0
            let match
            wordTag.lastIndex = 0
            while ((match = wordTag.exec(body)) !== null) {
                plain += body.slice(last, match.index)
                marks.push({ time: secFromParts(match[1], match[2], match[3]), offset: plain.length })
                last = match.index + match[0].length
            }
            plain += body.slice(last)
            const trimmed = plain.replace(/^\s+/, "")
            const shift = plain.length - trimmed.length
            plain = trimmed.replace(/\s+$/, "")
            if (!plain)
                continue
            for (const mark of marks)
                mark.offset = Math.max(0, Math.min(plain.length, mark.offset - shift))

            lineTag.lastIndex = 0
            while ((match = lineTag.exec(raw)) !== null) {
                const lineTime = secFromParts(match[1], match[2], match[3])
                const words = []
                if (marks.length > 0) {
                    if (marks[0].offset > 0)
                        words.push({ text: plain.slice(0, marks[0].offset), start: lineTime, end: marks[0].time })
                    for (let i = 0; i < marks.length; i++) {
                        const sOff = marks[i].offset
                        const eOff = i + 1 < marks.length ? marks[i + 1].offset : plain.length
                        const seg = plain.slice(sOff, eOff)
                        if (seg.length === 0)
                            continue
                        words.push({
                            text: seg,
                            start: marks[i].time,
                            end: i + 1 < marks.length ? marks[i + 1].time : -1
                        })
                    }
                }
                lines.push({ time: lineTime, endTime: -1, text: plain, words: words })
            }
        }
        return lines.sort((a, b) => a.time - b.time)
    }

    function parsePlainLyrics(text: string): var {
        return String(text || "").split(/\r?\n/)
            .map(line => ({ time: -1, endTime: -1, text: line.trim(), words: [] }))
            .filter(line => line.text.length > 0)
    }

    function parseTtmlTimestamp(raw: string): real {
        const t = String(raw || "").trim()
        if (!t)
            return -1
        if (t.endsWith("ms")) {
            const ms = Number(t.slice(0, -2))
            return isFinite(ms) ? ms / 1000 : -1
        }
        if (t.endsWith("s")) {
            const s = Number(t.slice(0, -1))
            return isFinite(s) ? s : -1
        }
        const parts = t.split(":")
        if (parts.length === 3)
            return Number(parts[0]) * 3600 + Number(parts[1]) * 60 + Number(parts[2])
        if (parts.length === 2)
            return Number(parts[0]) * 60 + Number(parts[1])
        const num = Number(t)
        return isFinite(num) ? num : -1
    }

    function decodeXmlEntities(text: string): string {
        return String(text || "")
            .replace(/&amp;/g, "&")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"")
            .replace(/&apos;/g, "'")
            .replace(/&#(\d+);/g, (_, d) => String.fromCharCode(Number(d)))
            .replace(/&#x([0-9a-fA-F]+);/g, (_, h) => String.fromCharCode(parseInt(h, 16)))
    }

    function parseTtml(ttml: string, provider: var): var {
        const src = String(ttml || "").trim()
        if (!src || src.indexOf("<p") === -1)
            return emptyCandidate()

        const lines = []
        let hasWordSync = false
        const pRegex = /<p\b([^>]*)>([\s\S]*?)<\/p>/gi
        let pMatch
        while ((pMatch = pRegex.exec(src)) !== null) {
            const pAttrs = pMatch[1]
            const pInner = pMatch[2]
            const beginMatch = pAttrs.match(/\bbegin="([^"]+)"/i)
            const endMatch = pAttrs.match(/\bend="([^"]+)"/i)
            const lineStart = beginMatch ? parseTtmlTimestamp(beginMatch[1]) : -1
            const lineEnd = endMatch ? parseTtmlTimestamp(endMatch[1]) : -1

            const words = []
            const spanRegex = /<span\b([^>]*)>([\s\S]*?)<\/span>/gi
            let sMatch
            let lastIdx = 0
            while ((sMatch = spanRegex.exec(pInner)) !== null) {
                const gapText = decodeXmlEntities(pInner.slice(lastIdx, sMatch.index).replace(/<[^>]+>/g, ""))
                if (gapText.length > 0 && words.length > 0 && !/\s$/.test(words[words.length - 1].text))
                    words[words.length - 1].text += gapText

                const sAttrs = sMatch[1]
                if (/\bttm:role="(?:x-translation|x-roman|x-bg)"/i.test(sAttrs)) {
                    lastIdx = sMatch.index + sMatch[0].length
                    continue
                }
                const sBeginM = sAttrs.match(/\bbegin="([^"]+)"/i)
                const sEndM = sAttrs.match(/\bend="([^"]+)"/i)
                const sText = decodeXmlEntities(sMatch[2].replace(/<[^>]+>/g, ""))
                const sStart = sBeginM ? parseTtmlTimestamp(sBeginM[1]) : -1
                const sEnd = sEndM ? parseTtmlTimestamp(sEndM[1]) : -1
                if (sText.length > 0 && sStart >= 0)
                    words.push({ text: sText, start: sStart, end: sEnd >= sStart ? sEnd : -1 })
                lastIdx = sMatch.index + sMatch[0].length
            }

            let lineText = words.length > 0
                ? words.map(w => w.text).join("").trim()
                : decodeXmlEntities(pInner.replace(/<[^>]+>/g, "")).replace(/\s+/g, " ").trim()
            if (!lineText)
                continue
            if (words.length > 0)
                hasWordSync = true

            lines.push({
                time: lineStart >= 0 ? lineStart : (words.length > 0 ? words[0].start : -1),
                endTime: lineEnd,
                text: lineText,
                words: words
            })
        }

        if (lines.length === 0)
            return emptyCandidate()
        const hasLineSync = lines.some(l => l.time >= 0)
        if (hasWordSync || hasLineSync)
            lines.sort((a, b) => a.time - b.time)
        return {
            rank: hasWordSync ? 3 : (hasLineSync ? 2 : 1),
            mode: hasWordSync ? "word" : (hasLineSync ? "line" : "plain"),
            source: provider.requiresCredit ? provider.name : "",
            sourceUrl: provider.requiresCredit ? provider.url : "",
            requiresCredit: !!provider.requiresCredit,
            lines: lines
        }
    }

    function parseLrclibLyricsfile(yamlText: string): var {
        const src = String(yamlText || "")
        if (!src || src.indexOf("words:") === -1)
            return []

        const unquote = (v) => {
            const t = String(v || "").trim()
            if ((t.startsWith("'") && t.endsWith("'")) || (t.startsWith("\"") && t.endsWith("\"")))
                return t.slice(1, -1).replace(/''/g, "'").replace(/\\"/g, "\"")
            return t
        }

        const lines = []
        let inLines = false
        let inWords = false
        let linesItemIndent = -1
        let wordsKeyIndent = -1
        let curLine = null
        let curWord = null

        const flushWord = () => {
            if (curLine && curWord && curWord.text.length > 0 && curWord.start >= 0)
                curLine.words.push(curWord)
            curWord = null
        }
        const flushLine = () => {
            flushWord()
            if (curLine) {
                if (!curLine.text && curLine.words.length > 0)
                    curLine.text = curLine.words.map(w => w.text).join("").trim()
                if (curLine.text && curLine.time >= 0)
                    lines.push(curLine)
            }
            curLine = null
        }

        const rows = src.split(/\r?\n/)
        for (let i = 0; i < rows.length; i++) {
            const row = rows[i]
            const trimmed = row.trim()
            if (!trimmed || trimmed.startsWith("#"))
                continue
            if (/^lines:\s*$/.test(trimmed)) {
                inLines = true
                inWords = false
                continue
            }
            if (!inLines)
                continue
            const indent = row.search(/\S/)
            if (indent === 0 && !trimmed.startsWith("-")) {
                flushLine()
                break
            }
            if (/^words:\s*$/.test(trimmed)) {
                inWords = true
                wordsKeyIndent = indent
                continue
            }
            if (inWords && trimmed.startsWith("- ") && (indent <= wordsKeyIndent || (linesItemIndent >= 0 && indent <= linesItemIndent)))
                inWords = false
            if (!inWords && trimmed.startsWith("- ")) {
                flushLine()
                linesItemIndent = indent
                curLine = { time: -1, endTime: -1, text: "", words: [] }
                const rest = trimmed.slice(2).trim()
                const mText = rest.match(/^text:\s*(.+)$/)
                const mStart = rest.match(/^start_ms:\s*(\d+(?:\.\d+)?)$/)
                if (mText) curLine.text = unquote(mText[1])
                else if (mStart) curLine.time = Number(mStart[1]) / 1000
                continue
            }
            if (inWords) {
                if (trimmed.startsWith("- ")) {
                    flushWord()
                    curWord = { text: "", start: -1, end: -1 }
                    const rest = trimmed.slice(2).trim()
                    const mText = rest.match(/^text:\s*(.+)$/)
                    const mStart = rest.match(/^start_ms:\s*(\d+(?:\.\d+)?)$/)
                    if (mText) curWord.text = unquote(mText[1])
                    else if (mStart) curWord.start = Number(mStart[1]) / 1000
                } else if (curWord) {
                    const mText = trimmed.match(/^text:\s*(.+)$/)
                    const mStart = trimmed.match(/^start_ms:\s*(\d+(?:\.\d+)?)$/)
                    const mEnd = trimmed.match(/^end_ms:\s*(\d+(?:\.\d+)?)$/)
                    if (mText) curWord.text = unquote(mText[1])
                    else if (mStart) curWord.start = Number(mStart[1]) / 1000
                    else if (mEnd) curWord.end = Number(mEnd[1]) / 1000
                }
            } else if (curLine) {
                const mText = trimmed.match(/^text:\s*(.+)$/)
                const mStart = trimmed.match(/^start_ms:\s*(\d+(?:\.\d+)?)$/)
                const mEnd = trimmed.match(/^end_ms:\s*(\d+(?:\.\d+)?)$/)
                if (mText) curLine.text = unquote(mText[1])
                else if (mStart) curLine.time = Number(mStart[1]) / 1000
                else if (mEnd) curLine.endTime = Number(mEnd[1]) / 1000
            }
        }
        flushLine()
        lines.sort((a, b) => a.time - b.time)
        return lines.some(l => l.words.length > 0) ? lines : []
    }

    // --- Provider parsers ---

    function parseLastWaveEntry(entryObj: var, provider: var): var {
        if (!entryObj || typeof entryObj !== "object")
            return emptyCandidate()

        // 1. TTML (highest fidelity word/syllable sync)
        const ttmlText = entryObj.ttml || entryObj.ttmlLyrics || ""
        if (typeof ttmlText === "string" && ttmlText.indexOf("<p") !== -1) {
            const parsedTtml = parseTtml(ttmlText, provider)
            if (parsedTtml.rank > 0)
                return parsedTtml
        }

        // 2. Structured lines[] with auto seconds-vs-milliseconds detection
        const rawLines = Array.isArray(entryObj.lines) ? entryObj.lines
            : (Array.isArray(entryObj.timed) ? entryObj.timed : null)
        if (rawLines && rawLines.length > 0) {
            let maxTs = 0
            for (let i = 0; i < rawLines.length; i++) {
                const e = rawLines[i]
                if (!e || typeof e !== "object") continue
                const rs = e.start !== undefined ? e.start : (e.start_ms !== undefined ? e.start_ms : (e.startTime !== undefined ? e.startTime : e.time))
                const re = e.end !== undefined ? e.end : (e.end_ms !== undefined ? e.end_ms : e.endTime)
                const ns = Number(rs), ne = Number(re)
                if (isFinite(ns) && ns > maxTs) maxTs = ns
                if (isFinite(ne) && ne > maxTs) maxTs = ne
            }
            const refDur = Number(duration) || 0
            const useMs = entryObj.durationMs !== undefined ? true : (refDur > 0 ? (maxTs > refDur * 1.5) : (maxTs > 1000))
            const normTs = (raw) => {
                if (raw === undefined || raw === null || raw === "") return -1
                const n = Number(raw)
                if (!isFinite(n) || n < 0) return -1
                return useMs ? n / 1000 : n
            }

            const lines = []
            let hasWordSync = false
            for (let i = 0; i < rawLines.length; i++) {
                const entry = rawLines[i]
                if (!entry || typeof entry !== "object")
                    continue
                const rawStart = entry.start !== undefined ? entry.start
                    : (entry.start_ms !== undefined ? entry.start_ms
                        : (entry.startTime !== undefined ? entry.startTime : entry.time))
                const rawEnd = entry.end !== undefined ? entry.end
                    : (entry.end_ms !== undefined ? entry.end_ms : entry.endTime)
                const startSec = normTs(rawStart)
                if (startSec < 0)
                    continue
                const endSec = normTs(rawEnd)

                const rawWords = Array.isArray(entry.words) ? entry.words
                    : (Array.isArray(entry.syllables) ? entry.syllables
                        : (entryObj.words && entry.id !== undefined && Array.isArray(entryObj.words[entry.id]) ? entryObj.words[entry.id] : []))
                const words = []
                for (let j = 0; j < rawWords.length; j++) {
                    const w = rawWords[j]
                    if (!w || typeof w !== "object")
                        continue
                    const wTextRaw = w.text !== undefined ? w.text
                        : (w.word !== undefined ? w.word : w.value)
                    if (wTextRaw === undefined || wTextRaw === null)
                        continue
                    const wText = String(wTextRaw)
                    const wRawStart = w.start !== undefined ? w.start
                        : (w.start_ms !== undefined ? w.start_ms
                            : (w.startTime !== undefined ? w.startTime : w.time))
                    const wRawEnd = w.end !== undefined ? w.end
                        : (w.end_ms !== undefined ? w.end_ms : w.endTime)
                    const wStart = normTs(wRawStart)
                    if (wText.length === 0 || wStart < 0)
                        continue
                    let wEnd = normTs(wRawEnd)
                    if (wEnd >= 0 && wEnd < wStart)
                        wEnd = wStart
                    words.push({ text: wText, start: wStart, end: wEnd })
                }
                if (words.length > 1) {
                    words.sort((a, b) => a.start - b.start)
                    const lineRaw = String(entry.text || "")
                    if (lineRaw.indexOf(" ") !== -1 && words.map(w => w.text).join("").indexOf(" ") === -1) {
                        for (let j = 0; j < words.length - 1; j++) {
                            if (!/\s$/.test(words[j].text) && !/^\s/.test(words[j + 1].text))
                                words[j].text += " "
                        }
                    }
                }

                let lineText = String(entry.text || "").trim()
                if (!lineText && words.length > 0)
                    lineText = words.map(w => w.text).join("").trim()
                if (!lineText)
                    continue
                if (words.length > 0)
                    hasWordSync = true
                lines.push({ time: startSec, endTime: endSec, text: lineText, words: words })
            }
            if (lines.length > 0) {
                lines.sort((a, b) => a.time - b.time)
                return {
                    rank: hasWordSync ? 3 : 2,
                    mode: hasWordSync ? "word" : "line",
                    source: provider.requiresCredit ? provider.name : "",
                    sourceUrl: provider.requiresCredit ? provider.url : "",
                    requiresCredit: !!provider.requiresCredit,
                    lines: lines
                }
            }
        }

        // 3. Enhanced or standard LRC
        const lrcText = entryObj.lrc || entryObj.syncedLyrics || ""
        if (typeof lrcText === "string" && lrcText.trim().length > 0) {
            const lrcLines = parseLrc(lrcText)
            if (lrcLines.length > 0) {
                const hasWords = lrcLines.some(l => l.words && l.words.length > 0)
                return {
                    rank: hasWords ? 3 : 2,
                    mode: hasWords ? "word" : "line",
                    source: provider.requiresCredit ? provider.name : "",
                    sourceUrl: provider.requiresCredit ? provider.url : "",
                    requiresCredit: !!provider.requiresCredit,
                    lines: lrcLines
                }
            }
        }

        // 4. Plain / static fallback
        const plainText = entryObj.plain || entryObj.plainLyrics || ""
        if (typeof plainText === "string" && plainText.trim().length > 0) {
            const plainLines = parsePlainLyrics(plainText)
            if (plainLines.length > 0) {
                return {
                    rank: 1,
                    mode: "plain",
                    source: provider.requiresCredit ? provider.name : "",
                    sourceUrl: provider.requiresCredit ? provider.url : "",
                    requiresCredit: !!provider.requiresCredit,
                    lines: plainLines
                }
            }
        }

        return emptyCandidate()
    }

    function parseLastWaveResult(data: var, provider: var): var {
        if (!data || typeof data !== "object")
            return emptyCandidate()
        const candidates = [data]
        if (data.data && typeof data.data === "object")
            candidates.push(data.data)
        if (data.primary && typeof data.primary === "object")
            candidates.push(data.primary)
        if (Array.isArray(data.tracks)) {
            for (let i = 0; i < data.tracks.length; i++)
                candidates.push(data.tracks[i])
        }
        let best = emptyCandidate()
        for (let i = 0; i < candidates.length; i++) {
            const parsed = parseLastWaveEntry(candidates[i], provider)
            if (parsed.rank > best.rank) {
                best = parsed
                if (best.rank === 3)
                    break
            }
        }
        return best
    }

    function chooseLrclibResult(results: var, provider: var): var {
        if (!Array.isArray(results) || results.length === 0)
            return emptyCandidate()

        const wantedTitle = normalizedMetadata(title)
        const wantedArtist = normalizedMetadata(artist)
        const wantedDuration = Number(duration) || 0
        const wordTagPattern = /<\d+:\d{1,2}(?:\.\d{1,3})?>/
        let bestItem = null
        let bestScore = -Infinity

        for (let i = 0; i < results.length; i++) {
            const item = results[i]
            if (!item || item.instrumental)
                continue
            const hasWord = !!item.hasWordSync && !!item.lyricsfile
            const syncedText = item.syncedLyrics || ""
            const plainText = item.plainLyrics || ""
            if (!hasWord && !syncedText && !plainText)
                continue

            const t = normalizedMetadata(item.trackName || item.name)
            const a = normalizedMetadata(item.artistName)
            const exactTitle = t === wantedTitle
            const partialTitle = t && wantedTitle && (t.includes(wantedTitle) || wantedTitle.includes(t))
            const exactArtist = a === wantedArtist && wantedArtist !== ""
            const partialArtist = a && wantedArtist && (a.includes(wantedArtist) || wantedArtist.includes(a))
            if (!exactTitle && !partialTitle)
                continue
            if (wantedArtist && a && !exactArtist && !partialArtist)
                continue

            let score = exactTitle ? 100 : 48
            if (exactArtist) score += 65
            else if (partialArtist) score += 28
            if (hasWord || (syncedText && wordTagPattern.test(syncedText)))
                score += 140
            else if (syncedText)
                score += 90
            else if (plainText)
                score += 20

            const itemDur = Number(item.duration) || 0
            if (wantedDuration > 0 && itemDur > 0)
                score -= Math.min(60, Math.abs(itemDur - wantedDuration) * 1.6)

            if (score > bestScore) {
                bestScore = score
                bestItem = item
            }
        }

        if (!bestItem || bestScore < 42)
            return emptyCandidate()

        const srcName = provider.requiresCredit ? provider.name : ""
        const srcUrl = provider.requiresCredit ? provider.url : ""
        const reqCredit = !!provider.requiresCredit

        if (bestItem.hasWordSync && bestItem.lyricsfile) {
            const wordLines = parseLrclibLyricsfile(bestItem.lyricsfile)
            if (wordLines.length > 0)
                return { rank: 3, mode: "word", source: srcName, sourceUrl: srcUrl, requiresCredit: reqCredit, lines: wordLines }
        }
        if (bestItem.syncedLyrics) {
            const synced = parseLrc(bestItem.syncedLyrics)
            if (synced.length > 0) {
                const hasWords = synced.some(l => l.words && l.words.length > 0)
                return { rank: hasWords ? 3 : 2, mode: hasWords ? "word" : "line", source: srcName, sourceUrl: srcUrl, requiresCredit: reqCredit, lines: synced }
            }
        }
        if (bestItem.plainLyrics) {
            const plain = parsePlainLyrics(bestItem.plainLyrics)
            if (plain.length > 0)
                return { rank: 1, mode: "plain", source: srcName, sourceUrl: srcUrl, requiresCredit: reqCredit, lines: plain }
        }
        return emptyCandidate()
    }

    // --- Sequential quality-priority runner ---

    function applyCandidate(key: string, candidate: var, hadNetworkError: bool): void {
        if (candidate && candidate.lines && candidate.lines.length > 0) {
            lyrics = candidate.lines
            syncMode = candidate.mode || "plain"
            source = candidate.source || ""
            sourceUrl = candidate.sourceUrl || ""
            requiresCredit = !!candidate.requiresCredit
            state = "ready"
            remember(key, candidate, "ready")
        } else if (hadNetworkError) {
            resetOutput("error")
        } else {
            resetOutput("none")
            remember(key, null, "none")
        }
    }

    function runStep(key: string, t: string, a: string, d: int, step: int, best: var, hadNetworkError: bool, omitDuration: bool): void {
        if (key !== currentKey || key !== trackKey())
            return

        if ((best && best.rank === 3) || step >= providers.length) {
            applyCandidate(key, best, hadNetworkError)
            return
        }

        const provider = providers[step]
        if (Date.now() < Number(cooldowns[provider.id] || 0)) {
            runStep(key, t, a, d, step + 1, best, true, false)
            return
        }

        const request = new XMLHttpRequest()
        activeRequest = request
        request.timeout = 8500

        const advance = (parsed, stepFailed) => {
            const nextBest = (parsed && parsed.rank > best.rank) ? parsed : best
            const nextErr = hadNetworkError || stepFailed
            if (nextBest.rank === 3) {
                applyCandidate(key, nextBest, nextErr)
                return
            }
            runStep(key, t, a, d, step + 1, nextBest, nextErr, false)
        }

        // QML's XMLHttpRequest has no working timeout, so requestWatchdog calls this
        expireRequest = () => {
            if (activeRequest !== request)
                return
            abortRequest()
            if (key === currentKey)
                advance(null, true)
        }

        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE || activeRequest !== request)
                return
            activeRequest = null
            if (key !== currentKey || key !== trackKey())
                return
            if (request.status === 429 || request.status === 503) {
                setCooldown(provider.id, parseRetryAfterMs(request, request.status === 429 ? 30000 : 10000))
                advance(null, true)
                return
            }
            const serverErr = request.status === 0 || request.status >= 500
            if (request.status === 200) {
                try {
                    const rawText = String(request.responseText || "").trim()
                    if (provider.id === "lastwave") {
                        const parsed = rawText.startsWith("<")
                            ? parseTtml(rawText, provider)
                            : parseLastWaveResult(JSON.parse(rawText), provider)
                        advance(parsed, false)
                    } else {
                        advance(chooseLrclibResult(JSON.parse(rawText), provider), false)
                    }
                    return
                } catch (e) {
                    advance(null, true)
                    return
                }
            }
            if (provider.id === "lastwave" && request.status === 404 && d > 0 && !omitDuration) {
                runStep(key, t, a, d, step, best, hadNetworkError, true)
                return
            }
            advance(null, serverErr)
        }
        request.onerror = () => {
            if (activeRequest !== request || key !== currentKey)
                return
            activeRequest = null
            advance(null, true)
        }
        request.ontimeout = () => {
            if (activeRequest !== request || key !== currentKey)
                return
            activeRequest = null
            advance(null, true)
        }

        const ua = `SimplyBar/${ControlBus.projectVersion} (https://github.com/byvineet/simplybar)`
        if (provider.id === "lastwave") {
            const params = [`title=${encodeURIComponent(t)}`]
            if (a) params.push(`artist=${encodeURIComponent(a)}`)
            if (d > 0 && !omitDuration) params.push(`duration=${d}`)
            request.open("GET", `https://clashgram.org/v1/lyrics?${params.join("&")}`)
            try {
                request.setRequestHeader("User-Agent", ua)
                request.setRequestHeader("X-Client-ID", ControlBus.ensureLyricsClientId())
            } catch (e) { }
        } else {
            const artistQuery = a ? `&artist_name=${encodeURIComponent(a)}` : ""
            request.open("GET", `https://lrclib.net/api/search?track_name=${encodeURIComponent(t)}${artistQuery}`)
            try { request.setRequestHeader("X-User-Agent", ua) } catch (e) { }
        }
        request.send()
    }
}
