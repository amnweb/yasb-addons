pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass
import "Controls.js" as Controls

Item {
    id: root
    required property BarBase bar
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property string edge: bar.edge
    readonly property var net: network.primary
    property string subPage: ""
    property string transitionPage: "bluetooth"
    readonly property bool bluetoothPage: subPage === "bluetooth"
    readonly property bool wifiPage: subPage === "wifi"
    readonly property bool addPage: subPage === "add"
    property bool editing: false
    function showSubPage(name) { transitionPage = name; subPage = name }

    property string pairingAddress: ""
    property string pairingMessage: ""
    readonly property string pairingScript: decodeURIComponent(Qt.resolvedUrl("pair-device.ps1").toString().replace(/^file:\/\/\//,""))
    function pairDevice(address) {
        if (pairing.running || pairingAddress !== "") return
        if (!/^[0-9a-fA-F:-]{12,17}$/.test(address)) {
            pairingMessage = Strings.tr("Cannot read the device address. Try Windows settings.")
            return
        }
        pairingAddress = address
        pairingMessage = Strings.tr("Waiting for Windows pairing confirmation…")
        pairing.run()
    }
    Process {
        id: pairing
        command: [Environment.value("SystemRoot") + "/System32/WindowsPowerShell/v1.0/powershell.exe","-NoProfile","-NonInteractive","-WindowStyle","Hidden","-ExecutionPolicy","Bypass","-File",root.pairingScript,"-Address",root.pairingAddress]
        shell: false
        interval: 0
        timeout: 80000
        format: "json"
        encoding: "utf-8"
        onFinished: code => {
            const result = pairing.data
            root.pairingMessage = result && result.ok ? Strings.tr("Device paired. Turn it on to connect.") :
                Strings.tr("Pairing did not finish (%1). Try again or use Windows settings.").arg(result?.status || "Windows")
            root.pairingAddress = ""
            if (panel.visible && bt.radioOn) bt.scan()
        }
        onFailed: error => {
            root.pairingAddress = ""
            root.pairingMessage = Strings.tr("Pairing did not finish. Try again or use Windows settings.")
        }
    }
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready
    readonly property bool focusMode: dnd.status === "priority" || dnd.status === "alarms"
    implicitWidth: 26
    implicitHeight: 26
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("Control Center")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    function openSetting(url) {
        Qt.openUrlExternally(url)
        panel.close()
    }
    // The one of the bar, or one of its own where config.yaml has none
    property var ownPower: null
    function openPower() {
        panel.close()
        let menu = bar.widgetItem?.("PowerMenu") ?? ownPower
        if (!menu) {
            const made = Qt.createComponent(Qt.resolvedUrl("../PowerMenu/PowerMenu.qml"))
            if (made.status !== Component.Ready) { console.warn(made.errorString()); return }
            menu = ownPower = made.createObject(root, { bar: root.bar, visible: false })
        }
        menu.open()
    }
    function togglePopup() {
        if (panel.visible) {
            panel.close()
        } else {
            root.subPage = ""
            root.editing = false
            tick.now = Date.now()
            findWidgets()
            panel.place(root, root.edge, theme.popup.gap, "right")
            panel.open()
        }
    }

    AudioOutput { id: audio }
    WindowsTheme { id: windowsAppearance }
    DisplayBrightness {
        id: brightness
        window: root.Window.window
        // Read when the panel opens. In seconds, and for the whole of YASB: the first one that asks sets it
        pollInterval: 86400
    }
    DoNotDisturb { id: dnd }
    BluetoothMonitor { id: bt; watching: panel.visible && root.bluetoothPage }
    NetworkConnections { id: network; signalInterval: panel.visible ? 5000 : root.bar.asleep ? 3600000 : 30000 }
    WifiNetworks { id: wifiService; watching: panel.visible && !panel.closing && root.wifiPage }
    // Use YASB's native Windows media-session provider; no separate player polling script.
    readonly property var player: root.bar.mediaSession
    // It also turns while only the media control here shows it
    property var record: null
    Binding { target: root.record; when: root.record !== null; property: "watched"; value: panel.visible && root.subPage === "" && root.saved.some(entry => /^media:[3-6]x[23]/.test(entry)) }
    AudioInput { id: microphone }
    PowerSession { id: session }
    BatteryMonitor { id: battery }
    DataFolder { id: data }

    // Devices that come and go, and a microphone that is turned off, are told in the middle of the bar. What is there
    // when the bar starts is no news.
    property var known: null
    readonly property double startedAt: Date.now()
    readonly property string heads: "headphone|headset|kulakl|kopfh|casque|écouteur|auricular|buds|airpods"
    function deviceGlyph(name, kind) {
        return kind === "mouse" ? "\ue323" : kind === "keyboard" ? "\ue312" : new RegExp(heads, "i").test(`${name} ${kind}`) ? "\uf01f" : "\ue1a8"
    }
    function tellDevices() {
        const now = Array.from(bt.connected).map(device => typeof device === "string" ? { name: device, kind: "" } : { name: device.name ?? "", kind: device.kind ?? "" })
        const before = known
        known = now
        if (!before || Date.now()-startedAt < 8000) return
        const came = now.find(device => !before.some(other => other.name === device.name)), gone = before.find(device => !now.some(other => other.name === device.name))
        const device = came ?? gone
        if (device?.name) bar.announce?.({ kind: "device", group: "devices", glyph: deviceGlyph(device.name, device.kind), ink: came ? "#8fc4ff" : undefined, title: device.name, text: came ? Strings.tr("Connected") : Strings.tr("Disconnected"), seconds: 3 })
    }
    Connections { target: bt; function onConnectedChanged() { root.tellDevices() } }
    Connections {
        target: microphone
        function onMutedChanged() {
            if (!microphone.available || panel.visible || Date.now()-root.startedAt < 8000) return
            root.bar.announce?.({ kind: "microphone", group: "microphone", glyph: microphone.muted ? "\ue02b" : "\ue31d", ink: microphone.muted ? "#ff8f87" : "#7fd6a8", title: microphone.muted ? Strings.tr("Microphone off") : Strings.tr("Microphone on"), seconds: 2 })
        }
    }
    readonly property bool plugged: battery.available && battery.data.pluggedIn === true
    onPluggedChanged: if (battery.available && Date.now()-startedAt > 8000) bar.announce?.({ kind: "power", group: "devices", glyph: plugged ? "\uea0b" : "\ue1a4", ink: plugged ? "#7fd6a8" : undefined, title: Strings.tr("%1%").arg(Math.round(battery.data.percent)), text: plugged ? Strings.tr("Charging") : Strings.tr("On battery"), level: battery.data.percent, seconds: 3 })

    // What the panel shows, in order, kept with the bar's settings and so the same on every screen
    readonly property var chosen: bar.prefs?.controls ?? Controls.standard
    // A new bar has an arrangement that follows the PC. A screen or an adapter that was there once counts as there,
    // so nothing moves when it sleeps.
    property bool brightnessSeen: false
    property bool bluetoothSeen: false
    readonly property bool dimmable: brightness.available
    onDimmableChanged: if (dimmable) brightnessSeen = true
    readonly property bool bluetoothHere: bt.radioOn || bar.bluetoothHere !== false
    onBluetoothHereChanged: if (bt.radioOn) bluetoothSeen = true
    readonly property bool bluetoothKnown: bluetoothHere || bluetoothSeen
    function started(name) { return Controls.started(name, { bluetooth: bluetoothKnown, brightness: dimmable || brightnessSeen, battery: battery.available }) }
    readonly property bool bluetoothLeftOut: !bluetoothKnown && !Controls.startOf(chosen) && chosen.some(entry => /^bluetooth:/.test(entry))
    // A Bluetooth control that was saved stays in the settings, and shows once the PC has Bluetooth
    readonly property var saved: Controls.startOf(chosen) ? Controls.write(started(Controls.startOf(chosen)))
        : !bluetoothLeftOut ? chosen : Controls.write(Controls.leftOut(Controls.read(chosen), "bluetooth"))
    readonly property var shownItems: Controls.read(saved)
    function has(name) { return Controls.indexOf(shownItems, name) >= 0 }
    // The free place a new control was asked for, or null
    property var targetGap: null
    // What was saved for a panel that left one out, so that undoing a change brings all of it back
    property var savedFor: ({})
    function keepControls(list) {
        if (!bluetoothLeftOut) { bar.setPref("controls", list); return }
        savedFor[saved.join()] = chosen
        bar.setPref("controls", savedFor[list.join()] ?? Controls.write(Controls.putBack(Controls.read(chosen), "bluetooth", shownItems, Controls.read(list))))
    }
    function addControl(name) {
        controlGrid.keep(Controls.added(shownItems, name, targetGap))
        targetGap = null
        subPage = ""
        // Shown with its sizes, and scrolled to once the page has gone
        controlGrid.picked = name
        arrival.restart()
    }
    Timer { id: arrival; interval: root.reducedMotion ? 30 : 330; onTriggered: if (root.editing && controlGrid.picked) viewport.reveal(controlGrid.slotOf(controlGrid.picked)) }

    // Windows' power mode has a value for the mains and one for the battery
    readonly property string powerSource: battery.available && !battery.data.pluggedIn && !battery.data.charging ? "dc" : "ac"
    readonly property string powerMode: powerSource === "dc" ? PowerModes.dcModeId : PowerModes.acModeId
    readonly property var powerNames: ({ efficiency: Strings.tr("Efficiency"), balanced: Strings.tr("Balanced"), performance: Strings.tr("Performance") })
    function nextPowerMode() {
        const modes = PowerModes.modes
        if (modes.length === 0) return
        const at = modes.findIndex(mode => mode.id === powerMode)
        PowerModes.setMode(modes[(at+1) % modes.length].id, powerSource)
    }

    // Windows has no call for its own airplane mode. This turns the two radios off and later turns the same ones on.
    // YASB follows Wi-Fi only while its page is open, so this keeps what was last heard of it: from the bar's watcher, from
    // that page, from a connection, and from what was switched here. -1 without an adapter, 0 off, 1 on, undefined if unknown.
    property var wifiRadio: bar.wifiRadio
    readonly property bool wifiOn: wifiRadio === 1
    readonly property bool wifiHere: wifiRadio >= 0
    readonly property bool wifiJoined: net.kind === "wifi"
    onWifiJoinedChanged: if (wifiJoined) wifiRadio = 1
    readonly property var wifiTold: bar.wifiRadio
    onWifiToldChanged: if (wifiTold !== undefined) wifiRadio = wifiTold
    Connections {
        target: wifiService
        function onStateChanged() {
            if (wifiChecked.running && wifiService.error === "radioDenied") { wifiChecked.stop(); root.wifiRadio = root.wifiBefore }
            else if (wifiService.watching && wifiService.available) root.wifiRadio = wifiService.enabled ? 1 : 0
        }
    }
    property var wifiBefore
    // Windows does not say so if it did not do it. By then the watcher has looked again.
    Timer { id: wifiChecked; interval: 7000; onTriggered: if (root.wifiTold !== undefined) root.wifiRadio = root.wifiTold }
    function switchWifi(on) {
        if (!wifiChecked.running) wifiBefore = wifiRadio
        wifiRadio = on ? 1 : 0
        wifiChecked.restart()
        wifiService.setEnabled(on)
    }
    readonly property bool airplane: radiosBefore.value !== null && !bt.radioOn && !wifiOn
    Glass.SavedData {
        id: radiosBefore
        path: data.file("radios.json")
        clean: value => value && typeof value === "object" ? { bluetooth: value.bluetooth === true, wifi: value.wifi === true } : null
    }
    function toggleAirplane() {
        if (airplane) {
            const before = radiosBefore.value
            radiosBefore.set(null)
            if (before.bluetooth || !before.wifi) bt.setRadio(true)
            if (wifiRadio !== -1 && (before.wifi || !before.bluetooth)) switchWifi(true)
            return
        }
        // Without a watcher it may be on without a connection: it is turned off, and on again later
        const on = wifiOn || wifiRadio === undefined
        radiosBefore.set({ bluetooth: bt.radioOn, wifi: on })
        if (bt.radioOn) bt.setRadio(false)
        if (on) switchWifi(false)
    }

    // Turning Bluetooth off would take a connected mouse or keyboard with it, so then it asks for a second tap
    property bool bluetoothAsked: false
    Timer { id: askedLong; interval: 4000; onTriggered: root.bluetoothAsked = false }
    function switchBluetooth() {
        const needed = bt.radioOn && Array.from(bt.connected).some(device => device.kind === "mouse" || device.kind === "keyboard")
        if (needed && !bluetoothAsked) { bluetoothAsked = true; askedLong.restart(); return }
        bluetoothAsked = false
        bt.setRadio(!bt.radioOn)
    }

    readonly property string powershell: Environment.value("SystemRoot") + "/System32/WindowsPowerShell/v1.0/powershell.exe"
    function script(name) { return decodeURIComponent(Qt.resolvedUrl(name).toString().replace(/^file:\/\/\//, "")) }

    // A recording runs on while the panel is closed
    readonly property string recordings: data.file("recordings")
    readonly property string recordingStop: data.file("stop-recording")
    // Written once there is something in the folder
    readonly property string lastRecording: data.file("last-recording.txt")
    property string recordingState: ""
    property double recordingSince: 0
    readonly property bool recording: recorder.running && recordingState === "recording"
    function toggleRecording() {
        if (recorder.running) {
            if (recordingState === "recording") { recordingState = "saving"; FileStore.write(recordingStop, "stop") }
            return
        }
        recordingState = "starting"
        recorder.run()
    }
    Process {
        id: recorder
        command: [root.powershell, "-NoLogo", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass",
            "-File", root.script("record.ps1"), "-Folder", root.recordings, "-StopFile", root.recordingStop]
        shell: false
        interval: 0
        timeout: 0
        format: "jsonLines"
        encoding: "utf-8"
        onReceived: value => {
            if (!value) return
            if (value.status === "recording") { root.recordingSince = Date.now(); tick.now = Date.now() }
            if (value.status === "saved") {
                FileStore.write(root.lastRecording, String(value.file))
                Notifier.toast(Strings.tr("Recording saved"), String(value.file).split(/[\\/]/).pop())
            }
            root.recordingState = value.status
        }
        onFinished: code => { if (root.recordingState !== "saved") root.recordingState = "failed" }
        onFailed: error => root.recordingState = "failed"
    }
    Timer {
        id: tick
        property double now: Date.now()
        interval: root.recording ? 1000 : 20000
        repeat: true
        running: panel.visible
        onTriggered: tick.now = Date.now()
    }
    function elapsed(ms) {
        const all = Math.max(0, Math.floor(ms/1000)), hours = Math.floor(all/3600)
        const two = value => String(value).padStart(2, "0")
        return (hours > 0 ? hours + ":" + two(Math.floor(all/60)%60) : Math.floor(all/60)) + ":" + two(all%60)
    }

    // Read from files on this PC while the panel is open and shows them
    readonly property bool usageWanted: panel.visible && (has("chatgpt") || has("claude") || addPage)
    property var usage: ({})
    onUsageWantedChanged: if (usageWanted && !usageReader.running) usageReader.run()
    Process {
        id: usageReader
        command: [root.powershell, "-NoLogo", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass",
            "-File", root.script("usage.ps1")].concat(root.has("chatgpt") || root.addPage ? ["-ChatGpt"] : [], root.has("claude") || root.addPage ? ["-Claude", "-Cache", data.file("claude-days.json")] : [])
        shell: false
        interval: 0
        timeout: 30000
        format: "json"
        encoding: "utf-8"
        onFinished: code => { if (usageReader.data) root.usage = Object.assign({}, root.usage, usageReader.data.chatgpt ? { chatgpt: usageReader.data.chatgpt } : {}, usageReader.data.claude ? { claude: usageReader.data.claude } : {}, { read: true }) }
    }
    Timer { interval: 90000; repeat: true; running: root.usageWanted; onTriggered: if (!usageReader.running) usageReader.run() }
    // A window that has started anew since the file was written is unused
    readonly property var gptWindows: windowsOf(usage.chatgpt?.windows)
    readonly property var claudeWindows: windowsOf(claudeKept.value?.limits)
    function windowsOf(limits) { return (limits ?? []).map(limit => {
        const over = limit.resets > 0 && limit.resets*1000 <= tick.now
        return {
            title: limit.minutes >= 1440 ? limit.minutes === 10080 ? Strings.tr("Week") : Strings.tr("%1 days").arg(Math.round(limit.minutes/1440)) : Strings.tr("%1 hours").arg(Math.round(limit.minutes/60)),
            share: over ? 1 : Math.max(0, Math.min(1, 1-limit.used/100)),
            resets: over || !limit.resets ? 0 : limit.resets*1000,
            resetTime: over || !limit.resets ? "" : root.dayTime(limit.resets*1000),
            resetText: over || !limit.resets ? "" : Strings.tr("Renews %1").arg(root.dayTime(limit.resets*1000))
        }
    }) }
    // The one that runs out first is the one that counts
    function tightest(windows) { return windows.reduce((tight, limit) => !tight || limit.share < tight.share ? limit : tight, null) }
    readonly property var gptTight: tightest(gptWindows)
    readonly property var claudeTight: tightest(claudeWindows)

    // Claude Code on this PC is asked for the plan's limits, at most every three minutes and only while the panel shows them
    property string claudeState: ""
    Glass.SavedData {
        id: claudeKept
        path: data.file("claude-limits.json")
        clean: value => value && Array.isArray(value.limits) ? { at: Number(value.at) || 0, limits: value.limits.filter(limit => limit && isFinite(limit.used)).map(limit => ({ used: Number(limit.used), minutes: Number(limit.minutes) || 0, resets: Number(limit.resets) || 0 })) } : null
    }
    readonly property var limitsCommand: [root.powershell, "-NoLogo", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", root.script("claude-limits.ps1")]
    readonly property bool limitsWanted: panel.visible && has("claude")
    function readLimits() {
        const wait = claudeState === "signedout" ? 10000 : 180000
        if (limitsWanted && !limitsReader.running && Date.now()-limitsReader.asked > wait) { limitsReader.asked = Date.now(); limitsReader.run() }
    }
    onLimitsWantedChanged: readLimits()
    Timer { interval: 15000; repeat: true; running: root.limitsWanted; onTriggered: root.readLimits() }
    Process {
        id: limitsReader
        property double asked: 0
        command: root.limitsCommand
        shell: false
        interval: 0
        timeout: 45000
        format: "json"
        encoding: "utf-8"
        onFinished: code => {
            const read = limitsReader.data
            if (!read) return
            root.claudeState = read.state
            // What a script hands over is a list of Qt, which is no array to JavaScript
            if (read.state === "ok") claudeKept.set(JSON.parse(JSON.stringify({ at: read.at, limits: Array.from(read.limits) })))
            // Numbers of an account that is no longer signed in are not shown
            else if (read.state === "signedout" && claudeKept.value !== null) claudeKept.set(null)
        }
    }
    Process {
        id: claudeSignIn
        command: root.limitsCommand.concat(["-SignIn"])
        shell: false
        interval: 0
        timeout: 20000
    }
    function connectClaude() {
        if (claudeState === "missing") { openSetting("https://code.claude.com/docs/en/setup"); return }
        limitsReader.asked = 0
        claudeSignIn.run()
        panel.close()
    }
    function untilText(at) {
        const minutes = Math.max(1, Math.round((at-tick.now)/60000))
        return minutes >= 1440 ? Strings.tr("%1 d").arg(Math.round(minutes/1440)) : minutes >= 60 ? Strings.tr("%1 h").arg(Math.round(minutes/60)) : Strings.tr("%1 min").arg(minutes)
    }
    // The time today, the day and the time later
    function dayTime(at) {
        const day = new Date(at), time = Qt.formatTime(day, bar.prefs?.clock12 ? "h:mm AP" : "HH:mm")
        return day.toDateString() === new Date(tick.now).toDateString() ? time : Qt.locale().dayName(day.getDay(), Locale.ShortFormat) + " " + time
    }
    function compact(count) {
        return count >= 1e6 ? (count/1e6).toLocaleString(Qt.locale(), "f", 1) + "M" : count >= 1e3 ? Math.round(count/1e3) + "K" : String(count)
    }

    readonly property var sources: ({
        network: networkSource, bluetooth: bluetoothSource, airplane: airplaneSource, focus: focusSource, appearance: appearanceSource,
        volume: volumeSource, brightness: brightnessSource, media: mediaSource, power: powerSource_, saver: saverSource, microphone: microphoneSource,
        record: recordSource, chatgpt: chatgptSource, claude: claudeSource, screenshot: screenshotSource, calculator: calculatorSource, lock: lockSource,
        output: outputSource, timer: timerSource, weather: weatherSource, cpu: cpuSource, memory: memorySource, gpu: gpuSource, disk: diskSource,
        battery: batterySource, traffic: trafficSource, wallpaper: wallpaperSource, notes: notesSource, bin: binSource, files: filesSource, camera: cameraSource
    })
    ControlSource {
        id: networkSource
        name: "network"
        title: root.net.kind === "wifi" || root.net.kind === "none" && root.wifiHere ? Strings.tr("Wi-Fi") : root.net.kind === "ethernet" ? "Ethernet" : Strings.tr("Network")
        glyph: root.net.kind === "ethernet" ? "\ueb2f" : "\ue63e"
        detail: root.net.kind === "none" ? root.wifiRadio === 0 ? Strings.tr("Off") : Strings.tr("Not connected") : root.net.kind === "wifi" && root.net.ssid ? root.net.ssid
            : root.net.connectivity === "internet" ? Strings.tr("Connected") : root.net.connectivity === "constrained" ? Strings.tr("Sign in") : root.net.connectivity === "local" ? Strings.tr("Local only") : Strings.tr("Not connected")
        on: root.net.kind !== "none"
        navigation: true
        // A cable has nothing to switch
        switchable: root.wifiHere && root.net.kind !== "ethernet"
        switchTitle: root.wifiOn ? Strings.tr("Turn Wi-Fi off") : Strings.tr("Turn Wi-Fi on")
        onSwitched: root.switchWifi(!root.wifiOn)
        onActivated: root.showSubPage("wifi")
    }
    ControlSource {
        id: bluetoothSource
        name: "bluetooth"
        offered: root.bluetoothKnown
        title: "Bluetooth"
        glyph: bt.radioOn ? "\ue1a7" : "\ue1a9"
        detail: root.bluetoothAsked ? Strings.tr("Tap again to turn off") : !bt.radioOn ? Strings.tr("Off") : bt.connected.length > 0 ? Strings.tr("%1 connected").arg(bt.connected.length) : Strings.tr("Devices")
        on: bt.radioOn
        navigation: true
        switchable: true
        switchTitle: root.bluetoothAsked ? Strings.tr("A mouse or keyboard uses it. Tap again to turn it off.") : bt.radioOn ? Strings.tr("Turn Bluetooth off") : Strings.tr("Turn Bluetooth on")
        onSwitched: root.switchBluetooth()
        onActivated: root.showSubPage("bluetooth")
    }
    ControlSource {
        id: airplaneSource
        name: "airplane"
        offered: root.bluetoothKnown || root.wifiRadio !== -1
        title: Strings.tr("Airplane mode")
        glyph: "\ue53d"
        detail: root.airplane ? Strings.tr("Wireless is off") : Strings.tr("Off")
        on: root.airplane
        onActivated: root.toggleAirplane()
    }
    ControlSource {
        id: focusSource
        name: "focus"
        title: Strings.tr("Do not disturb")
        glyph: "\uf08f"
        detail: !dnd.available ? Strings.tr("Unavailable") : root.focusMode ? Strings.tr("On") : Strings.tr("Off")
        on: root.focusMode
        enabled: dnd.available
        onActivated: dnd.toggle("priority")
    }
    ControlSource {
        id: appearanceSource
        name: "appearance"
        title: Strings.tr("Appearance")
        glyph: windowsAppearance.dark ? "\ue51c" : "\ue518"
        detail: windowsAppearance.dark ? Strings.tr("Dark mode") : Strings.tr("Light mode")
        on: windowsAppearance.dark
        onActivated: if (panel.visible && !panel.closing) windowsAppearance.toggle()
    }
    ControlSource {
        id: volumeSource
        name: "volume"
        kind: "level"
        title: Strings.tr("Volume")
        glyph: audio.muted || audio.volume === 0 ? "\ue04f" : audio.volume < 50 ? "\ue04d" : "\ue050"
        detail: audio.muted ? Strings.tr("Muted") : Strings.tr("%1%").arg(audio.volume)
        amount: audio.volume
        enabled: audio.available
        on: !audio.muted && audio.volume > 0
        // Its icon mutes
        switchable: true
        switchTitle: audio.muted ? Strings.tr("Unmute") : Strings.tr("Mute")
        onSwitched: audio.toggleMute()
        onLevelMoved: value => audio.setVolume(value)
    }
    ControlSource {
        id: brightnessSource
        name: "brightness"
        kind: "level"
        title: Strings.tr("Brightness")
        glyph: "\ue518"
        detail: Strings.tr("%1%").arg(brightness.brightness)
        amount: brightness.brightness
        enabled: brightness.available
        onLevelMoved: value => brightness.setBrightness(value)
    }
    ControlSource { id: mediaSource; name: "media"; kind: "media"; title: Strings.tr("Media"); glyph: "\ue405"; detail: player.available ? player.trackTitle : "" }
    ControlSource {
        id: powerSource_
        name: "power"
        title: Strings.tr("Power mode")
        glyph: root.powerMode === "efficiency" ? "\uea35" : root.powerMode === "performance" ? "\ue9e4" : "\ueaf6"
        detail: PowerModes.supported ? root.powerNames[root.powerMode] ?? "" : Strings.tr("Unavailable")
        caption: detail
        on: root.powerMode === "performance"
        enabled: PowerModes.supported && !PowerModes.loading
        onActivated: root.nextPowerMode()
    }
    ControlSource {
        id: saverSource
        name: "saver"
        title: Strings.tr("Energy saver")
        glyph: "\uec1a"
        detail: EnergySaver.active ? Strings.tr("On") : Strings.tr("Off")
        on: EnergySaver.active
        onActivated: EnergySaver.setActive(!EnergySaver.active)
    }
    ControlSource {
        id: microphoneSource
        name: "microphone"
        title: Strings.tr("Microphone")
        glyph: microphone.muted ? "\ue02b" : "\ue31d"
        detail: !microphone.available ? Strings.tr("Unavailable") : microphone.muted ? Strings.tr("Muted") : Strings.tr("On")
        on: microphone.available && !microphone.muted
        enabled: microphone.available
        onActivated: microphone.toggleMute()
    }
    ControlSource {
        id: recordSource
        name: "record"
        title: Strings.tr("Voice recording")
        glyph: root.recording ? "\uef71" : "\ue1b8"
        detail: root.recording ? root.elapsed(tick.now-root.recordingSince) : recorder.running ? Strings.tr("Wait…")
            : root.recordingState === "failed" ? Strings.tr("Did not work") : root.recordingState === "saved" ? Strings.tr("Saved") : Strings.tr("Tap to record")
        caption: root.recording ? detail : ""
        on: root.recording
        enabled: microphone.available
        extraGlyph: root.recordingState === "saved" || FileStore.exists(root.lastRecording) ? "\ue2c8" : ""
        extraTitle: Strings.tr("Open recordings")
        onActivated: root.toggleRecording()
        onExtra: root.openSetting("file:///" + root.recordings)
    }
    ControlSource {
        id: chatgptSource
        name: "chatgpt"
        kind: "meter"
        brand: "chatgpt"
        title: "ChatGPT"
        glyph: "\uf06c"
        share: root.gptTight?.share ?? -1
        windows: root.gptWindows
        figure: root.gptTight ? Strings.tr("%1%").arg(Math.round(share*100)) : ""
        figureCaption: root.gptTight ? Strings.tr("left of %1").arg(root.gptTight.title) : ""
        note: root.usage.chatgpt ? Strings.tr("From Codex, %1").arg(root.dayTime(root.usage.chatgpt.at*1000)) : ""
        detail: root.gptTight ? Strings.tr("%1% left").arg(Math.round(share*100)) + (root.gptTight.resets ? " · " + root.untilText(root.gptTight.resets) : "")
            : root.usage.read ? Strings.tr("Needs Codex") : Strings.tr("Wait…")
        onActivated: root.openSetting("https://chatgpt.com/codex/settings/usage")
    }
    ControlSource {
        id: claudeSource
        name: "claude"
        kind: "meter"
        brand: "claude"
        title: "Claude"
        glyph: "\uf525"
        days: (root.usage.claude?.days ?? []).map(day => ({ tokens: day.tokens, letter: Qt.locale().dayName(day.weekday, Locale.NarrowFormat) }))
        readonly property string today: root.usage.claude ? Strings.tr("%1 tokens today").arg(root.compact(root.usage.claude.tokens)) : ""
        share: root.claudeTight?.share ?? -1
        windows: root.claudeWindows
        figure: root.claudeTight ? Strings.tr("%1%").arg(Math.round(share*100)) : root.usage.claude ? root.compact(root.usage.claude.tokens) : ""
        figureCaption: root.claudeTight ? Strings.tr("left of %1").arg(root.claudeTight.title) : Strings.tr("tokens today")
        note: root.claudeTight ? today : root.usage.claude ? Strings.tr("%1 in the last 5 hours").arg(root.compact(root.usage.claude.hours)) : ""
        detail: root.claudeTight ? Strings.tr("%1% left").arg(Math.round(share*100)) + (root.claudeTight.resets ? " · " + root.untilText(root.claudeTight.resets) : "")
            : today !== "" ? today : root.usage.read ? Strings.tr("No Claude Code") : Strings.tr("Wait…")
        offer: root.claudeTight || (root.claudeState !== "signedout" && root.claudeState !== "missing") ? "" : Strings.tr("Show what is left")
        onOfferTaken: root.connectClaude()
        onActivated: root.openSetting("https://claude.ai/settings/usage")
    }
    ControlSource { id: screenshotSource; name: "screenshot"; action: true; title: Strings.tr("Screenshot"); glyph: "\uf7d2"; glyphShift: -1; onActivated: root.openSetting("ms-screenclip:") }
    ControlSource { id: calculatorSource; name: "calculator"; action: true; title: Strings.tr("Calculator"); glyph: "\uea5f"; onActivated: root.openSetting("calculator:") }
    ControlSource { id: lockSource; name: "lock"; action: true; title: Strings.tr("Lock"); glyph: "\ue899"; onActivated: { panel.close(); session.run("lock") } }

    // What the gauges show. They are read only while the panel shows them, and what was read last stays until then.
    readonly property bool reading: panel.visible && !panel.closing
    property var cpuData: null
    property var memoryData: null
    property var gpuData: null
    property var diskData: null
    property var trafficData: null
    Loader {
        active: root.reading && root.has("cpu")
        sourceComponent: CpuMonitor {
            id: cpuMonitor
            updateInterval: 2000
            // The very first sample has nothing to compare with and says that all is in use
            function take() { const now = cpuMonitor.data; if (now.freq.current > 0 && (root.cpuData || now.percent.total < 100)) root.cpuData = now }
            onDataChanged: take()
            Component.onCompleted: take()
        }
    }
    Loader {
        active: root.reading && root.has("memory")
        sourceComponent: MemoryMonitor {
            id: memoryMonitor
            updateInterval: 5000
            function take() { if (memoryMonitor.data.virtual.total > 0) root.memoryData = memoryMonitor.data }
            onDataChanged: take()
            Component.onCompleted: take()
        }
    }
    Loader {
        active: root.reading && root.has("gpu")
        sourceComponent: GpuMonitor {
            id: gpuMonitor
            updateInterval: 2000
            function take() { if (gpuMonitor.available) root.gpuData = gpuMonitor.data }
            onDataChanged: take()
            Component.onCompleted: take()
        }
    }
    Loader {
        active: root.reading && root.has("disk")
        sourceComponent: DiskMonitor {
            updateInterval: 10000
            // The drive Windows is on
            function take() { const drive = Array.from(drives).find(drive => drive.letter === Environment.value("SystemDrive").charAt(0).toUpperCase()); if (drive?.total > 0) root.diskData = drive }
            onDrivesChanged: take()
            Component.onCompleted: take()
        }
    }
    Loader {
        active: root.reading && root.has("traffic")
        sourceComponent: NetworkTrafficMonitor {
            id: networkTrafficMonitor
            updateInterval: 2000
            function take() { if (networkTrafficMonitor.data.available) root.trafficData = networkTrafficMonitor.data }
            onDataChanged: take()
            Component.onCompleted: take()
        }
    }
    Loader { id: binReader; active: root.reading && root.has("bin"); sourceComponent: RecycleBin {} }

    // Widgets of this bar that have what a control shows. They run on while they are hidden.
    property var weatherWidget: null
    property var timerWidget: null
    property var notesWidget: null
    property var wallpaperWidget: null
    function findWidgets() {
        const find = name => bar.widgetItem?.(name) ?? null
        weatherWidget = find("Weather"); timerWidget = find("Focus"); notesWidget = find("Notes"); wallpaperWidget = find("Wallpapers"); record = find("Media")
    }
    function openWidget(widget) {
        if (!widget) return
        panel.close()
        widget.openPanel(widget.visible ? widget : root)
    }
    function decimal(value) { return Number(value).toLocaleString(Qt.locale(), "f", value < 10 ? 1 : 0) }
    function gigabytes(bytes) { return decimal(bytes/1073741824) }
    function speed(bytes) { return bytes < 1048576 ? Strings.tr("%1 KB/s").arg(Math.round(bytes/1024)) : Strings.tr("%1 MB/s").arg(decimal(bytes/1048576)) }
    function percent(share) { return share < 0 ? "–" : Strings.tr("%1%").arg(Math.round(share*100)) }
    function full(share, high, end) { return share >= end ? 2 : share >= high ? 1 : 0 }
    function openTaskManager() { openSetting("file:///" + Environment.value("SystemRoot") + "/System32/Taskmgr.exe") }

    ControlSource {
        id: outputSource
        name: "output"
        title: Strings.tr("Audio output")
        glyph: /headphone|headset|kulakl|kopfh|casque|écouteur|auricular|buds|airpods/i.test(audio.deviceName) ? "\uf01f" : "\ue32d"
        detail: audio.available ? audio.deviceName : Strings.tr("No audio device")
        enabled: audio.available
        navigation: true
        onActivated: root.showSubPage("output")
    }
    ControlSource {
        id: timerSource
        name: "timer"
        kind: "gauge"
        readonly property var focus: root.timerWidget
        title: Strings.tr("Focus clock")
        glyph: focus?.running ? "\ue034" : "\ue425"
        offered: focus !== null
        enabled: focus !== null
        on: focus?.running === true
        share: focus ? focus.amount : -1
        figure: focus?.clockText ?? ""
        caption: focus?.phaseText ?? ""
        detail: !focus ? Strings.tr("Unavailable") : focus.round.phase === "work" ? focus.clockText : focus.clockText + " · " + focus.phaseText
        navigation: true
        switchable: true
        switchTitle: on ? Strings.tr("Pause") : Strings.tr("Start")
        onSwitched: focus.toggle()
        onActivated: root.openWidget(focus)
    }
    ControlSource {
        id: weatherSource
        name: "weather"
        kind: "gauge"
        readonly property var widget: root.weatherWidget
        readonly property bool ready: widget?.service.ready === true
        title: ready ? widget.skyName(widget.service.current.weatherCode) || Strings.tr("Weather") : Strings.tr("Weather")
        glyph: "\ue2bd"
        offered: widget !== null
        enabled: widget !== null
        picture: ready ? widget.look : ""
        figure: ready ? widget.whole(widget.service.current.temperature) : ""
        caption: ready ? widget.service.location.name ?? "" : ""
        detail: ready ? caption : widget && !widget.service.hasLocation ? Strings.tr("Choose a place") : Strings.tr("Wait…")
        onActivated: root.openWidget(widget)
    }
    ControlSource {
        id: cpuSource
        name: "cpu"
        kind: "gauge"
        title: Strings.tr("Processor")
        glyph: "\ue322"
        share: root.cpuData ? root.cpuData.percent.total/100 : -1
        alarm: root.full(share, 0.85, 0.95)
        figure: root.percent(share)
        detail: root.cpuData ? Strings.tr("%1 GHz").arg(root.decimal(root.cpuData.freq.current/1000)) : ""
        onActivated: root.openTaskManager()
    }
    ControlSource {
        id: memorySource
        name: "memory"
        kind: "gauge"
        title: Strings.tr("RAM")
        glyph: "\ue30d"
        share: root.memoryData ? root.memoryData.virtual.percent/100 : -1
        alarm: root.full(share, 0.85, 0.95)
        figure: root.percent(share)
        detail: root.memoryData ? Strings.tr("%1 of %2 GB").arg(root.gigabytes(root.memoryData.virtual.used)).arg(root.gigabytes(root.memoryData.virtual.total)) : ""
        onActivated: root.openTaskManager()
    }
    ControlSource {
        id: gpuSource
        name: "gpu"
        kind: "gauge"
        title: Strings.tr("Graphics card")
        glyph: "\ue30c"
        share: root.gpuData ? root.gpuData.utilization/100 : -1
        figure: root.percent(share)
        detail: !root.gpuData ? "" : root.gpuData.temp > 0 ? root.gpuData.temp + " °C" : Strings.tr("%1 of %2 GB").arg(root.gigabytes(root.gpuData.mem_used)).arg(root.gigabytes(root.gpuData.mem_total))
        onActivated: root.openTaskManager()
    }
    ControlSource {
        id: diskSource
        name: "disk"
        kind: "gauge"
        title: Strings.tr("Disk")
        glyph: "\uf80e"
        share: root.diskData ? root.diskData.percent/100 : -1
        alarm: root.full(share, 0.9, 0.95)
        figure: root.percent(share)
        detail: root.diskData ? Strings.tr("%1 GB free").arg(root.gigabytes(root.diskData.free)) : ""
        onActivated: root.openSetting("ms-settings:storagesense")
    }
    ControlSource {
        id: batterySource
        name: "battery"
        kind: "gauge"
        title: Strings.tr("Battery")
        glyph: root.plugged ? "\uea0b" : "\ue1a4"
        offered: battery.available
        enabled: battery.available
        share: battery.available ? battery.data.percent/100 : -1
        alarm: root.plugged || share < 0 ? 0 : share <= 0.1 ? 2 : share <= 0.2 ? 1 : 0
        figure: root.percent(share)
        detail: !battery.available ? Strings.tr("Unavailable") : root.plugged ? Strings.tr("Charging") : Strings.tr("On battery")
        onActivated: root.openSetting("ms-settings:powersleep")
    }
    ControlSource {
        id: trafficSource
        name: "traffic"
        kind: "gauge"
        title: Strings.tr("Network speed")
        glyph: "\ue8d5"
        readonly property string down: root.trafficData ? root.speed(root.trafficData.downloadRate) : "–"
        readonly property string up: root.trafficData ? root.speed(root.trafficData.uploadRate) : "–"
        lines: [{ glyph: "\ue5db", text: down }, { glyph: "\ue5d8", text: up }]
        detail: "↓ " + down + "  ↑ " + up
        onActivated: root.openSetting("ms-settings:datausage")
    }
    ControlSource {
        id: wallpaperSource
        name: "wallpaper"
        action: true
        title: Strings.tr("Wallpaper")
        detail: Strings.tr("Random")
        glyph: "\ue3f4"
        offered: root.wallpaperWidget !== null
        enabled: root.wallpaperWidget !== null
        onActivated: root.wallpaperWidget.random()
    }
    ControlSource {
        id: notesSource
        name: "notes"
        title: front && text ? text.title(front.text) : Strings.tr("Quick note")
        glyph: "\ue745"
        kind: "note"
        // The one that is pinned to the front
        readonly property var front: root.notesWidget?.front ?? null
        readonly property var text: root.notesWidget?.writing ?? null
        caption: title
        sheet: front && text ? text.written(front.text).slice(0, 3) : []
        ink: front && text ? text.inks[front.ink] : "#ffffff"
        detail: front ? root.notesWidget.remaining(front.text) || root.notesWidget.when(front.at) : ""
        onTicked: line => root.notesWidget.tick(front.id, line)
        offered: root.notesWidget !== null
        enabled: root.notesWidget !== null
        onActivated: root.openWidget(root.notesWidget)
    }
    ControlSource {
        id: binSource
        name: "bin"
        action: true
        readonly property int count: binReader.item?.itemCount ?? 0
        title: Strings.tr("Recycle Bin")
        glyph: "\ue872"
        caption: count === 0 ? "" : detail
        detail: count === 0 ? Strings.tr("Empty") : count === 1 ? Strings.tr("1 item") : Strings.tr("%1 items").arg(count)
        onActivated: { binReader.item?.open(); panel.close() }
    }
    ControlSource {
        id: filesSource
        name: "files"
        action: true
        title: Strings.tr("Files")
        glyph: "\ue2c7"
        onActivated: root.openSetting("file:///" + Environment.value("USERPROFILE").replace(/\\/g, "/"))
    }
    ControlSource {
        id: cameraSource
        name: "camera"
        action: true
        title: Strings.tr("Camera")
        glyph: "\ue412"
        onActivated: root.openSetting("microsoft.windows.camera:")
    }

    Rectangle {
        anchors.centerIn: parent
        width: 27
        height: 27
        radius: 13.5
        color: panel.visible ? Qt.alpha("#ffffff",0.065) : "transparent"
        border.width: 0
        border.color: theme.colors.border
        Text {
            anchors.centerIn: parent
            text: root.useRounded ? "\ue429" : "\ue9e9"
            font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
            font.pixelSize: 17
            color: root.theme.colors.text
        }
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.LeftButton ? root.togglePopup() : root.bar.showWidgetMenu(root, "ControlCenter")
    }

    component CenterAction: Glass.GlassAction { systemReducedMotion: root.reducedMotion; 
        textColor: root.theme.colors.text
        offTextColor: root.theme.colors.textTertiary
        font.family: root.theme.popup.font.family
        font.pixelSize: 12
        opticalKind: "center-action"
        focusPolicy: Qt.StrongFocus
    }

    component BluetoothRow: Rectangle {
        id: device
        property bool opticalHover: true
        property real opticalCornerRadius: radius
        required property string address
        required property string name
        required property string kind
        required property bool connected
        required property bool known
        required property bool canConnect
        required property int battery
        readonly property bool working: bt.pending === address || root.pairingAddress === address
        width: parent?.width ?? 0
        height: 64
        radius: 14
        color: Qt.alpha("#ffffff", device.connected ? 0.105 : 0.045)
        border.width: 1
        border.color: Qt.alpha("#ffffff",device.connected ? 0.17 : 0.075)
        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
            Text {
                Layout.preferredWidth: 24
                text: root.useRounded ? ({controller:"\uea28",headphones:"\uf01f",headset:"\uf01f",speaker:"\ue32d",keyboard:"\ue312",mouse:"\ue323",phone:"\uf2db"})[device.kind] || "\ue1a7" : "\ue702"
                font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
                font.pixelSize: 19
                color: device.connected ? root.theme.colors.success : root.theme.colors.text
                horizontalAlignment: Text.AlignHCenter
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 4
                Label { Layout.fillWidth: true; text: device.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13; font.weight: Font.Medium; color: root.theme.colors.text }
                Label { Layout.fillWidth: true; text: device.connected ? Strings.tr("Connected")+(device.battery>=0?", "+Strings.tr("%1%").arg(device.battery):"") : device.known ? Strings.tr("Paired") : Strings.tr("Nearby"); color: root.theme.colors.textSecondary; font.pixelSize: 11; elide: Text.ElideRight }
            }
            CenterAction {
                id: actionButton
                Layout.preferredWidth: 88
                Layout.minimumWidth: 88
                Layout.preferredHeight: 36
                padding: 4; leftPadding: 4; rightPadding: 4
                enabled: !device.working && bt.pending === "" && root.pairingAddress === ""
                visible: !device.known || device.canConnect || !device.connected
                text: device.working ? Strings.tr("Wait…") : !device.known ? Strings.tr("Pair") : !device.canConnect ? Strings.tr("Manage") : device.connected ? Strings.tr("Disconnect") : Strings.tr("Connect")
                opticalCornerRadius: 18
                font.pixelSize: 12
                onClicked: {
                    if (!device.known) root.pairDevice(device.address)
                    else if (!device.canConnect) root.openSetting("ms-settings:bluetooth")
                    else if (device.connected) bt.disconnectDevice(device.address)
                    else bt.connectDevice(device.address)
                }
            }
        }
    }

    component BluetoothPage: ColumnLayout {
        id: btPage

        spacing: 8
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            spacing: 8
            CenterAction {
                id: backButton
                Layout.preferredWidth: 36; Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                opticalCornerRadius: 18
                contentItem: Text { text: root.useRounded?"\ue5c4":"\ue72b"; font.family: root.useRounded?roundedFont.name:root.theme.bar.iconFont.family; font.pixelSize: 17; color: root.theme.colors.text; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                Accessible.name: Strings.tr("Back")
                onClicked: root.subPage = ""
            }
            Label { id: btTitle; Layout.fillWidth: true; Layout.preferredHeight: 36; Layout.alignment: Qt.AlignVCenter; verticalAlignment: Text.AlignVCenter; text: "Bluetooth"; font.pixelSize: 16; font.weight: Font.DemiBold; color: root.theme.colors.text }
            Switch {
                id: radioSwitch
                leftPadding: 0; rightPadding: 0
                Layout.preferredWidth: indicator.width
                focusPolicy: Qt.StrongFocus
                Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                checked: bt.radioOn
                Accessible.name: "Bluetooth"
                onToggled: { bt.setRadio(checked); checked = Qt.binding(() => bt.radioOn) }
            }
        }
        LoadingLine { Layout.fillWidth: true; running: bt.busy || bt.pending !== "" || pairing.running; trackColor: root.theme.colors.divider }
        Label { Layout.fillWidth: true; visible: bt.error !== ""; text: bt.error; textFormat: Text.PlainText; wrapMode: Text.WordWrap; color: root.theme.colors.critical; font.pixelSize: 11 }
        Label { Layout.fillWidth: true; visible: root.pairingMessage !== ""; text: root.pairingMessage; wrapMode: Text.WordWrap; color: root.theme.colors.textSecondary; font.pixelSize: 11 }
        Label {
            Layout.fillWidth: true
            visible: !deviceList.visible
            text: !bt.radioOn ? Strings.tr("Bluetooth is off") : bt.busy ? Strings.tr("Searching for devices…") : Strings.tr("No devices found yet.")
            color: root.theme.colors.textSecondary
            horizontalAlignment: Text.AlignHCenter
            topPadding: 16; bottomPadding: 16
        }
        Flickable {
            id: deviceList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(315,deviceSections.implicitHeight)
            visible: bt.radioOn && bt.devices.count+bt.nearby.count > 0
            clip: true
            contentHeight: deviceSections.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column {
                id: deviceSections
                width: deviceList.width
                spacing: 4
                Glass.PanelText { visible: bt.devices.count>0; leftPadding: 4; topPadding: 3; bottomPadding: 3; theme: root.theme; text: Strings.tr("My devices"); size: 11; rank: 1; font.weight: Font.DemiBold }
                Repeater { model: bt.devices; delegate: BluetoothRow {} }
                Glass.PanelText { visible: bt.nearby.count>0; leftPadding: 4; topPadding: 7; bottomPadding: 3; theme: root.theme; text: Strings.tr("Nearby"); size: 11; rank: 1; font.weight: Font.DemiBold }
                Repeater { model: bt.nearby; delegate: BluetoothRow {} }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CenterAction { id: scanButton; Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1; Layout.preferredHeight: 36; text: Strings.tr("Scan"); enabled: bt.radioOn && !bt.busy && !pairing.running; onClicked: bt.scan() }
            CenterAction { id: settingsButton; Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1; Layout.preferredHeight: 36; leftPadding: 5; rightPadding: 5; text: Strings.tr("Windows settings"); onClicked: root.openSetting("ms-settings:bluetooth") }
        }
        Label { Layout.fillWidth: true; text: Strings.tr("Put your device in pairing mode, then choose Scan."); wrapMode: Text.WordWrap; color: root.theme.colors.textTertiary; font.pixelSize: 11 }
    }
    // Every control that is not on the panel
    component AddPage: ColumnLayout {
        id: addable
        readonly property var names: Controls.names.filter(name => !root.has(name) && root.sources[name].offered)
        readonly property var groups: Controls.groups.map(group => ({ title: group.title, names: group.names.filter(name => names.includes(name)) })).filter(group => group.names.length > 0)
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CenterAction {
                Layout.preferredWidth: 36; Layout.preferredHeight: 36
                padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                opticalCornerRadius: 18
                contentItem: Glass.Symbol { text: "\ue5c4"; color: root.theme.colors.text }
                Accessible.name: Strings.tr("Back")
                onClicked: root.subPage = ""
            }
            Label { Layout.fillWidth: true; Layout.preferredHeight: 36; verticalAlignment: Text.AlignVCenter; text: Strings.tr("Add a control"); font.pixelSize: 16; font.weight: Font.DemiBold; color: root.theme.colors.text }
        }
        Label {
            Layout.fillWidth: true
            visible: addable.names.length === 0
            text: Strings.tr("Every control is on the panel.")
            color: root.theme.colors.textSecondary
            horizontalAlignment: Text.AlignHCenter
            topPadding: 24; bottomPadding: 24
        }
        Repeater {
        model: addable.groups
        ColumnLayout {
        id: group
        required property var modelData
        Layout.fillWidth: true
        spacing: 6
        Glass.PanelText { Layout.fillWidth: true; Layout.leftMargin: 4; theme: root.theme; text: Strings.tr(group.modelData.title); size: 11; rank: 1; font.weight: Font.DemiBold }
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: 8; rowSpacing: 8
            Repeater {
                model: group.modelData.names
                Button {
                    id: choice
                    required property string modelData
                    readonly property ControlSource source: root.sources[modelData]
                    property real opticalCornerRadius: 20
                    // A third of the row, also where the row is not full
                    Layout.preferredWidth: (addable.width-16)/3
                    Layout.preferredHeight: 82
                    padding: 0; leftPadding: 6; rightPadding: 6; topPadding: 10; bottomPadding: 4
                    hoverEnabled: true
                    focusPolicy: Qt.StrongFocus
                    Accessible.name: Strings.tr("Add %1").arg(source.title)
                    onClicked: root.addControl(modelData)
                    background: Rectangle {
                        radius: 20
                        color: Qt.alpha("#ffffff", choice.down ? 0.13 : 0.065)
                        border.width: choice.visualFocus ? 2 : 1
                        border.color: Qt.alpha("#ffffff", choice.visualFocus ? 0.53 : 0.10)
                        Rectangle {
                            anchors { right: parent.right; top: parent.top; margins: 7 }
                            width: 16; height: 16; radius: 8
                            color: root.theme.colors.accent
                            Glass.Symbol { anchors.centerIn: parent; text: "\ue145"; size: 12; color: root.theme.colors.textOnAccent }
                        }
                    }
                    contentItem: Column {
                        spacing: 4
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 34; height: 34; radius: 17
                            color: choice.source.brand === "claude" ? "#D97757" : choice.source.brand === "chatgpt" ? "#ffffff" : Qt.alpha("#ffffff", 0.10)
                            Glass.Symbol { anchors.centerIn: parent; visible: choice.source.brand === ""; anchors.horizontalCenterOffset: choice.source.glyphShift; text: choice.source.glyph; size: 18; color: root.theme.colors.text }
                            BrandMark { anchors.centerIn: parent; visible: brand !== ""; brand: choice.source.brand; width: 21; height: 21; ink: brand === "claude" ? "#FAF1EA" : "#000000" }
                        }
                        Glass.PanelText {
                            theme: root.theme
                            width: parent.width
                            height: 30
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: choice.source.title
                            size: 11
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                        }
                    }
                }
            }
        }
        }
        }
    }
    component HeaderButton: CenterAction {
        id: headerButton
        property string glyph
        Layout.preferredWidth: 32; Layout.preferredHeight: 32
        Layout.alignment: Qt.AlignVCenter
        padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
        opticalCornerRadius: 16
        contentItem: Glass.Symbol { text: headerButton.glyph; size: 17; color: root.theme.colors.text }
        ToolTip.visible: hovered
        ToolTip.text: Accessible.name
        ToolTip.delay: 500
    }

    component FooterAction: CenterAction {
        id: footer
        property string glyph
        property string label
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: 1
        Layout.preferredHeight: 34
        leftPadding: 8; rightPadding: 8
        opticalCornerRadius: 17
        Accessible.name: label
        contentItem: Item {
            Row {
                anchors.centerIn: parent
                spacing: 5
                Glass.Symbol { anchors.verticalCenter: parent.verticalCenter; text: footer.glyph; size: 16; color: root.theme.colors.text }
                Glass.PanelText { anchors.verticalCenter: parent.verticalCenter; theme: root.theme; text: footer.label; size: 12; font.weight: Font.DemiBold }
            }
        }
    }

    BackdropPopup {
        id: panel
        property real reveal: 0
        property real expansion: 0
        title: Strings.tr("Control Center")
        width: 336
        height: Math.min(panelContent.implicitHeight + 32, viewport.limit)
        anchor: root
        theme: root.theme
        font: root.theme.popup.font
        backdropItem: surface
        // On a bottom or side bar a taller page would otherwise grow past the screen
        onHeightChanged: if (visible && !closing) place(root, root.edge, root.theme.popup.gap, "right")
        enter: Glass.Move {
            onStarted: if (!root.reducedMotion) Glass.Motion.glide(panel, "reveal", panel.reveal, 1, 195, Easing.OutCubic)
            target: panel; name: "expansion"; to: 1; duration: root.reducedMotion ? 0 : 310; curve: Easing.OutBack; overshoot: 0.8
            onStopped: Glass.Motion.halt(panel)
            onFinished: panel.reveal = 1
        }
        exit: Glass.Move {
            onStarted: if (!root.reducedMotion) Glass.Motion.glide(panel, "reveal", panel.reveal, 0, 170, Easing.InCubic)
            target: panel; name: "expansion"; to: 0; duration: root.reducedMotion ? 0 : 170; curve: Easing.InCubic
            onStopped: Glass.Motion.halt(panel)
            onFinished: { panel.reveal = 0; panel.hide() }
        }
        onVisibleChanged: if (root.bar.panelOpen !== undefined) root.bar.panelOpen = visible
        onClosingChanged: {
            if (!closing && !visible) { reveal = 0; expansion = 0; root.editing = false; root.subPage = ""; root.targetGap = null }
        }
        Rectangle {
            id: surface
            anchors.fill: parent
            radius: root.theme.popup.radius
            color: root.theme.popup.background
            border.width: 1
            border.color: root.theme.popup.border
            opacity: panel.reveal
            scale: 0.82 + 0.18*panel.expansion
            transformOrigin: Item.TopRight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                color: "transparent"
                radius: surface.radius-1
                border.width: 1
                border.color: Qt.alpha("#ffffff",0.06)
            }
            Glass.PopupViewport {
                id: viewport
                trigger: root
                gap: root.theme.popup.gap
                contentHeight: panelContent.implicitHeight + 32
                Connections {
                    target: root
                    function onSubPageChanged() { viewport.contentY = 0 }
                }
                Item {
                    id: panelContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    readonly property real pageProgress: pageGlide.value
                    Glass.Glide {
                        id: pageGlide
                        goal: root.subPage !== "" ? 1 : 0
                        on: panel.visible && !panel.opening
                        duration: root.reducedMotion ? 0 : 290; curve: Easing.OutCubic
                    }
                    implicitHeight: mainContent.implicitHeight*(1-pageProgress)+(({ wifi: wifiContent, add: addContent, output: outputContent })[root.transitionPage] ?? bluetoothContent).implicitHeight*pageProgress
                    height: implicitHeight
                    // The badges of the edited controls stand a little over the edge
                    clip: pageProgress > 0
                    BluetoothPage {
                        id: bluetoothContent
                        width: parent.width
                        x: (1-panelContent.pageProgress)*24
                        opacity: panelContent.pageProgress
                        visible: opacity>0.001 && root.transitionPage === "bluetooth"
                        enabled: root.bluetoothPage
                    }
                    AddPage {
                        id: addContent
                        width: parent.width
                        x: (1-panelContent.pageProgress)*24
                        opacity: panelContent.pageProgress
                        visible: opacity>0.001 && root.transitionPage === "add"
                        enabled: root.addPage
                    }
                    OutputPage {
                        id: outputContent
                        systemReducedMotion: root.reducedMotion
                        width: parent.width
                        x: (1-panelContent.pageProgress)*24
                        opacity: panelContent.pageProgress
                        visible: opacity>0.001 && root.transitionPage === "output"
                        enabled: root.subPage === "output"
                        theme: root.theme
                        devices: Array.from(audio.devices)
                        onChosen: id => audio.setDevice(id)
                        onBack: root.subPage = ""
                        onOpenSettings: root.openSetting("ms-settings:sound")
                    }
                    WifiPage {
                        systemReducedMotion: root.reducedMotion
                        id: wifiContent
                        width: parent.width
                        x: (1-panelContent.pageProgress)*24
                        opacity: panelContent.pageProgress
                        visible: opacity>0.001 && root.transitionPage === "wifi"
                        enabled: root.wifiPage
                        theme: root.theme
                        wifi: wifiService
                        primary: root.net
                        pageActive: panel.visible && !panel.closing && root.wifiPage
                        iconFamily: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
                        roundedIcons: root.useRounded
                        onBack: root.subPage = ""
                        onOpenSettings: url => root.openSetting(url)
                    }
                    ColumnLayout {
                        id: mainContent
                        width: parent.width
                        x: -24*panelContent.pageProgress
                        opacity: 1-panelContent.pageProgress
                        visible: opacity>0.001
                        enabled: root.subPage === ""
                        spacing: 10
                    RowLayout {
                        id: homeHeader
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        spacing: 8
                        Label {
                            id: homeTitle
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
                            text: root.editing ? Strings.tr("Edit controls") : Strings.tr("Control Center")
                            elide: Text.ElideRight
                            color: root.theme.colors.text
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }
                        HeaderButton {
                            visible: !root.editing
                            glyph: "\ue145"
                            Accessible.name: Strings.tr("Edit controls")
                            onClicked: root.editing = true
                        }
                        HeaderButton {
                            id: homeGear; objectName: "homeGear"
                            visible: !root.editing
                            glyph: "\ue8b8"
                            Accessible.name: Strings.tr("Bar settings")
                            onClicked: { panel.close(); root.bar.openSettings(root, false) }
                        }
                        HeaderButton {
                            objectName: "homePower"
                            visible: !root.editing
                            glyph: "\uf8c7"
                            Accessible.name: Strings.tr("Power menu")
                            onClicked: root.openPower()
                        }
                        HeaderButton {
                            visible: root.editing
                            enabled: controlGrid.past.length > 0
                            opacity: enabled ? 1 : 0.4
                            glyph: "\ue166"
                            Accessible.name: Strings.tr("Undo")
                            onClicked: controlGrid.undo()
                        }
                        HeaderButton {
                            visible: root.editing
                            glyph: "\uf053"
                            Accessible.name: Strings.tr("Back to the first arrangement")
                            onClicked: { controlGrid.picked = ""; controlGrid.keep(root.started("plain")) }
                        }
                        CenterAction {
                            visible: root.editing
                            Layout.preferredHeight: 32
                            leftPadding: 16; rightPadding: 16
                            primary: true
                            font.weight: Font.DemiBold
                            text: Strings.tr("Done")
                            onClicked: root.editing = false
                        }
                    }
                    ControlGrid {
                        id: controlGrid
                        // An empty grid would keep the height it had
                        Layout.preferredHeight: implicitHeight
                        Layout.fillWidth: true
                        theme: root.theme
                        reducedMotion: root.reducedMotion
                        sources: root.sources
                        saved: root.saved
                        player: root.player
                        record: root.record
                        showing: panel.visible
                        viewport: viewport
                        editing: root.editing
                        onChanged: list => root.keepControls(list)
                        onEditRequested: root.editing = true
                        onGapChosen: gap => { root.targetGap = gap; root.showSubPage("add") }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: controlGrid.items.length === 0 && !root.editing
                        text: Strings.tr("Nothing here yet. Add controls with the plus.")
                        color: root.theme.colors.textSecondary
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 24; bottomPadding: 24
                    }
                    SizeStrip {
                        visible: root.editing
                        Layout.fillWidth: true
                        theme: root.theme
                        source: controlGrid.picked ? root.sources[controlGrid.picked] : null
                        size: controlGrid.picked ? controlGrid.size(controlGrid.picked) : ""
                        onPicked: size => controlGrid.resize(controlGrid.picked, size)
                    }
                    RowLayout {
                        visible: root.editing
                        Layout.fillWidth: true
                        spacing: 8
                        FooterAction {
                            glyph: "\ue145"
                            label: Strings.tr("Add a control")
                            onClicked: { root.targetGap = null; root.showSubPage("add") }
                        }
                        FooterAction {
                            glyph: "\ue65f"
                            label: Strings.tr("Close the gaps")
                            enabled: Controls.holes(controlGrid.items) > 0
                            opacity: enabled ? 1 : 0.4
                            onClicked: controlGrid.tidy()
                        }
                    }
                    }
                }
            }
            Glass.PopupLight { systemReducedMotion: root.reducedMotion; }
        }
    }

}



