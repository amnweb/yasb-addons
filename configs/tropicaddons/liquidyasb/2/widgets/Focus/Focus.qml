pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import "FocusRounds.js" as Rounds
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

// The clock app of the bar: work and breaks by turns, timers and alarms. A ring on the bar empties with them.
Item {
    id: focusTimer
    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property var round: store.value
    readonly property bool running: round.endsAt > 0
    readonly property bool active: Rounds.active(round)
    property double now: Date.now()
    readonly property int remaining: Rounds.left(round, now)
    readonly property real amount: remaining / Rounds.length(round)
    readonly property color workInk: "#ff9d6e"
    readonly property color pauseInk: "#7fd6a8"
    readonly property color ink: round.phase === "work" ? workInk : pauseInk
    readonly property string clockText: Rounds.clock(remaining)
    readonly property string formatHint: "25 · 1:30 · 1.30 · 1,30 · 1:30:00"
    readonly property string summary: sameDay && round.rounds > 0
        ? (round.rounds === 1 ? Strings.tr("Today: 1 round, %1") : Strings.tr("Today: %1 rounds, %2").arg(round.rounds))
            .arg(lengthText(Math.round(round.minutes * 60)))
        : Strings.tr("No rounds yet today")
    readonly property string phaseText: round.phase === "work" ? Strings.tr("Focus") : round.phase === "pause" ? Strings.tr("Break") : Strings.tr("Long break")
    readonly property bool sameDay: round.day === Rounds.key(new Date(now))

    // The width of what stands between the two buttons of a row, the same in each so they make one column
    readonly property int column: 68
    readonly property int available: Math.min(Screen.height, Screen.desktopAvailableHeight) - (bar.vertical ? 0 : bar.height)
    readonly property bool compact: available < 508
    readonly property bool shortScreen: available < 426
    readonly property var tabs: [Strings.tr("Focus"), Strings.tr("Timer"), Strings.tr("Alarm")]
    FontMetrics {
        id: tabMetrics
        font.family: focusTimer.theme.popup.font.family
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }
    readonly property string unit: Strings.tr("%1 min").arg("").trim()

    function set(next) {
        now = Date.now()
        store.set(next)
    }
    function toggle() {
        const at = Date.now()
        if (running && at >= round.endsAt) { tick(); return }
        hush()
        set(running ? Rounds.pause(round, at) : Rounds.start(round, at))
    }
    function tick() {
        now = Date.now()
        if (!running || !store.leads()) return
        // A frame can fire just before the deadline. Recheck the remainder
        // instead of waiting for a whole extra second, also after retiming.
        if (now < round.endsAt) {
            if (round.endsAt - now < 1000) {
                finishCheck.interval = Math.max(16, round.endsAt - now + 8)
                finishCheck.restart()
            }
            return
        }
        finishCheck.stop()
        const ended = round
        // One that ended while YASB was closed ends quietly, the break after it is not started on its own
        const late = now - ended.endsAt > 60000
        big.cancel()
        bar.dismiss?.("focus")
        const next = Rounds.next(ended, ended.endsAt, true)
        set(ended.phase === "work" && !late ? Rounds.start(next, now) : next)
        if (late) return
        tell(ended)
        ring(ended.sound, Rounds.times(ended.sound))
    }

    // The bar's capsule tells it, with what one may want to do. Where it cannot be seen Windows does.
    function tell(ended) {
        const worked = ended.phase === "work", title = worked ? Strings.tr("Time for a break") : Strings.tr("The break is over")
        const more = () => { hush(); set(Rounds.extend(round, ended.phase, ended.round, 5, Date.now())) }
        const shown = bar.announce?.({ kind: "focus", group: "timers", glyph: worked ? "\ue541" : "\ue425", ink: worked ? pauseInk : workInk, title: title, seconds: 20,
            actions: [{ text: worked ? Strings.tr("Break") : Strings.tr("Start"), primary: true, run: () => { hush(); if (!worked && !running) toggle() } },
                { text: Strings.tr("%1 min more").arg(5), run: more }], closed: () => hush() })
        // Only alarms and timers come over a game. The melody has said it.
        if (!shown && !asleep) Notifier.toast(title, worked ? `${phaseText}: ${lengthText(Rounds.length(round))}` : Strings.tr("Start the next round when you are ready"))
    }

    // Timers and alarms, kept and rung by YASB itself
    readonly property alias alarms: clockwork
    readonly property var nextTimer: clockwork.timers[0] ?? null
    readonly property color timerInk: "#ffb84d"
    readonly property color alarmInk: "#ffb84d"
    readonly property int snoozeMinutes: 5
    readonly property bool twelveHours: bar.prefs?.clock12 === true
    readonly property list<string> dayNames: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"].map(name => Strings.tr(name))
    readonly property list<string> dayShort: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].map(name => Strings.tr(name))
    // Read when the panel opens
    property string today: ""
    readonly property var pageNames: ["focus", "timer", "alarm"]
    // The tab it was left on, also after a restart
    readonly property string page: lastPage.value
    function turnTo(name) { if (pageNames.includes(name) && name !== page) lastPage.set(name) }
    Glass.SavedData { id: lastPage; path: folder.file("tab.json"); clean: read => focusTimer.pageNames.includes(read) ? read : "focus" }
    // They ring with the melody of the focus timer, and one of them is never silent
    readonly property string tuneName: round.sound || "Alarm05"
    readonly property string tuneFile: FileStore.exists(soundFile(tuneName)) ? soundFile(tuneName) : ""
    AlarmClock {
        id: clockwork
        soundFile: focusTimer.tuneFile
        soundSeconds: 60
        soundInterval: focusTimer.tuneFile ? Math.round(Rounds.sounds[focusTimer.tuneName]*1000) + 400 : 3000
        onRingingChanged: focusTimer.showRing()
    }
    property bool ringShown: false
    function showRing() {
        const now = clockwork.ringing
        if (!now) { if (ringShown) { ringShown = false; bar.dismiss?.("ring"); ringWindow.item?.leave() } return }
        ringShown = true
        const timer = now.kind === "timer", title = now.name || (timer ? Strings.tr("Time's up") : timeText(now.at))
        const text = timer ? lengthText(now.duration) : now.name ? timeText(now.at) : Strings.tr("Alarm")
        if (bar.announce?.({ kind: "ring", group: "timers", glyph: timer ? "\ue425" : "\ue855", ink: timer ? timerInk : alarmInk, title: title, text: text, shake: true, seconds: 0,
                actions: [{ text: Strings.tr("Stop"), primary: true, run: () => clockwork.stop() }, { text: Strings.tr("Snooze %1 min").arg(snoozeMinutes), run: () => clockwork.snooze(snoozeMinutes) }],
                lost: () => showRingWindow(now.kind, title, text) })) ringWindow.item?.leave()
        else showRingWindow(now.kind, title, text)
    }
    function showRingWindow(kind, title, text) {
        if (!clockwork.ringing) return
        ringWindow.active = true
        ringWindow.item.appear({ kind: kind, title: title, text: text })
    }
    // Made when it is needed for the first time
    Loader { id: ringWindow; active: false; sourceComponent: RingWindow { host: focusTimer } }

    function timeText(at): string { return Qt.formatTime(new Date(at), twelveHours ? "h:mm AP" : "HH:mm") }
    function lengthText(seconds: int): string {
        const parts = [[Math.floor(seconds / 3600), "%1 h"], [Math.floor(seconds / 60) % 60, "%1 min"], [seconds % 60, "%1 s"]]
        return parts.filter(part => part[0] > 0).map(part => Strings.tr(part[1]).arg(part[0])).join(" ")
    }
    function leftText(seconds: int): string {
        const hours = Math.floor(seconds / 3600), minutes = Math.floor(seconds / 60) % 60, rest = String(seconds % 60).padStart(2, "0")
        return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${rest}` : `${minutes}:${rest}`
    }
    function timerLeft(timer): int { return timer.paused || Math.max(0, Math.ceil((timer.endsAt - clockwork.now) / 1000)) }
    function timerText(timer): string {
        const text = timer.paused ? Strings.tr("Paused") : Strings.tr("Rings at %1").arg(timeText(timer.endsAt))
        return timer.name ? `${timer.name} · ${text}` : text
    }
    function daysText(days): string {
        switch (days.join("")) {
        case "0123456": return Strings.tr("Every day")
        case "01234": return Strings.tr("Monday to Friday")
        case "56": return Strings.tr("Saturday and Sunday")
        }
        return days.length === 1 ? Strings.tr("Every %1").arg(dayNames[days[0]]) : days.map(day => dayShort[day]).join(", ")
    }
    // For alarms that ring once
    function onceIsToday(hour: int, minute: int): bool { const time = new Date(); return hour*60 + minute > time.getHours()*60 + time.getMinutes() }
    function alarmText(alarm): string {
        const days = Array.from(alarm.days)
        const text = alarm.snoozedUntil ? Strings.tr("Snoozed until %1").arg(timeText(alarm.snoozedUntil)) : days.length > 0 ? daysText(days)
            : !alarm.on ? Strings.tr("Once") : onceIsToday(alarm.hour, alarm.minute) ? Strings.tr("Today") : Strings.tr("Tomorrow")
        return alarm.name ? `${alarm.name} · ${text}` : text
    }

    // The melody plays a few times and then ends by itself. Anything done with the timer ends it at once.
    property int rings: 0
    readonly property bool ringing: melody.running
    function soundFile(name) { return `file:///${Environment.value("SystemRoot").replace(/\\/g, "/")}/Media/${name}.wav` }
    function ring(name, times) {
        hush()
        if (!name) return
        // A Windows without its melodies still says something
        if (!FileStore.exists(soundFile(name))) { Notifier.playSound(); return }
        rings = times
        melody.interval = Rounds.sounds[name]*1000
        Notifier.playSound(soundFile(name))
        melody.restart()
    }
    function hush() { if (!melody.running) return; melody.stop(); rings = 0; Notifier.stopSound() }
    Timer {
        id: melody
        onTriggered: if (--focusTimer.rings > 0) { Notifier.playSound(focusTimer.soundFile(focusTimer.round.sound)); restart() }
    }

    DataFolder { id: folder }
    Glass.SavedData { id: store; path: folder.file("focus.json"); clean: Rounds.clean }
    Timer { id: finishCheck; onTriggered: focusTimer.tick() }
    // Under a full-screen app the seconds are not seen: then it waits for the end alone
    readonly property bool asleep: bar.asleep === true
    Timer { interval: 1000; repeat: true; running: focusTimer.running && !focusTimer.asleep; triggeredOnStart: true; onTriggered: focusTimer.tick() }
    Timer { interval: focusTimer.asleep ? Math.max(16, focusTimer.round.endsAt - Date.now() + 8) : 1000; repeat: true; running: focusTimer.running && focusTimer.asleep; onTriggered: focusTimer.tick() }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: [Strings.tr("Focus, timers and alarms"), active ? `${phaseText} ${clockText}` : "", nextTimer ? `${Strings.tr("Timer")} ${leftText(timerLeft(nextTimer))}` : ""].filter(part => part).join(", ")
    Accessible.onPressAction: press()
    Keys.onReturnPressed: press()
    Keys.onSpacePressed: press()
    Component.onDestruction: { hush(); panel.hide(); ringWindow.item?.hide(); if (bar?.counter === focusTimer) bar.counter = null }
    // Beside the clock only the time that runs is shown, here only the sign
    readonly property bool told: bar.timeBesideClock === true
    Component.onCompleted: if (bar.counter !== undefined) bar.counter = focusTimer
    // While it rings, the first click only ends the sound. From the time beside the clock it opens on what runs.
    function press(from, running) {
        if (clockwork.ringing) clockwork.stop()
        else if (ringing) { hush(); bar.dismiss?.("focus") }
        else {
            if (running && !panel.visible) turnTo(active ? "focus" : "timer")
            openPanel(from)
        }
    }
    function openPanel(from) {
        panel.stand = from ?? focusTimer
        if (!panel.visible) today = Rounds.key(new Date())
        panel.toggle()
    }
    // With the whole bar the capsule goes too
    Connections {
        target: focusTimer.Window.window
        function onVisibleChanged() { if (clockwork.ringing) Qt.callLater(focusTimer.showRing) }
    }

    Row {
        id: row
        height: parent.height
        spacing: 6
        Glass.Symbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: focusTimer.told || !focusTimer.active && !focusTimer.nextTimer || focusTimer.ringing
            text: focusTimer.ringing ? "\ue7f7" : "\ue425"
            color: focusTimer.ringing || focusTimer.told && focusTimer.running ? focusTimer.ink : focusTimer.told && focusTimer.nextTimer ? focusTimer.timerInk : focusTimer.theme.colors.text
        }
        FocusRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: focusTimer.active && !focusTimer.ringing && !focusTimer.told
            width: 16; height: 16
            amount: focusTimer.amount
            ink: focusTimer.ink
            opacity: focusTimer.running ? 1 : 0.55
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: focusTimer.active && !focusTimer.bar.vertical && !focusTimer.told
            text: focusTimer.clockText
            font.features: ({ "tnum": 1 })
            color: focusTimer.running ? focusTimer.theme.colors.text : focusTimer.theme.colors.textTertiary
        }
        FocusRing {
            anchors.verticalCenter: parent.verticalCenter
            visible: focusTimer.nextTimer !== null && !focusTimer.told
            width: 16; height: 16
            amount: focusTimer.nextTimer ? focusTimer.timerLeft(focusTimer.nextTimer) / Math.max(1, focusTimer.nextTimer.duration) : 0
            ink: focusTimer.timerInk
            opacity: focusTimer.nextTimer?.paused ? 0.55 : 1
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: focusTimer.nextTimer !== null && !focusTimer.bar.vertical && !focusTimer.told
            text: focusTimer.nextTimer ? focusTimer.leftText(focusTimer.timerLeft(focusTimer.nextTimer)) : ""
            font.features: ({ "tnum": 1 })
            color: focusTimer.nextTimer?.paused ? focusTimer.theme.colors.textTertiary : focusTimer.theme.colors.text
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) focusTimer.press()
            else focusTimer.bar.showWidgetMenu(focusTimer, "Focus", [
                [focusTimer.running ? "\ue034" : "\ue037",
                 focusTimer.ringing ? Strings.tr("Stop") : focusTimer.running ? Strings.tr("Pause") : Strings.tr("Start"),
                 () => focusTimer.ringing ? focusTimer.hush() : focusTimer.toggle()]
            ])
        }
    }

    component Minutes: RowLayout {
        id: minutes
        property string text
        property string part
        property int step: 5
        readonly property int amount: Math.round(focusTimer.round[part] * 60)
        property alias value: value
        function add(up: bool) { focusTimer.set(Rounds.configure(focusTimer.round, part, Rounds.stepped(part, amount, step * 60, up))) }
        spacing: 4
        Glass.PanelText { theme: focusTimer.theme; Layout.fillWidth: true; text: minutes.text }
        Glass.SymbolButton { systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 28; implicitHeight: 28; size: 16; quiet: false; glyph: "\ue15b"; tip: `${minutes.text} −`; enabled: minutes.amount > Rounds.limits[minutes.part][0]; onClicked: minutes.add(false) }
        MinuteField {
            id: value
            Layout.preferredWidth: focusTimer.column
            text: minutes.amount % 60 || minutes.amount >= 3600 ? Rounds.clock(minutes.amount) : Strings.tr("%1 min").arg(minutes.amount / 60)
            seconds: minutes.amount
            part: minutes.part
            unit: focusTimer.unit
            tip: minutes.text + ", " + focusTimer.formatHint
            family: focusTimer.theme.popup.font.family
            color: focusTimer.theme.colors.text
            ink: minutes.part === "work" ? focusTimer.workInk : focusTimer.pauseInk
            reducedMotion: focusTimer.reducedMotion
            onChosen: chosen => focusTimer.set(Rounds.configure(focusTimer.round, minutes.part, chosen))
        }
        Glass.SymbolButton { systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 28; implicitHeight: 28; size: 16; quiet: false; glyph: "\ue145"; tip: `${minutes.text} +`; enabled: minutes.amount < Rounds.limits[minutes.part][1]; onClicked: minutes.add(true) }
    }

    Glass.GlassPanel {
        id: panel
        owner: focusTimer
        title: Strings.tr("Focus, timers and alarms")
        readonly property real tabWidth: Math.ceil(Math.max(...focusTimer.tabs.map(label => tabMetrics.advanceWidth(label)))) + 20
        width: Math.min(focusTimer.Screen.width - 16, Math.max(290, tabWidth * 3 + 6 + margin * 2))
        spacing: focusTimer.shortScreen ? 4 : focusTimer.compact ? 6 : 14
        margin: focusTimer.shortScreen ? 8 : focusTimer.compact ? 12 : 16

        Glass.GlassTabs {
            Layout.fillWidth: true
            theme: focusTimer.theme
            reducedMotion: focusTimer.reducedMotion
            names: focusTimer.tabs
            current: focusTimer.pageNames.indexOf(focusTimer.page)
            onChosen: index => focusTimer.turnTo(focusTimer.pageNames[index])
        }
        // Only the page that is seen exists
        Loader { id: timerPage; Layout.fillWidth: true; Layout.preferredHeight: item?.implicitHeight ?? 0; visible: active; active: panel.visible && focusTimer.page === "timer"; sourceComponent: TimerPage { host: focusTimer } }
        Loader { id: alarmPage; Layout.fillWidth: true; Layout.preferredHeight: item?.implicitHeight ?? 0; visible: active; active: panel.visible && focusTimer.page === "alarm"; sourceComponent: AlarmPage { host: focusTimer } }

        ColumnLayout {
            id: focusPage
            Layout.fillWidth: true
            visible: focusTimer.page === "focus"
            spacing: focusTimer.shortScreen ? 4 : focusTimer.compact ? 6 : 12

            GridLayout {
                Layout.alignment: Qt.AlignHCenter
                columns: focusTimer.shortScreen ? 2 : 1
                rowSpacing: focusPage.spacing
                columnSpacing: 24
                FocusRing {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: focusTimer.compact ? 0 : 4
                    Layout.preferredWidth: focusTimer.compact ? 152 : 168
                    Layout.preferredHeight: Layout.preferredWidth
                    thickness: 9
                    // While its time is typed the ring follows the number, a full turn is an hour. Then it fills again.
                    amount: big.typing && big.typed ? Math.min(1, big.typed / 3600) : focusTimer.amount
                    ink: focusTimer.ink
                    Behavior on amount { enabled: big.typing && !focusTimer.reducedMotion; NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 1
                        Glass.PanelText { theme: focusTimer.theme; anchors.horizontalCenter: parent.horizontalCenter; text: big.typing && focusTimer.active ? Strings.tr("Remaining") : focusTimer.phaseText; rank: 1 }
                        MinuteField {
                            id: big
                            part: focusTimer.round.phase === "work" ? "work" : "pause"
                            anchors.horizontalCenter: parent.horizontalCenter
                            // A long break is three breaks, it has no time of its own
                            editable: focusTimer.round.phase !== "rest"
                            text: focusTimer.clockText
                            seconds: focusTimer.remaining
                            unit: focusTimer.unit
                            tip: focusTimer.formatHint
                            size: text.length > 6 ? 32 : 38
                            weight: Font.Light
                            family: focusTimer.theme.popup.font.family
                            color: focusTimer.theme.colors.text
                            ink: focusTimer.ink
                            reducedMotion: focusTimer.reducedMotion
                            follower: workRow.value
                            onChosen: chosen => focusTimer.set(Rounds.retime(focusTimer.round, chosen, Date.now()))
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 5
                            topPadding: 3
                            opacity: big.typing ? 0.3 : 1
                            Repeater {
                                model: 4
                                Rectangle {
                                    required property int index
                                    readonly property bool over: index < focusTimer.round.round || (index === focusTimer.round.round && focusTimer.round.phase !== "work")
                                    width: 6; height: 6; radius: 3
                                    color: over ? focusTimer.workInk : Qt.alpha("#ffffff", 0.2)
                                }
                            }
                        }
                    }
                }
                GridLayout {
                    Layout.alignment: Qt.AlignCenter
                    columns: focusTimer.shortScreen ? 1 : 3
                    rowSpacing: 6
                    columnSpacing: 10
                    Glass.SymbolButton { Layout.alignment: Qt.AlignCenter; systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 40; implicitHeight: 40; size: 21; glyph: "\ue042"; tip: Strings.tr("Start over"); enabled: focusTimer.active || focusTimer.round.phase !== "work" || focusTimer.round.round > 0; onClicked: focusTimer.set(Rounds.reset(focusTimer.round)) }
                    Glass.SymbolButton { Layout.alignment: Qt.AlignCenter; systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 52; implicitHeight: 52; size: 30; quiet: false; primary: true; glyph: focusTimer.running ? "\ue034" : "\ue037"; tip: focusTimer.running ? Strings.tr("Pause") : Strings.tr("Start"); onClicked: focusTimer.toggle() }
                    Glass.SymbolButton { Layout.alignment: Qt.AlignCenter; systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 40; implicitHeight: 40; size: 23; glyph: "\ue044"; tip: Strings.tr("Skip"); onClicked: focusTimer.set(Rounds.next(focusTimer.round, Date.now(), false)) }
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: focusTimer.theme.colors.divider }
            Minutes { id: workRow; Layout.fillWidth: true; text: Strings.tr("Focus"); part: "work"; value.follower: pauseRow.value }
            Minutes { id: pauseRow; Layout.fillWidth: true; text: Strings.tr("Break"); value.follower: workRow.value; part: "pause"; step: 1 }
            // Each choice is heard once
            RowLayout {
                id: tune
                readonly property var names: Object.keys(Rounds.sounds)
                readonly property int at: names.indexOf(focusTimer.round.sound)
                Layout.fillWidth: true
                spacing: 4
                function choose(change) {
                    const name = names[(at+change+names.length) % names.length]
                    focusTimer.set(Rounds.change(focusTimer.round, { sound: name }))
                    focusTimer.ring(name, 1)
                }
                Glass.PanelText { theme: focusTimer.theme; Layout.rightMargin: 4; text: Strings.tr("Sound") }
                // Beside the name, so the arrows stand under the buttons of the rows above
                Glass.SymbolButton { systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 28; implicitHeight: 28; size: 16; quiet: false; enabled: focusTimer.round.sound !== ""; glyph: focusTimer.ringing ? "\ue047" : "\ue037"; tip: focusTimer.ringing ? Strings.tr("Stop") : Strings.tr("Play"); onClicked: focusTimer.ringing ? focusTimer.hush() : focusTimer.ring(focusTimer.round.sound, 1) }
                Item { Layout.fillWidth: true }
                Glass.SymbolButton { systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 28; implicitHeight: 28; size: 16; quiet: false; glyph: "\ue5cb"; tip: Strings.tr("Previous"); onClicked: tune.choose(-1) }
                Glass.PanelText { theme: focusTimer.theme; Layout.preferredWidth: focusTimer.column; horizontalAlignment: Text.AlignHCenter; text: focusTimer.round.sound ? Strings.tr("Melody %1").arg(tune.at+1) : Strings.tr("Silent") }
                Glass.SymbolButton { systemReducedMotion: focusTimer.reducedMotion; implicitWidth: 28; implicitHeight: 28; size: 16; quiet: false; glyph: "\ue5cc"; tip: Strings.tr("Next"); onClicked: tune.choose(1) }
            }
            Glass.PanelText {
                theme: focusTimer.theme
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                rank: 2; size: 12
                readonly property var editor: big.typing ? big : workRow.value.typing ? workRow.value : pauseRow.value.typing ? pauseRow.value : null
                color: editor?.invalid ? "#ffb6b0" : focusTimer.theme.colors.textSecondary
                text: !editor ? focusTimer.summary : editor.invalid
                    ? Strings.tr("Enter 0:01 to %1").arg(Rounds.clock(Rounds.limits[editor.part][1]))
                    : (editor !== big && focusTimer.active ? Strings.tr("Next round") + " · " : "") + focusTimer.lengthText(editor.typed)
            }
        }
    }
}
