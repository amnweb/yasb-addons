pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../FrameWelcome"

// A dashboard that grows down out of a top bar, like Caelestia's: weather, you, the time, a calendar, CPU, memory and
// GPU, and what's playing. Resting the pointer on the middle of the bar opens it until the pointer leaves; the hotkey
// opens it until the hotkey, Escape or a click elsewhere. It takes no room on the bar.
Item {
    id: dashboard

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // Length of the stretch in the middle of the bar that opens the dashboard, in pixels
    property int hoverLength: 400
    // How long the dashboard stays after the pointer leaves it, in milliseconds
    property int closeDelay: 300
    property string locationId: "weather"
    // metric or imperial
    property string units: ThemeSettings.units
    property string windowManager: "komorebi"
    // The curves where the panel meets the bar, its bottom corners and the space around its contents
    property real fillet: 18
    property real cornerRadius: 24
    property real padding: 16
    property real spacing: 10
    property real cardRadius: 18
    property int spatialDuration: 450
    property list<real> spatialCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    property int fadeDuration: 220
    property color panelColor: bar.color
    property color cardColor: theme.colors.card
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color textOnAccentColor: theme.colors.textOnAccent
    property color trackColor: theme.colors.hover
    property font font
    font.family: theme.popup.font.family
    font.pixelSize: 12
    property font iconFont
    iconFont.family: theme.popup.iconFont.family

    property bool pinned: false
    // Widths of the Dashboard tab's outer and middle columns
    property int sideColumn: 200
    property int middleColumn: 300
    property date now: new Date()
    // Follows Windows' short time format: an H in it means 24-hour time
    property bool use24Hour: ThemeSettings.use24Hour
    // The tab shown; it stays when the dashboard closes
    property int currentTab: 0
    // Whether the small player under the top bar's middle shows while the dashboard is closed, kept across restarts
    readonly property string mediaPinFile: "%LOCALAPPDATA%/YASB/yasbelestia-media-pin.txt"
    property bool mediaPinned: FileStore.read(mediaPinFile).trim() === "true"
    // The small player and the notification cards show on the main screen only
    readonly property bool primary: Qt.application.screens.length > 0 && Qt.application.screens[0].name === bar.screenName
    readonly property bool miniShown: mediaPinned && primary && player.available && !panel.visible
        && (bar.Window.window?.visible ?? true)
    // The player's app icon, from its window: "" when it has none open
    readonly property string sourceIcon: (windowList.item?.windows ?? [])
        .find(w => w.process.toLowerCase() === player.process.toLowerCase())?.icon ?? ""

    function togglePin() {
        mediaPinned = !mediaPinned
        FileStore.write(mediaPinFile, String(mediaPinned))
    }

    onMiniShownChanged: miniShown ? mini.open(false) : mini.close()

    // Already pinned at startup: opened once the bar has its place on the screen
    Timer {
        interval: 1500
        running: true
        onTriggered: {
            if (dashboard.miniShown)
                mini.open(false)
        }
    }

    Loader {
        id: windowList

        active: panel.visible || dashboard.miniShown
        sourceComponent: WindowList {}
    }
    readonly property var tabs: [
        { name: qsTr("Dashboard"), glyph: "dashboard" },
        { name: qsTr("Media"), glyph: "music_note" },
        { name: qsTr("Performance"), glyph: "speed" },
        { name: qsTr("Weather"), glyph: "partly_cloudy_day" }
    ]

    function gigabytes(bytes: real): string {
        return (bytes / 1073741824).toFixed(1)
    }

    readonly property var pictures: ({
        sunnyDay: "sunny-day.svg", clearNight: "clear-night.svg", cloudyDay: "cloudy-day.svg",
        cloudyNight: "cloudy-night.svg", foggyDay: "foggy.svg", foggyNight: "foggy.svg",
        drizzleDay: "drizzle.svg", drizzleNight: "drizzle.svg", rainyDay: "rainy-day.svg",
        rainyNight: "rainy-night.svg", snowyDay: "snowy.svg", snowyNight: "snowy.svg",
        thunderstormDay: "thunderstorm.svg", thunderstormNight: "thunderstorm.svg"
    })

    // The pictures belong to FrameWeather, so the two widgets show the same ones
    function picture(condition: string): url {
        return Qt.resolvedUrl("../FrameWeather/icons/" + (pictures[condition] ?? "sunny-day.svg"))
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        return days > 0 ? qsTr("%1 d %2 h").arg(days).arg(hours)
            : hours > 0 ? qsTr("%1 h %2 min").arg(hours).arg(minutes) : qsTr("%1 min").arg(minutes)
    }

    function timeText(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds))
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`
    }

    function toggle() {
        if (panel.visible && !exit.running)
            close()
        else
            open(true)
    }

    function open(pin: bool) {
        closeTimer.stop()
        if (panel.visible && !exit.running) {
            // A hover doesn't undo the hotkey, the hotkey keeps a hovered dashboard open
            if (pin && !pinned) {
                pinned = true
                panel.requestActivate()
                keys.forceActiveFocus()
            }
            return
        }
        pinned = pin
        exit.stop()
        panel.framesUntilHidden = 0
        now = new Date()
        power.refresh()
        claudeUsage.run()
        fetchLyrics()
        panel.place()
        panel.show()
        panel.raise()
        if (pin) {
            panel.requestActivate()
            keys.forceActiveFocus()
        }
        enter.restart()
    }

    function close() {
        if (!panel.visible || exit.running)
            return
        enter.stop()
        exit.restart()
    }

    // The bar hides widgets with no size, so the dashboard takes the hover stretch; nothing is drawn there
    implicitWidth: hoverLength
    implicitHeight: bar.height

    Timer {
        id: closeTimer

        interval: dashboard.closeDelay
        onTriggered: {
            if (!dashboard.pinned && !zoneHover.hovered && !panelHover.hovered)
                dashboard.close()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: panel.visible
        onTriggered: dashboard.now = new Date()
    }

    // The stretch of the bar that opens the dashboard
    HoverHandler {
        id: zoneHover

        onHoveredChanged: hovered ? dashboard.open(false) : closeTimer.restart()
    }

    WeatherForecast {
        id: forecast

        hideDecimal: true
        locationId: dashboard.locationId
        units: dashboard.units
        // Matches FrameWeather, so both share one fetch
        forecastDays: 5
        timeFormat: dashboard.use24Hour ? "24h" : "12h"
    }

    PowerSession {
        id: power
    }

    NowPlaying {
        id: player

        positionInterval: 1000
        onThumbnailChanged: dashboard.coverTries = 0
    }

    // YASB can be asked for a cover before it has it, right after starting; the request fails and isn't made again,
    // so a failed cover is asked for again, a second later, a few times
    property bool coverBlank: false
    property int coverTries: 0

    function coverFailed(status: int) {
        if (status === Image.Error && coverTries < 5 && !coverRetry.running)
            coverRetry.start()
    }

    Timer {
        id: coverRetry

        interval: 1000
        onTriggered: {
            dashboard.coverTries++
            dashboard.coverBlank = true
            dashboard.coverBlank = false
        }
    }

    // Lyrics from lrclib.net for what's playing, sent the track's title and artist: each line with its time in
    // seconds, or -1 when the lyrics aren't synced
    property var lyrics: []
    property string lyricsKey: ""
    // loading, ready or none
    property string lyricsState: "none"
    // Where the track is, on a clock of its own: it runs from the last anchor while playing and only takes Windows'
    // position again when that differs by more than resyncThreshold seconds (a seek, a new track), because the
    // position Windows reports often lags a little and would make the lyrics step back
    property real playhead: 0
    property real anchorPosition: 0
    property real anchorTime: 0
    property real resyncThreshold: 1.5

    function estimate(): real {
        return player.playing ? anchorPosition + (Date.now() - anchorTime) / 1000 : anchorPosition
    }

    function anchor(position: real) {
        anchorPosition = position
        anchorTime = Date.now()
        playhead = position
    }
    // Seconds the lyrics wait behind the track; synced lyrics mark when a line starts, so a little delay keeps the
    // fill on the voice instead of ahead of it
    property real lyricsDelay: 0.35
    readonly property real lyricTime: playhead - lyricsDelay
    readonly property int lyricIndex: {
        let found = -1
        for (let i = 0; i < lyrics.length; i++) {
            if (lyrics[i].time < 0 || lyrics[i].time > lyricTime)
                break
            found = i
        }
        return found
    }

    // Synced lyrics: [mm:ss.xx] starts a line; enhanced ones also carry <mm:ss.xx> before words, kept as marks
    // with the character they start at, so those lines fill word by word on time
    function parseLrc(text: string): var {
        const lines = []
        const lineTag = /\[(\d+):(\d+(?:\.\d+)?)\]/g
        const wordTag = /<(\d+):(\d+(?:\.\d+)?)>/g
        for (const raw of text.split("\n")) {
            const body = raw.replace(/\[[^\]]*\]/g, "")
            const marks = []
            let words = ""
            let last = 0
            let match
            wordTag.lastIndex = 0
            while ((match = wordTag.exec(body)) !== null) {
                words += body.slice(last, match.index)
                marks.push({ time: Number(match[1]) * 60 + Number(match[2]), offset: words.length })
                last = match.index + match[0].length
            }
            words += body.slice(last)
            // QML's JavaScript has no trimStart or trimEnd
            const trimmed = words.replace(/^\s+/, "")
            const shift = words.length - trimmed.length
            words = trimmed.replace(/\s+$/, "")
            for (const mark of marks)
                mark.offset = Math.max(0, Math.min(words.length, mark.offset - shift))
            lineTag.lastIndex = 0
            while ((match = lineTag.exec(raw)) !== null)
                lines.push({ time: Number(match[1]) * 60 + Number(match[2]), text: words, marks: marks })
        }
        return lines.sort((a, b) => a.time - b.time)
    }

    // How many characters of a line are sung at a time, fractional for the letter being sung. Word marks give it
    // exactly; otherwise the line fills at a singing pace (charSeconds a letter) within its time
    property real charSeconds: 0.11

    function sungChars(index: int, at: real): real {
        const line = lyrics[index]
        if (!line || line.time < 0)
            return 0
        const length = line.text.length
        const marks = line.marks ?? []
        if (marks.length > 0) {
            let chars = 0
            for (let i = 0; i < marks.length; i++) {
                const mark = marks[i], next = marks[i + 1]
                if (at < mark.time)
                    break
                const end = next ? next.offset : length
                const span = next ? Math.max(0.05, next.time - mark.time) : Math.max(0.3, (end - mark.offset) * charSeconds)
                chars = mark.offset + (end - mark.offset) * Math.min(1, (at - mark.time) / span)
            }
            return chars
        }
        const next = lyrics[index + 1]
        const gap = next && next.time >= 0 ? next.time - line.time : 4
        const span = Math.max(0.6, Math.min(gap * 0.9, length * charSeconds))
        return length * Math.max(0, Math.min(1, (at - line.time) / span))
    }

    function escapeHtml(text: string): string {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    // A line as rich text: the sung part in the accent, the letter being sung fading into it, the rest dim
    function karaoke(text: string, chars: real, lit: color, dim: color): string {
        const whole = Math.floor(chars)
        const edge = text.charAt(whole)
        const tint = Qt.tint(dim, Qt.alpha(lit, chars - whole))
        return `<span style="color:${lit}">${escapeHtml(text.slice(0, whole))}</span>`
            + (edge ? `<span style="color:${tint}">${escapeHtml(edge)}</span>` : "")
            + `<span style="color:${dim}">${escapeHtml(text.slice(whole + 1))}</span>`
    }

    function fetchLyrics() {
        const key = player.available && player.title ? `${player.artist}|${player.title}` : ""
        if (key === lyricsKey)
            return
        lyricsKey = key
        lyrics = []
        if (key === "") {
            lyricsState = "none"
            return
        }
        lyricsState = "loading"
        const request = new XMLHttpRequest()
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE || key !== lyricsKey)
                return
            let results = []
            try {
                results = request.status === 200 ? JSON.parse(request.responseText) : []
            } catch (error) {
                results = []
            }
            // Synced lyrics first, then the one closest in length to the track
            const length = player.duration
            results.sort((a, b) => (!!b.syncedLyrics - !!a.syncedLyrics)
                || (length > 0 ? Math.abs(a.duration - length) - Math.abs(b.duration - length) : 0))
            const best = results.find(result => result.syncedLyrics || result.plainLyrics)
            if (best?.syncedLyrics)
                lyrics = parseLrc(best.syncedLyrics)
            else if (best?.plainLyrics)
                lyrics = best.plainLyrics.split("\n").map(line => ({ time: -1, text: line.trim(), marks: [] }))
            lyricsState = lyrics.length > 0 ? "ready" : "none"
        }
        request.open("GET", `https://lrclib.net/api/search?track_name=${encodeURIComponent(player.title)}`
            + `&artist_name=${encodeURIComponent(player.artist)}`)
        request.send()
    }

    Connections {
        target: player

        function onTitleChanged() {
            dashboard.anchor(player.position)
            if (panel.visible)
                dashboard.fetchLyrics()
        }

        function onPlayingChanged() {
            dashboard.anchor(player.position)
        }

        function onPositionChanged() {
            if (!player.playing || Math.abs(player.position - dashboard.estimate()) > dashboard.resyncThreshold)
                dashboard.anchor(player.position)
        }
    }

    Timer {
        interval: 33
        repeat: true
        running: panel.visible && dashboard.currentTab === 1 && player.playing
        onTriggered: dashboard.playhead = dashboard.estimate()
    }

    // Claude's plan limits from Claude Code's sign-in, through the amnweb.claudeusage addon's script, claude-usage.ps1 (it asks
    // api.anthropic.com and caches the answer), read every 5 minutes while the dashboard shows
    readonly property string claudeScript: decodeURIComponent(Qt.resolvedUrl("claude-usage.ps1")
        .toString().replace(/^file:\/\/\/(?=[A-Za-z]:)/, "").replace(/^file:/, ""))
    readonly property var claudeLimits: (claudeUsage.data?.limits ?? []).map(limit => ({
        name: limit.key === "five_hour" ? qsTr("5 hours") : limit.key === "seven_day" ? qsTr("7 days") : limit.name,
        percent: limit.percent ?? 0,
        resetsAt: limit.resetsAt ?? 0
    }))

    function resetText(resetsAt: real): string {
        if (!resetsAt)
            return ""
        const minutes = Math.max(0, Math.floor((resetsAt - now.getTime()) / 60000))
        const days = Math.floor(minutes / 1440), hours = Math.floor(minutes / 60) % 24, rest = minutes % 60
        const left = days ? `${days}d ${hours}h` : hours ? `${hours}h ${rest}m` : `${rest}m`
        const at = new Date(resetsAt)
        const time = Qt.formatTime(at, use24Hour ? "HH:mm" : "h:mm AP")
        return qsTr("Resets in %1").arg(left) + "\n" + (days ? `${Qt.locale().dayName(at.getDay(), Locale.ShortFormat)} ${time}` : time)
    }

    Process {
        id: claudeUsage

        command: [(Environment.value("SystemRoot") || "C:/Windows") + "/System32/WindowsPowerShell/v1.0/powershell.exe",
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned", "-File", dashboard.claudeScript,
            "usage", "300000", "cached"]
        format: "json"
        interval: 300000
        timeout: 25000
        active: panel.visible
    }

    // Read only while the dashboard shows
    Loader {
        id: monitors

        active: panel.visible
        sourceComponent: QtObject {
            property CpuMonitor cpu: CpuMonitor {}
            property MemoryMonitor memory: MemoryMonitor {}
            property GpuMonitor gpu: GpuMonitor {}
            property NetworkTrafficMonitor network: NetworkTrafficMonitor {}
        }
    }

    // The last minute of each reading, a sample a second while the dashboard shows, oldest first
    property list<real> cpuHistory: []
    property list<real> gpuHistory: []
    property list<real> memoryHistory: []
    property list<real> downloadHistory: []
    property list<real> uploadHistory: []
    property int historyLength: 60
    // The CPU temperature cpu-temp.ps1 writes as "<degrees C> <unix seconds>"; "" while there is no fresh one
    property string cpuTemp: ""

    function sample(list: list<real>, value: real): list<real> {
        const next = Array.from(list)
        next.push(value)
        return next.slice(-historyLength)
    }

    function speed(bytesPerSecond: real): string {
        const units = ["B/s", "KB/s", "MB/s", "GB/s"]
        let value = Math.max(0, bytesPerSecond)
        let unit = 0
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024
            ++unit
        }
        return `${value.toFixed(value < 10 && unit > 0 ? 1 : 0)} ${units[unit]}`
    }

    Timer {
        interval: 1000
        repeat: true
        running: monitors.item !== null
        onTriggered: {
            const readings = monitors.item
            dashboard.cpuHistory = dashboard.sample(dashboard.cpuHistory, readings.cpu.data?.percent?.total ?? 0)
            dashboard.gpuHistory = dashboard.sample(dashboard.gpuHistory, readings.gpu.data?.utilization ?? 0)
            dashboard.memoryHistory = dashboard.sample(dashboard.memoryHistory, readings.memory.data?.virtual?.percent ?? 0)
            dashboard.downloadHistory = dashboard.sample(dashboard.downloadHistory, readings.network.data?.downloadRate ?? 0)
            dashboard.uploadHistory = dashboard.sample(dashboard.uploadHistory, readings.network.data?.uploadRate ?? 0)
            const tempFile = "%ProgramFiles%/yasbelestia/cpu-temp.txt"
            const [celsius, written] = (FileStore.exists(tempFile) ? FileStore.read(tempFile) : "").trim().split(" ").map(Number)
            dashboard.cpuTemp = Date.now() / 1000 - written < 10 ? `${Math.round(celsius)} °C` : ""
        }
    }

    component Card: Rectangle {
        color: dashboard.cardColor
        radius: dashboard.cardRadius
    }

    component Label: Text {
        color: dashboard.textColor
        font.family: dashboard.font.family
        font.pixelSize: dashboard.font.pixelSize
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    // A rounded track filled from the bottom, with its name under it
    component Meter: ColumnLayout {
        id: meter

        required property string name
        // 0 to 100
        required property real value

        spacing: 8

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            implicitWidth: 12
            radius: width / 2
            color: dashboard.trackColor

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Math.max(width, parent.height * Math.min(100, meter.value) / 100)
                radius: width / 2
                color: dashboard.accentColor

                Behavior on height {
                    NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                }
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: meter.name
            color: dashboard.secondaryColor
            font.pixelSize: 11
            font.weight: 600
        }
    }

    // A card with an open ring that fills clockwise from its lower left, the value in the middle and details under it
    component Gauge: Card {
        id: gauge

        required property string title
        // 0 to 100
        required property real value
        property list<string> details
        // The last minute, 0 to 100, drawn under the details when given
        property list<real> history: []

        implicitWidth: 220
        implicitHeight: gaugeColumn.implicitHeight + 40

        ColumnLayout {
            id: gaugeColumn

            anchors.centerIn: parent
            spacing: 4

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 8
                implicitWidth: 140
                implicitHeight: 140

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: dashboard.trackColor
                        strokeWidth: 10
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: 70
                            centerY: 70
                            radiusX: 62
                            radiusY: 62
                            startAngle: 135
                            sweepAngle: 270
                        }
                    }

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: dashboard.accentColor
                        strokeWidth: 10
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: 70
                            centerY: 70
                            radiusX: 62
                            radiusY: 62
                            startAngle: 135
                            sweepAngle: 270 * Math.max(0.001, Math.min(100, gauge.value) / 100)

                            Behavior on sweepAngle {
                                NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                            }
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 0

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: `${Math.round(gauge.value)}%`
                        font.pixelSize: 26
                        font.weight: 700
                    }

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: gauge.title
                        color: dashboard.secondaryColor
                        font.weight: 600
                    }
                }
            }

            Repeater {
                model: gauge.details

                delegate: Label {
                    required property string modelData

                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: gauge.implicitWidth - 24
                    text: modelData
                    color: dashboard.secondaryColor
                }
            }

            HistoryGraph {
                Layout.topMargin: 8
                Layout.preferredWidth: gauge.implicitWidth - 40
                Layout.preferredHeight: 44
                visible: gauge.history.length > 1
                values: gauge.history
                lineColor: dashboard.accentColor
                gridColor: dashboard.theme.colors.divider
            }
        }
    }

    component Control: Text {
        id: control

        signal clicked

        color: enabled ? dashboard.textColor : dashboard.tertiaryColor
        font.family: dashboard.iconFont.family
        font.pixelSize: 18
        padding: 4

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: control.clicked()
        }
    }

    Window {
        id: panel

        property real reveal: 0
        property real contentsShown: 0
        property int framesUntilHidden: 0
        // The panel takes the current tab's size, morphing to the next one's when the tab changes
        property real targetDepth: contents.implicitHeight + 2 * dashboard.padding
        property real length: contents.implicitWidth + 2 * dashboard.padding
        readonly property real shownDepth: Math.max(0, targetDepth * reveal)
        readonly property real start: (width - length) / 2

        Behavior on targetDepth {
            enabled: panel.visible
            NumberAnimation { duration: dashboard.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: dashboard.spatialCurve }
        }
        Behavior on length {
            enabled: panel.visible
            NumberAnimation { duration: dashboard.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: dashboard.spatialCurve }
        }

        // Centered on the bar, hanging from it, big enough for the biggest tab and the panel's overshoot, so the
        // window never resizes while the panel morphs
        function place() {
            const origin = dashboard.bar.mapToGlobal(0, 0)
            let pageWidth = 0, pageHeight = 0
            for (const page of pages.children) {
                pageWidth = Math.max(pageWidth, page.implicitWidth)
                pageHeight = Math.max(pageHeight, page.implicitHeight)
            }
            const chrome = contents.implicitHeight - pages.Layout.preferredHeight
            width = Math.max(tabBar.implicitWidth, pageWidth) + 2 * dashboard.padding + 2 * dashboard.fillet
            height = Math.ceil((chrome + pageHeight + 2 * dashboard.padding) * 1.15)
            x = Math.round(origin.x + (dashboard.bar.width - width) / 2)
            y = Math.round(origin.y + dashboard.bar.height)
        }

        function point(along: real, across: real): string {
            return `${along} ${across}`
        }

        function arc(radius: real, sweep: int, along: real, across: real): string {
            return `A ${radius} ${radius} 0 0 ${1 - sweep} ${point(along, across)}`
        }

        // The panel with a curve into the bar at each end; a shallow panel is a rounded mound hanging from the bar
        function outline(): string {
            const d = shownDepth, s = start, l = length
            if (d <= 0 || l <= 0)
                return ""
            const f = dashboard.fillet
            const c = Math.min(dashboard.cornerRadius, l / 2)
            const reach = f + c
            const run = d >= reach ? reach : Math.sqrt(reach * reach - (reach - d) * (reach - d))
            const meetAlong = run * f / reach
            const meetAcross = f + (d - c - f) * f / reach
            const first = s + c, last = s + l - c
            const path = [`M ${point(first - run, 0)}`]
            if (d >= reach)
                path.push(arc(f, 0, s, f), `L ${point(s, d - c)}`)
            else
                path.push(arc(f, 0, first - run + meetAlong, meetAcross))
            path.push(arc(c, 1, first, d), `L ${point(last, d)}`)
            if (d >= reach)
                path.push(arc(c, 1, s + l, d - c), `L ${point(s + l, f)}`)
            else
                path.push(arc(c, 1, last + run - meetAlong, meetAcross))
            path.push(arc(f, 0, last + run, 0), "Z")
            return path.join(" ")
        }

        // A tab that grows while shown, such as the weather when its forecast arrives, takes the window with it
        Connections {
            target: contents

            function onImplicitWidthChanged() {
                if (panel.visible)
                    panel.place()
            }

            function onImplicitHeightChanged() {
                if (panel.visible)
                    panel.place()
            }
        }

        onActiveChanged: {
            if (!active && visible && dashboard.pinned)
                dashboard.close()
        }
        onAfterAnimating: {
            if (framesUntilHidden === 0)
                return
            if (--framesUntilHidden === 0) {
                hide()
                reveal = 0
                contentsShown = 0
            } else {
                update()
            }
        }

        transientParent: null
        // Opened by hovering, it leaves the focus with the app in front
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            | (dashboard.pinned ? 0 : Qt.WindowDoesNotAcceptFocus)
        color: "transparent"
        title: "Frame Dashboard"

        ParallelAnimation {
            id: enter

            NumberAnimation {
                target: panel
                property: "reveal"
                to: 1
                duration: dashboard.spatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: dashboard.spatialCurve
            }
            NumberAnimation {
                target: panel
                property: "contentsShown"
                to: 1
                duration: dashboard.fadeDuration
                easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1]
            }
        }

        ParallelAnimation {
            id: exit

            NumberAnimation {
                target: panel
                property: "reveal"
                to: 0
                duration: dashboard.spatialDuration * 0.7
                easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1]
            }
            NumberAnimation {
                target: panel
                property: "contentsShown"
                to: 0
                duration: dashboard.fadeDuration * 0.7
                easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1]
            }
            onFinished: {
                panel.framesUntilHidden = 2
                panel.update()
            }
        }

        // A press beside the panel closes it
        MouseArea {
            anchors.fill: parent
            onPressed: mouse => {
                if (!body.contains(mapToItem(body, mouse.x, mouse.y)))
                    dashboard.close()
            }
        }

        Item {
            id: keys

            Keys.onEscapePressed: dashboard.close()
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // A soft shadow under the panel, like Caelestia's elevation
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#000000"
                shadowOpacity: 0.5
                shadowBlur: 0.8
                blurMax: 24
            }

            ShapePath {
                fillColor: dashboard.panelColor
                strokeWidth: -1

                PathSvg {
                    path: panel.outline()
                }
            }
        }

        // The panel's body; the contents sit at its bottom, so they come down out of the bar with it
        Item {
            id: body

            x: panel.start
            width: panel.length
            height: panel.shownDepth
            clip: true

            HoverHandler {
                id: panelHover

                onHoveredChanged: {
                    if (!hovered)
                        closeTimer.restart()
                }
            }

            ColumnLayout {
                id: contents

                x: dashboard.padding
                anchors.bottom: parent.bottom
                anchors.bottomMargin: dashboard.padding
                opacity: panel.contentsShown
                spacing: 12

                RowLayout {
                    id: tabBar

                    Layout.fillWidth: true
                    spacing: 0

                    Repeater {
                        model: dashboard.tabs

                        delegate: Item {
                            id: tab

                            required property var modelData
                            required property int index
                            readonly property bool current: index === dashboard.currentTab
                            readonly property color tint: current ? dashboard.accentColor
                                : tabHover.hovered ? dashboard.textColor : dashboard.secondaryColor

                            Layout.fillWidth: true
                            implicitHeight: tabColumn.implicitHeight + 10

                            ColumnLayout {
                                id: tabColumn

                                anchors.centerIn: parent
                                spacing: 2

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: tab.modelData.glyph
                                    color: tab.tint
                                    font.family: dashboard.iconFont.family
                                    font.pixelSize: 18
                                }

                                Label {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: tab.modelData.name
                                    color: tab.tint
                                    font.weight: tab.current ? 600 : 400
                                }
                            }

                            HoverHandler {
                                id: tabHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: dashboard.currentTab = tab.index
                            }
                        }
                    }
                }

                // The line under the tabs, with a stroke under the current one that slides to the next
                Item {
                    Layout.fillWidth: true
                    Layout.topMargin: -12
                    implicitHeight: 3

                    readonly property real tabWidth: width / dashboard.tabs.length

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: dashboard.theme.colors.divider
                    }

                    Rectangle {
                        width: parent.tabWidth * 0.4
                        height: 3
                        radius: 1.5
                        x: dashboard.currentTab * parent.tabWidth + (parent.tabWidth - width) / 2
                        color: dashboard.accentColor

                        Behavior on x {
                            NumberAnimation {
                                duration: dashboard.spatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: dashboard.spatialCurve
                            }
                        }
                    }
                }

                // As big as the current tab, so the panel morphs to it; the new tab slides in from its side
                StackLayout {
                    id: pages

                    property int previous: dashboard.currentTab
                    readonly property Item page: children[currentIndex] ?? null

                    Layout.preferredWidth: page?.implicitWidth ?? 0
                    Layout.preferredHeight: page?.implicitHeight ?? 0
                    currentIndex: dashboard.currentTab
                    transform: Translate {
                        id: slide
                    }
                    onCurrentIndexChanged: {
                        slideIn.from = currentIndex > previous ? 40 : -40
                        previous = currentIndex
                        slideIn.restart()
                        fadeIn.restart()
                    }

                    NumberAnimation {
                        id: slideIn

                        target: slide
                        property: "x"
                        to: 0
                        duration: dashboard.spatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: dashboard.spatialCurve
                    }

                    NumberAnimation {
                        id: fadeIn

                        target: pages
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: dashboard.fadeDuration
                        easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1]
                    }

            RowLayout {
                spacing: dashboard.spacing

                // Three columns, so the cards line up: weather over the time, you over the calendar, Claude over
                // the CPU, memory and GPU
                GridLayout {
                    Layout.fillHeight: true
                    columns: 3
                    rowSpacing: dashboard.spacing
                    columnSpacing: dashboard.spacing

                    // Weather
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: dashboard.sideColumn
                        implicitHeight: weatherRow.implicitHeight + 32

                        RowLayout {
                            id: weatherRow

                            anchors.centerIn: parent
                            spacing: 14

                            Image {
                                Layout.preferredWidth: 56
                                Layout.preferredHeight: 56
                                source: dashboard.picture(forecast.condition)
                                sourceSize: Qt.size(56, 56)
                            }

                            ColumnLayout {
                                spacing: 0

                                Label {
                                    text: forecast.ready ? forecast.values.temp : "--"
                                    font.pixelSize: 28
                                    font.weight: 600
                                }

                                Label {
                                    Layout.maximumWidth: 130
                                    text: forecast.ready ? forecast.values.condition_text : qsTr("No weather")
                                    color: dashboard.secondaryColor
                                }
                            }
                        }
                    }

                    // You: your picture filling the card's height, then your name, Windows, the window manager and uptime
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: dashboard.middleColumn
                        implicitWidth: userRow.implicitWidth + 28
                        implicitHeight: 112

                        RowLayout {
                            id: userRow

                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 16

                            Item {
                                Layout.preferredWidth: 84
                                Layout.preferredHeight: 84
                                Layout.alignment: Qt.AlignVCenter

                                Rectangle {
                                    anchors.fill: parent
                                    radius: dashboard.cardRadius - 6
                                    color: dashboard.accentColor
                                    visible: avatar.status !== Image.Ready

                                    Label {
                                        anchors.centerIn: parent
                                        text: power.userName.charAt(0).toUpperCase()
                                        color: dashboard.textOnAccentColor
                                        font.pixelSize: 34
                                        font.weight: 600
                                    }
                                }

                                Image {
                                    id: avatar

                                    anchors.fill: parent
                                    visible: false
                                    source: power.avatar
                                    sourceSize: Qt.size(192, 192)
                                    fillMode: Image.PreserveAspectCrop
                                }

                                Rectangle {
                                    id: avatarMask

                                    anchors.fill: parent
                                    radius: dashboard.cardRadius - 6
                                    visible: false
                                    layer.enabled: true
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: avatar
                                    visible: avatar.status === Image.Ready
                                    maskEnabled: true
                                    maskSource: avatarMask
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 6

                                Repeater {
                                    model: [
                                        { glyph: "person", text: power.userName },
                                        { glyph: "desktop_windows", text: "Windows" },
                                        { glyph: "grid_view", text: dashboard.windowManager },
                                        { glyph: "timer", text: dashboard.uptimeText(power.uptime) }
                                    ]

                                    delegate: RowLayout {
                                        id: fact

                                        required property var modelData

                                        Layout.fillWidth: true
                                        spacing: 10

                                        Text {
                                            Layout.alignment: Qt.AlignVCenter
                                            text: fact.modelData.glyph
                                            color: dashboard.accentColor
                                            font.family: dashboard.iconFont.family
                                            font.pixelSize: 16
                                        }

                                        Label {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            text: fact.modelData.text
                                            font.pixelSize: 13
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Claude: each plan limit as a thin bar, with the time to its reset
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: dashboard.sideColumn
                        implicitHeight: claudeColumn.implicitHeight + 28

                        ColumnLayout {
                            id: claudeColumn

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: 14
                            spacing: 6

                            RowLayout {
                                spacing: 6

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "auto_awesome"
                                    color: dashboard.accentColor
                                    font.family: dashboard.iconFont.family
                                    font.pixelSize: 16
                                }

                                Label {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "Claude"
                                    font.pixelSize: 13
                                    font.weight: 600
                                }
                            }

                            Repeater {
                                model: dashboard.claudeLimits

                                delegate: ColumnLayout {
                                    id: limit

                                    required property var modelData

                                    Layout.fillWidth: true
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Label {
                                            Layout.fillWidth: true
                                            text: limit.modelData.name
                                            color: dashboard.secondaryColor
                                            font.pixelSize: 11
                                        }

                                        Label {
                                            text: `${Math.round(limit.modelData.percent)}%`
                                            font.pixelSize: 11
                                            font.weight: 600
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 5
                                        radius: 2.5
                                        color: dashboard.trackColor

                                        Rectangle {
                                            width: parent.width * Math.min(100, limit.modelData.percent) / 100
                                            height: parent.height
                                            radius: 2.5
                                            color: limit.modelData.percent >= 80 ? dashboard.theme.colors.critical
                                                : dashboard.accentColor
                                        }
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: dashboard.resetText(limit.modelData.resetsAt).split("\n")[0]
                                        color: dashboard.tertiaryColor
                                        font.pixelSize: 10
                                    }
                                }
                            }

                            Label {
                                visible: dashboard.claudeLimits.length === 0
                                text: claudeUsage.running ? qsTr("Reading…") : qsTr("No usage yet")
                                color: dashboard.tertiaryColor
                                font.pixelSize: 11
                            }
                        }
                    }

                    // The time: the weekday above, hours in the accent beside the minutes, AM/PM and the date below
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: dashboard.sideColumn
                        implicitHeight: timeColumn.implicitHeight + 32

                        ColumnLayout {
                            id: timeColumn

                            anchors.centerIn: parent
                            spacing: 4

                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: Qt.locale().standaloneDayName(dashboard.now.getDay()).toUpperCase()
                                color: dashboard.tertiaryColor
                                font.pixelSize: 11
                                font.weight: 600
                                font.letterSpacing: 2
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 0

                                Label {
                                    text: dashboard.use24Hour ? Qt.formatTime(dashboard.now, "HH")
                                        : Qt.formatTime(dashboard.now, "h AP").replace(/\s*[AP]M$/i, "")
                                    color: dashboard.accentColor
                                    font.pixelSize: 48
                                    font.weight: 600
                                }

                                Label {
                                    Layout.bottomMargin: 4
                                    text: ":"
                                    color: dashboard.tertiaryColor
                                    font.pixelSize: 40
                                    font.weight: 600
                                }

                                Label {
                                    text: Qt.formatTime(dashboard.now, "mm")
                                    font.pixelSize: 48
                                    font.weight: 600
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 8

                                Rectangle {
                                    visible: !dashboard.use24Hour
                                    implicitWidth: ampm.implicitWidth + 14
                                    implicitHeight: 20
                                    radius: 10
                                    color: Qt.alpha(dashboard.accentColor, 0.18)

                                    Label {
                                        id: ampm

                                        anchors.centerIn: parent
                                        text: Qt.formatTime(dashboard.now, "AP")
                                        color: dashboard.accentColor
                                        font.pixelSize: 11
                                        font.weight: 700
                                    }
                                }

                                Label {
                                    text: Qt.formatDate(dashboard.now, "d MMM yyyy")
                                    color: dashboard.secondaryColor
                                }
                            }
                        }
                    }

                    // This month, its days spread over the whole card
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: dashboard.middleColumn
                        implicitHeight: 250

                        ColumnLayout {
                            id: calendar

                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 4

                            Label {
                                Layout.leftMargin: 6
                                Layout.bottomMargin: 4
                                text: Qt.formatDate(dashboard.now, "MMMM yyyy")
                                font.pixelSize: 14
                                font.weight: 600
                            }

                            DayOfWeekRow {
                                Layout.fillWidth: true

                                delegate: Label {
                                    required property string shortName

                                    text: shortName
                                    color: dashboard.tertiaryColor
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }

                            MonthGrid {
                                id: grid

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                month: dashboard.now.getMonth()
                                year: dashboard.now.getFullYear()

                                delegate: Label {
                                    id: day

                                    required property var model
                                    readonly property bool today: model.today

                                    text: model.day
                                    color: today ? dashboard.textOnAccentColor
                                        : model.month === grid.month ? dashboard.textColor : dashboard.tertiaryColor
                                    font.weight: today ? 700 : 400
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 26
                                        height: 26
                                        radius: 13
                                        color: dashboard.accentColor
                                        visible: day.today
                                        z: -1
                                    }
                                }
                            }
                        }
                    }

                    // CPU, memory and GPU
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: dashboard.sideColumn
                        implicitWidth: meters.implicitWidth + 40

                        RowLayout {
                            id: meters

                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 18

                            Meter {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                name: "CPU"
                                value: monitors.item?.cpu.data.percent.total ?? 0
                            }

                            Meter {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                name: "RAM"
                                value: monitors.item?.memory.data.virtual?.percent ?? 0
                            }

                            Meter {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                name: "GPU"
                                value: monitors.item?.gpu.data.utilization ?? 0
                            }
                        }
                    }
                }

                // What's playing: the cover in a ring that fills as the track plays, the track and the controls
                Card {
                    Layout.fillHeight: true
                    implicitWidth: 210

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 6

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.bottomMargin: 8
                            implicitWidth: 132
                            implicitHeight: 132

                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    fillColor: "transparent"
                                    strokeColor: dashboard.trackColor
                                    strokeWidth: 4
                                    capStyle: ShapePath.RoundCap

                                    PathAngleArc {
                                        centerX: 66
                                        centerY: 66
                                        radiusX: 64
                                        radiusY: 64
                                        startAngle: -90
                                        sweepAngle: 360
                                    }
                                }

                                ShapePath {
                                    fillColor: "transparent"
                                    strokeColor: dashboard.accentColor
                                    strokeWidth: 4
                                    capStyle: ShapePath.RoundCap

                                    PathAngleArc {
                                        centerX: 66
                                        centerY: 66
                                        radiusX: 64
                                        radiusY: 64
                                        startAngle: -90
                                        sweepAngle: player.duration > 0 ? 360 * Math.min(1, player.position / player.duration) : 0
                                    }
                                }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 112
                                height: 112
                                radius: 56
                                color: dashboard.trackColor
                                visible: cover.status !== Image.Ready

                                Label {
                                    anchors.centerIn: parent
                                    text: "music_note"
                                    color: dashboard.tertiaryColor
                                    font.family: dashboard.iconFont.family
                                    font.pixelSize: 36
                                }
                            }

                            Image {
                                id: cover

                                anchors.centerIn: parent
                                width: 112
                                height: 112
                                visible: false
                                source: dashboard.coverBlank ? "" : player.thumbnail
                                cache: false
                                onStatusChanged: dashboard.coverFailed(status)
                                sourceSize: Qt.size(224, 224)
                                fillMode: Image.PreserveAspectCrop
                            }

                            Rectangle {
                                id: coverMask

                                anchors.fill: cover
                                radius: width / 2
                                visible: false
                                layer.enabled: true
                            }

                            MultiEffect {
                                anchors.fill: cover
                                source: cover
                                visible: cover.status === Image.Ready
                                maskEnabled: true
                                maskSource: coverMask
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: player.available ? player.title : qsTr("Nothing playing")
                            font.pixelSize: 13
                            font.weight: 600
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            visible: player.available && player.albumTitle !== ""
                            text: player.albumTitle
                            color: dashboard.secondaryColor
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            visible: player.available
                            text: player.artist
                            color: dashboard.accentColor
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            visible: player.available && player.duration > 0
                            text: `${dashboard.timeText(player.position)} / ${dashboard.timeText(player.duration)}`
                            color: dashboard.tertiaryColor
                            font.pixelSize: 11
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 14
                            visible: player.available

                            Control {
                                text: "skip_previous"
                                enabled: player.canPrevious
                                onClicked: player.previous()
                            }

                            Control {
                                text: player.playing ? "pause" : "play_arrow"
                                enabled: player.canPlayPause
                                color: dashboard.accentColor
                                font.pixelSize: 24
                                onClicked: player.playPause()
                            }

                            Control {
                                text: "skip_next"
                                enabled: player.canNext
                                onClicked: player.next()
                            }
                        }
                    }
                }
            }

                    // Media: the cover, the track, a bar to seek and the controls
                    RowLayout {
                        spacing: 24

                        // A round cover with the music's bands rising around it
                        ColumnLayout {
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 4

                            // A round cover with the music's bands rising around it
                            Item {
                                id: coverArea

                                readonly property real coverSize: 176
                                readonly property real reach: 36
                                readonly property int bands: 64

                                implicitWidth: coverSize + 2 * (reach + 6)
                                implicitHeight: implicitWidth

                                AudioLevels {
                                    id: visualizer

                                    bands: coverArea.bands
                                    running: panel.visible && dashboard.currentTab === 1
                                }

                                Repeater {
                                    model: coverArea.bands

                                    delegate: Rectangle {
                                        id: band

                                        required property int index
                                        readonly property real center: coverArea.width / 2

                                        width: 4
                                        height: 4 + (visualizer.levels[index] ?? 0) * coverArea.reach
                                        radius: 2
                                        color: dashboard.accentColor
                                        opacity: 0.75
                                        x: center - width / 2
                                        y: center - coverArea.coverSize / 2 - 6 - height
                                        transform: Rotation {
                                            origin.x: band.width / 2
                                            origin.y: band.center - band.y
                                            angle: band.index * 360 / coverArea.bands
                                        }
                                    }
                                }

                                Item {
                                    anchors.centerIn: parent
                                    width: coverArea.coverSize
                                    height: coverArea.coverSize

                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: dashboard.cardColor
                                    visible: bigCover.status !== Image.Ready

                                    Label {
                                        anchors.centerIn: parent
                                        text: "music_note"
                                        color: dashboard.tertiaryColor
                                        font.family: dashboard.iconFont.family
                                        font.pixelSize: 56
                                    }
                                }

                                Image {
                                    id: bigCover

                                    anchors.fill: parent
                                    visible: false
                                    source: dashboard.coverBlank ? "" : player.thumbnail
                                    cache: false
                                    onStatusChanged: dashboard.coverFailed(status)
                                    sourceSize: Qt.size(440, 440)
                                    fillMode: Image.PreserveAspectCrop
                                }

                                Rectangle {
                                    id: bigCoverMask

                                    anchors.fill: parent
                                    radius: width / 2
                                    visible: false
                                    layer.enabled: true
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: bigCover
                                    visible: bigCover.status === Image.Ready
                                    maskEnabled: true
                                    maskSource: bigCoverMask
                                }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 300
                            Layout.fillHeight: true
                            Layout.rightMargin: 8
                            spacing: 4

                            Item {
                                Layout.fillHeight: true
                            }

                            // Where the sound comes from, and the pin that keeps the small player under the top bar
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 10
                                visible: player.available
                                spacing: 8

                                Rectangle {
                                    implicitWidth: sourceRow.implicitWidth + 20
                                    implicitHeight: 28
                                    radius: height / 2
                                    color: dashboard.cardColor

                                    Row {
                                        id: sourceRow

                                        anchors.centerIn: parent
                                        spacing: 6

                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: dashboard.sourceIcon !== ""
                                            width: 16
                                            height: 16
                                            sourceSize: Qt.size(32, 32)
                                            source: dashboard.sourceIcon
                                        }
                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: dashboard.sourceIcon === ""
                                            text: "music_note"
                                            color: dashboard.secondaryColor
                                            font.family: dashboard.iconFont.family
                                            font.pixelSize: 16
                                        }
                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: player.appName || player.process.replace(/\.exe$/i, "")
                                            color: dashboard.secondaryColor
                                            font.pixelSize: 12
                                        }
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    implicitWidth: pinRow.implicitWidth + 20
                                    implicitHeight: 28
                                    radius: height / 2
                                    color: dashboard.mediaPinned ? dashboard.accentColor
                                        : pinHover.hovered ? dashboard.trackColor : dashboard.cardColor

                                    Row {
                                        id: pinRow

                                        anchors.centerIn: parent
                                        spacing: 4

                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "push_pin"
                                            color: dashboard.mediaPinned ? dashboard.textOnAccentColor : dashboard.secondaryColor
                                            font.family: dashboard.iconFont.family
                                            font.pixelSize: 15
                                        }
                                        Label {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: dashboard.mediaPinned ? qsTr("Pinned") : qsTr("Pin")
                                            color: dashboard.mediaPinned ? dashboard.textOnAccentColor : dashboard.secondaryColor
                                            font.pixelSize: 12
                                            font.weight: 600
                                        }
                                    }

                                    HoverHandler {
                                        id: pinHover
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                    TapHandler {
                                        onTapped: dashboard.togglePin()
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: player.available ? player.title : qsTr("Nothing playing")
                                color: dashboard.textColor
                                font.family: dashboard.font.family
                                font.pixelSize: 24
                                font.weight: 700
                                textFormat: Text.PlainText
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Label {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                visible: player.available
                                text: player.artist
                                color: dashboard.accentColor
                                font.pixelSize: 14
                                font.weight: 600
                            }

                            Label {
                                Layout.fillWidth: true
                                visible: player.available && player.albumTitle !== ""
                                text: player.albumTitle
                                color: dashboard.secondaryColor
                                font.pixelSize: 12
                            }

                            // Shows where a drag would seek to until the button is released
                            Item {
                                id: seekBar

                                readonly property real fraction: seekArea.pressed ? seekArea.fraction
                                    : player.duration > 0 ? Math.min(1, player.position / player.duration) : 0

                                Layout.fillWidth: true
                                Layout.topMargin: 16
                                implicitHeight: 16
                                enabled: player.available && player.canSeek && player.duration > 0

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width
                                    height: 4
                                    radius: 2
                                    color: dashboard.trackColor

                                    Rectangle {
                                        width: parent.width * seekBar.fraction
                                        height: parent.height
                                        radius: 2
                                        color: dashboard.accentColor
                                    }
                                }

                                Rectangle {
                                    visible: seekBar.enabled
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: (parent.width - width) * seekBar.fraction
                                    width: 12
                                    height: 12
                                    radius: 6
                                    color: dashboard.accentColor
                                }

                                MouseArea {
                                    id: seekArea

                                    property real fraction: 0

                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: mouse => fraction = Math.max(0, Math.min(1, mouse.x / width))
                                    onPositionChanged: mouse => fraction = Math.max(0, Math.min(1, mouse.x / width))
                                    onReleased: player.seek(fraction * player.duration)
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                Label {
                                    text: dashboard.timeText(seekBar.fraction * player.duration)
                                    color: dashboard.tertiaryColor
                                    font.pixelSize: 11
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                Label {
                                    text: dashboard.timeText(player.duration)
                                    color: dashboard.tertiaryColor
                                    font.pixelSize: 11
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.topMargin: 6
                                spacing: 18
                                enabled: player.available

                                Control {
                                    text: "shuffle"
                                    enabled: player.canShuffle
                                    color: player.shuffle ? dashboard.accentColor : enabled ? dashboard.secondaryColor
                                        : dashboard.tertiaryColor
                                    font.pixelSize: 15
                                    onClicked: player.toggleShuffle()
                                }

                                Control {
                                    text: "skip_previous"
                                    enabled: player.canPrevious
                                    onClicked: player.previous()
                                }

                                Rectangle {
                                    implicitWidth: 48
                                    implicitHeight: 48
                                    radius: 24
                                    color: dashboard.accentColor
                                    opacity: player.canPlayPause ? 1 : 0.5

                                    Control {
                                        anchors.centerIn: parent
                                        text: player.playing ? "pause" : "play_arrow"
                                        enabled: player.canPlayPause
                                        color: dashboard.textOnAccentColor
                                        font.pixelSize: 20
                                        onClicked: player.playPause()
                                    }
                                }

                                Control {
                                    text: "skip_next"
                                    enabled: player.canNext
                                    onClicked: player.next()
                                }

                                Control {
                                    text: player.repeat === "track" ? "repeat_one" : "repeat"
                                    enabled: player.canRepeat
                                    color: player.repeat !== "none" ? dashboard.accentColor : enabled
                                        ? dashboard.secondaryColor : dashboard.tertiaryColor
                                    font.pixelSize: 15
                                    onClicked: player.cycleRepeat()
                                }
                            }

                            Item {
                                Layout.fillHeight: true
                            }
                        }

                        // The lyrics, from lrclib.net. Synced ones scroll to the line being sung, which grows, glows with
                        // the music's bass and fills letter by letter; the others shrink, fade and blur with distance.
                        // Click a synced line to jump to it
                        Card {
                            id: lyricsCard

                            // The bass, 0 to 1, from the cover's visualizer
                            readonly property real beat: {
                                const levels = visualizer.levels
                                const count = Math.min(6, levels.length)
                                let sum = 0
                                for (let i = 0; i < count; i++)
                                    sum += levels[i]
                                return count > 0 ? sum / count : 0
                            }

                            function scrollToCurrent() {
                                const item = lyricRepeater.itemAt(dashboard.lyricIndex)
                                scroll.to = item ? Math.max(-lyricFlick.topMargin, Math.min(
                                    lyricFlick.contentHeight - lyricFlick.height + lyricFlick.bottomMargin,
                                    item.y + item.height / 2 - lyricFlick.height / 2)) : -lyricFlick.topMargin
                                scroll.restart()
                            }

                            Layout.fillHeight: true
                            implicitWidth: 300
                            implicitHeight: 300
                            clip: true

                            Connections {
                                target: dashboard

                                function onLyricIndexChanged() {
                                    lyricsCard.scrollToCurrent()
                                }

                                function onLyricsChanged() {
                                    scroll.stop()
                                    lyricFlick.contentY = -lyricFlick.topMargin
                                }
                            }

                            Flickable {
                                id: lyricFlick

                                anchors.fill: parent
                                anchors.margins: 12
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
                                    easing.bezierCurve: dashboard.spatialCurve
                                }

                                Column {
                                    id: lyricColumn

                                    width: lyricFlick.width
                                    spacing: 14

                                    Repeater {
                                        id: lyricRepeater

                                        model: dashboard.lyrics

                                        delegate: Text {
                                            id: line

                                            required property var modelData
                                            required property int index
                                            readonly property bool synced: modelData.time >= 0
                                            readonly property bool current: index === dashboard.lyricIndex
                                            readonly property int distance: synced && dashboard.lyricIndex >= 0
                                                ? Math.abs(index - dashboard.lyricIndex) : 0

                                            // Narrower than the column, so the grown current line still fits
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: lyricColumn.width / 1.15
                                            text: current ? dashboard.karaoke(modelData.text || "♪",
                                                    dashboard.sungChars(index, dashboard.lyricTime), dashboard.accentColor,
                                                    Qt.alpha(dashboard.textColor, 0.3))
                                                : dashboard.escapeHtml(modelData.text || "♪")
                                            textFormat: Text.RichText
                                            wrapMode: Text.Wrap
                                            horizontalAlignment: Text.AlignHCenter
                                            color: synced && index < dashboard.lyricIndex ? dashboard.tertiaryColor
                                                : dashboard.secondaryColor
                                            font.family: dashboard.font.family
                                            font.pixelSize: 16
                                            font.weight: current ? 700 : 500
                                            transformOrigin: Item.Center
                                            // The current line stands out: bigger and fully lit; the others step back
                                            scale: current ? 1.15 : distance === 0 ? 1 : 0.9
                                            opacity: current || distance === 0 ? 1 : Math.max(0.15, 0.6 - (distance - 1) * 0.15)

                                            Behavior on scale {
                                                NumberAnimation {
                                                    duration: 500
                                                    easing.type: Easing.BezierSpline
                                                    easing.bezierCurve: dashboard.spatialCurve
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
                                                shadowColor: dashboard.accentColor
                                                shadowHorizontalOffset: 0
                                                shadowVerticalOffset: 0
                                                shadowBlur: 0.6
                                                shadowOpacity: 0.2 + 0.5 * lyricsCard.beat
                                            }

                                            TapHandler {
                                                enabled: line.synced && player.canSeek
                                                onTapped: player.seek(line.modelData.time)
                                            }
                                        }
                                    }
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                visible: dashboard.lyrics.length === 0
                                text: dashboard.lyricsState === "loading" ? qsTr("Looking for lyrics…")
                                    : player.available ? qsTr("No lyrics found") : qsTr("Nothing playing")
                                color: dashboard.tertiaryColor
                            }
                        }
                    }

                    // Performance: CPU, GPU and memory as rings with their last minute, and the network below
                    ColumnLayout {
                        spacing: dashboard.spacing

                    RowLayout {
                        spacing: dashboard.spacing

                        Gauge {
                            readonly property var reading: monitors.item?.cpu.data

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            title: "CPU"
                            history: dashboard.cpuHistory
                            value: reading?.percent.total ?? 0
                            details: [
                                `${((reading?.freq.current ?? 0) / 1000).toFixed(2)} GHz`,
                                dashboard.cpuTemp,
                                qsTr("%1 cores · %2 threads").arg(reading?.cores.physical ?? 0).arg(reading?.cores.total ?? 0)
                            ].filter(line => line !== "")
                        }

                        Gauge {
                            readonly property var reading: monitors.item?.gpu.data

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            title: "GPU"
                            history: dashboard.gpuHistory
                            value: reading?.utilization ?? 0
                            details: [
                                reading?.name ?? "",
                                `${reading?.temp ?? 0} °C`,
                                `${dashboard.gigabytes(reading?.mem_used ?? 0)} / ${dashboard.gigabytes(reading?.mem_total ?? 0)} GB`
                            ]
                        }

                        Gauge {
                            readonly property var reading: monitors.item?.memory.data

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            title: "RAM"
                            history: dashboard.memoryHistory
                            value: reading?.virtual?.percent ?? 0
                            details: [
                                `${dashboard.gigabytes(reading?.virtual?.used ?? 0)} / ${dashboard.gigabytes(reading?.virtual?.total ?? 0)} GB`,
                                qsTr("Swap %1 / %2 GB").arg(dashboard.gigabytes(reading?.swap?.used ?? 0))
                                    .arg(dashboard.gigabytes(reading?.swap?.total ?? 0))
                            ]
                        }
                    }

                        Card {
                            id: networkCard

                            readonly property var reading: monitors.item?.network.data

                            Layout.fillWidth: true
                            implicitHeight: networkRow.implicitHeight + 28

                            RowLayout {
                                id: networkRow

                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 16

                                Repeater {
                                    model: [
                                        { glyph: "download", name: qsTr("Download"), history: dashboard.downloadHistory,
                                            rate: networkCard.reading?.downloadRate ?? 0, total: networkCard.reading?.sessionDownloaded ?? 0 },
                                        { glyph: "upload", name: qsTr("Upload"), history: dashboard.uploadHistory,
                                            rate: networkCard.reading?.uploadRate ?? 0, total: networkCard.reading?.sessionUploaded ?? 0 }
                                    ]

                                    delegate: RowLayout {
                                        id: flow

                                        required property var modelData

                                        Layout.fillWidth: true
                                        spacing: 10

                                        Text {
                                            Layout.alignment: Qt.AlignVCenter
                                            text: flow.modelData.glyph
                                            color: dashboard.accentColor
                                            font.family: dashboard.iconFont.family
                                            font.pixelSize: 20
                                        }

                                        ColumnLayout {
                                            spacing: 0

                                            Label {
                                                text: dashboard.speed(flow.modelData.rate)
                                                font.pixelSize: 14
                                                font.weight: 600
                                            }

                                            Label {
                                                text: qsTr("%1 · %2 this session").arg(flow.modelData.name)
                                                    .arg(dashboard.speed(flow.modelData.total).replace("/s", ""))
                                                color: dashboard.tertiaryColor
                                                font.pixelSize: 11
                                            }
                                        }

                                        HistoryGraph {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 40
                                            visible: flow.modelData.history.length > 1
                                            values: flow.modelData.history
                                            maximum: Math.max(1024, ...flow.modelData.history)
                                            lineColor: dashboard.accentColor
                                            gridColor: dashboard.theme.colors.divider
                                            grid: false
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Weather: now with its details, the next hours as a curve, and the next days with their range
                    ColumnLayout {
                        id: weatherTab

                        // Every other hour, so the 8 columns have room
                        readonly property var hours: forecast.upcoming.filter((hour, index) => index % 2 === 0).slice(0, 8)
                        readonly property var temps: hours.map(hour => hour.temperature ?? 0)
                        readonly property real coolest: temps.length ? Math.min(...temps) : 0
                        readonly property real warmest: temps.length ? Math.max(...temps) : 0
                        readonly property real weekLow: forecast.days.length ? Math.min(...forecast.days.map(day => day.low ?? 0)) : 0
                        readonly property real weekHigh: forecast.days.length ? Math.max(...forecast.days.map(day => day.high ?? 0)) : 1

                        spacing: dashboard.spacing

                        RowLayout {
                            spacing: dashboard.spacing

                            // Now
                            Card {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 420
                                implicitHeight: nowRow.implicitHeight + 36

                                RowLayout {
                                    id: nowRow

                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 18

                                    Image {
                                        Layout.alignment: Qt.AlignVCenter
                                        Layout.preferredWidth: 96
                                        Layout.preferredHeight: 96
                                        source: dashboard.picture(forecast.condition)
                                        sourceSize: Qt.size(96, 96)
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 2

                                        RowLayout {
                                            spacing: 4

                                            Text {
                                                text: "location_on"
                                                color: dashboard.tertiaryColor
                                                font.family: dashboard.iconFont.family
                                                font.pixelSize: 14
                                            }

                                            Label {
                                                Layout.fillWidth: true
                                                text: forecast.values?.location ?? ""
                                                color: dashboard.secondaryColor
                                            }
                                        }

                                        Label {
                                            text: forecast.ready ? forecast.values.temp : "--"
                                            font.pixelSize: 52
                                            font.weight: 700
                                        }

                                        Label {
                                            Layout.fillWidth: true
                                            text: forecast.values?.condition_text ?? ""
                                            font.pixelSize: 15
                                            font.weight: 600
                                        }

                                        Label {
                                            Layout.fillWidth: true
                                            visible: forecast.ready
                                            text: qsTr("Feels like %1 · %2 / %3").arg(forecast.values?.feelslike ?? "")
                                                .arg(forecast.values?.max_temp ?? "").arg(forecast.values?.min_temp ?? "")
                                            color: dashboard.tertiaryColor
                                        }
                                    }
                                }
                            }

                            // The details, each with its icon
                            Card {
                                Layout.fillHeight: true
                                Layout.preferredWidth: 320
                                implicitHeight: details.implicitHeight + 36

                                GridLayout {
                                    id: details

                                    anchors.fill: parent
                                    anchors.margins: 18
                                    columns: 2
                                    rowSpacing: 12
                                    columnSpacing: 12

                                    Repeater {
                                        model: forecast.ready ? [
                                            { glyph: "humidity_percentage", name: qsTr("Humidity"), value: forecast.values.humidity },
                                            { glyph: "air", name: qsTr("Wind"), value: forecast.values.wind },
                                            { glyph: "umbrella", name: qsTr("Rain"), value: forecast.values.rain_chance },
                                            { glyph: "wb_sunny", name: qsTr("UV"), value: forecast.values.uv },
                                            { glyph: "wb_twilight", name: qsTr("Sunrise"), value: forecast.values.sunrise },
                                            { glyph: "bedtime", name: qsTr("Sunset"), value: forecast.values.sunset }
                                        ] : []

                                        delegate: RowLayout {
                                            id: detail

                                            required property var modelData

                                            Layout.fillWidth: true
                                            spacing: 10

                                            Rectangle {
                                                implicitWidth: 34
                                                implicitHeight: 34
                                                radius: 17
                                                color: Qt.alpha(dashboard.accentColor, 0.15)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: detail.modelData.glyph
                                                    color: dashboard.accentColor
                                                    font.family: dashboard.iconFont.family
                                                    font.pixelSize: 18
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 0

                                                Label {
                                                    Layout.fillWidth: true
                                                    text: detail.modelData.value ?? "--"
                                                    font.pixelSize: 13
                                                    font.weight: 600
                                                }

                                                Label {
                                                    text: detail.modelData.name
                                                    color: dashboard.tertiaryColor
                                                    font.pixelSize: 11
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // The next 16 hours, every other one: a curve of the temperature over each hour's time, picture and value
                        Card {
                            Layout.fillWidth: true
                            implicitHeight: hourColumn.implicitHeight + 32

                            ColumnLayout {
                                id: hourColumn

                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 6

                                Label {
                                    text: qsTr("Next hours")
                                    font.pixelSize: 13
                                    font.weight: 600
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Repeater {
                                        model: weatherTab.hours

                                        delegate: ColumnLayout {
                                            id: hour

                                            required property var modelData
                                            required property int index

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            spacing: 2

                                            Label {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: hour.modelData.temperatureText
                                                font.weight: 600
                                            }

                                            Image {
                                                Layout.alignment: Qt.AlignHCenter
                                                Layout.preferredWidth: 28
                                                Layout.preferredHeight: 28
                                                source: dashboard.picture(hour.modelData.condition)
                                                sourceSize: Qt.size(28, 28)
                                            }

                                            // Filling lets the column, and so the row, stretch across the card
                                            Label {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: hour.index === 0 ? qsTr("Now") : hour.modelData.timeText
                                                color: dashboard.tertiaryColor
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                }

                                // The curve runs through the middle of each hour's column
                                HistoryGraph {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 46
                                    values: weatherTab.temps.map(temp => temp - weatherTab.coolest + 1)
                                    maximum: weatherTab.warmest - weatherTab.coolest + 2
                                    lineColor: dashboard.accentColor
                                    grid: false
                                    transform: [
                                        Scale {
                                            xScale: weatherTab.hours.length > 1 ? (weatherTab.hours.length - 1) / weatherTab.hours.length : 1
                                        },
                                        Translate {
                                            x: weatherTab.hours.length ? parent.width / weatherTab.hours.length / 2 : 0
                                        }
                                    ]
                                }
                            }
                        }

                        // The next days, each with its range within the week's coolest and warmest
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: dashboard.spacing

                            Repeater {
                                model: forecast.days

                                delegate: Card {
                                    id: day

                                    required property var modelData
                                    required property int index
                                    readonly property real span: Math.max(1, weatherTab.weekHigh - weatherTab.weekLow)

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: dayColumn.implicitHeight + 28
                                    color: index === 0 ? Qt.alpha(dashboard.accentColor, 0.12) : dashboard.cardColor

                                    ColumnLayout {
                                        id: dayColumn

                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 6

                                        Label {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: day.index === 0 ? qsTr("Today")
                                                : Qt.locale().standaloneDayName(day.modelData.weekday, Locale.ShortFormat)
                                            color: day.index === 0 ? dashboard.accentColor : dashboard.secondaryColor
                                            font.weight: 600
                                        }

                                        Image {
                                            Layout.alignment: Qt.AlignHCenter
                                            Layout.preferredWidth: 40
                                            Layout.preferredHeight: 40
                                            source: dashboard.picture(day.modelData.condition)
                                            sourceSize: Qt.size(40, 40)
                                        }

                                        RowLayout {
                                            Layout.alignment: Qt.AlignHCenter
                                            spacing: 6

                                            Label {
                                                text: day.modelData.highText
                                                font.weight: 700
                                            }

                                            Label {
                                                text: day.modelData.lowText
                                                color: dashboard.tertiaryColor
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 4
                                            radius: 2
                                            color: dashboard.trackColor

                                            Rectangle {
                                                x: parent.width * ((day.modelData.low ?? 0) - weatherTab.weekLow) / day.span
                                                width: Math.max(4, parent.width * ((day.modelData.high ?? 0) - (day.modelData.low ?? 0)) / day.span)
                                                height: parent.height
                                                radius: 2
                                                color: dashboard.accentColor
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // The pinned player, small like a phone's island: the cover, the title and the music's bands,
    // grown out of the top bar's middle while the dashboard is closed. A click plays or pauses
    FrameDrawer {
        id: mini

        bar: dashboard.bar
        keepOpen: true
        padding: 6
        fillet: 12
        cornerRadius: 18
        title: "Frame Media"

        RowLayout {
            spacing: 10

            Item {
                implicitWidth: 24
                implicitHeight: 24

                Rectangle {
                    anchors.fill: parent
                    // Follows the island's corners: its radius less the padding
                    radius: mini.cornerRadius - mini.padding
                    color: dashboard.cardColor
                    visible: miniCover.status !== Image.Ready
                }

                Image {
                    id: miniCover

                    anchors.fill: parent
                    visible: false
                    source: dashboard.coverBlank ? "" : player.thumbnail
                    cache: false
                    onStatusChanged: dashboard.coverFailed(status)
                    sourceSize: Qt.size(48, 48)
                    fillMode: Image.PreserveAspectCrop
                }

                Rectangle {
                    id: miniCoverMask

                    anchors.fill: parent
                    radius: mini.cornerRadius - mini.padding
                    visible: false
                    layer.enabled: true
                }

                MultiEffect {
                    anchors.fill: parent
                    source: miniCover
                    visible: miniCover.status === Image.Ready
                    maskEnabled: true
                    maskSource: miniCoverMask
                }
            }

            // A fixed width, so the island keeps its size from track to track
            Label {
                Layout.preferredWidth: 260
                horizontalAlignment: Text.AlignHCenter
                text: {
                    const escape = text => text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
                    return player.artist === "" ? escape(player.title)
                        : `${escape(player.title)}<font color="${dashboard.secondaryColor}"> · ${escape(player.artist)}</font>`
                }
                textFormat: Text.StyledText
                elide: Text.ElideRight
                font.pixelSize: 12
                font.weight: 600
            }

            // The bands, rising from the middle both ways
            Row {
                id: cava

                readonly property int bands: 6

                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: 4
                spacing: 2

                AudioLevels {
                    id: miniLevels

                    bands: cava.bands
                    running: mini.visible && player.playing
                }

                Repeater {
                    model: cava.bands

                    Rectangle {
                        required property int index

                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 2 + (miniLevels.levels[index] ?? 0) * 14
                        radius: 1
                        color: dashboard.accentColor
                    }
                }
            }
        }

        TapHandler {
            onTapped: player.playPause()
        }
    }
}
