import QtQuick
import QtQuick.Templates as T
import Yasb
import Yasb.Bar
import Yasb.Common
import "optical-glass/BarPrefs.js" as BarPrefs
import "../../widgets/_optical" as Optical

Bar {
    id: glass
    // Only horizontal bars have the optical profile; native blur remains available elsewhere.
    readonly property bool matched: !vertical && width >= 32 && height >= 8
    property bool textureAvailable: false
    // The wallpaper texture is a picture, so over a window it would look like a hole to the desktop. While one lies
    // under the bar the glass is clear instead and shows it live. The wallpaper watcher tells which one, and where.
    property var cover: null
    readonly property bool covered: cover ? cover.under : context.autoHide
    readonly property bool liveGlass: prefs.liveGlass && covered
    // A window that rests leaves the wallpaper glass on either side of it. One being dragged is ahead of what is
    // known of its place, so all of the bar is clear until it stops.
    readonly property bool settled: liveGlass && cover?.moving === false
    readonly property real coverLeft: settled ? Math.max(0, Math.min(width, cover.left/Screen.devicePixelRatio - barOriginX)) : 0
    readonly property real coverRight: settled ? Math.max(coverLeft, Math.min(width, cover.right/Screen.devicePixelRatio - barOriginX)) : width
    // Where no window lies: beside them, and between two that are apart
    readonly property var gaps: settled ? gapsBetween((cover.spans ?? [[cover.left, cover.right]]).map(span =>
        span.map(edge => edge/Screen.devicePixelRatio - barOriginX)), width) : []
    function gapsBetween(spans, end) {
        const gaps = []
        let from = 0
        for (const [left, right] of spans) {
            if (left > from) gaps.push([from, Math.min(end, left)])
            from = Math.max(from, right)
        }
        if (from < end) gaps.push([from, end])
        return gaps
    }
    readonly property bool textured: matched && textureAvailable && !liveGlass
    readonly property real wallpaperShare: wallpaperGlide.value
    Optical.Glide { id: wallpaperGlide; goal: glass.liveGlass ? 0 : 1; duration: glass.reducedMotion ? 0 : 120 }
    property bool systemMotion: true
    readonly property bool reducedMotion: !systemMotion || prefs.reduceMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    // Live glass floats over the window under it, so it keeps its rounded shape there
    readonly property bool flat: hasMaximizedWindow && !(context.autoHide && prefs.liveGlass && matched)
    readonly property real docked: dockedGlide.value
    Optical.Glide { id: dockedGlide; goal: glass.flat ? 1 : 0; duration: glass.reducedMotion ? 0 : 240; curve: Easing.InOutCubic }
    DataFolder { id: opticalData }

    // The user's settings, changed in the panel the right-click menu opens. Widgets read them as bar.prefs.
    readonly property string prefsFile: opticalData.file("settings.json")
    // A file that is there but cannot be read belongs to someone who has a bar already
    property var prefs: BarPrefs.parse(prefsFile && FileStore.exists(prefsFile) ? FileStore.read(prefsFile) || "{}" : "")
    // Whether this PC has Bluetooth at all. YASB only tells that it is off.
    property bool bluetoothHere: true
    // -1 without an adapter, 0 off, 1 on. Undefined until the watcher has told it, and in a vertical bar, which has none.
    property var wifiRadio: undefined
    signal arrivalPreview()
    signal windowsNotificationsRequested()

    function setPref(key, value) {
        BarPrefs.share(BarPrefs.changed(prefs, key, value))
        savePrefs.restart()
    }
    function useStart(name, weather) {
        BarPrefs.share(BarPrefs.begun(prefs, name, weather))
        savePrefs.restart()
    }
    // Once, for a bar that has no settings yet, and not over a full-screen window
    Timer {
        running: glass.firstFrameReady && glass.prefsFile !== "" && !BarPrefs.asked && !FileStore.exists(glass.prefsFile)
        interval: 1800
        repeat: true
        onTriggered: {
            if (glass.behindFullScreen) return
            stop()
            if (BarPrefs.asked || FileStore.exists(glass.prefsFile)) return
            BarPrefs.asked = true
            glass.menu("Welcome")?.openNow(true)
        }
    }
    function hideWidget(name) {
        if (!prefs.hidden.includes(name)) setPref("hidden", prefs.hidden.concat([name]))
    }
    // The menus and the settings are read while the bar starts. Read at the first right-click, 21 minutes later,
    // YASB could no longer find QtQuick.Layouts for them (seen once on 31 December 2026), and nothing opened.
    readonly property var keptMenus: ({})
    readonly property var madeMenus: ({})
    function readMenu(name, mode) {
        return Qt.createComponent(Qt.resolvedUrl("../../widgets/_optical/" + name + ".qml"), mode)
    }
    function keepMenus() {
        for (const name of ["WidgetMenu", "GlassMenu", "BarSettings", "Welcome"]) keptMenus[name] = readMenu(name, Component.Asynchronous)
    }
    // Made from what was read at the start, once. Null if it cannot be read.
    function menu(name) {
        if (madeMenus[name]) return madeMenus[name]
        let kept = keptMenus[name]
        if (kept?.status !== Component.Ready) kept = keptMenus[name] = readMenu(name, Component.PreferSynchronous)
        const made = kept.status === Component.Ready ? kept.createObject(glass, { bar: glass }) : null
        if (made) madeMenus[name] = made
        else if (FileStore.exists(Qt.resolvedUrl("../../widgets/_optical/" + name + ".qml").toString())) console.warn(name, "did not open:", kept.errorString())
        return made
    }
    function showWidgetMenu(item, name, options = []) { menu("WidgetMenu")?.openAt(item, name, options) }

    function folderPath(url) {
        const value = String(url)
        if (!/^file:\/\//i.test(value)) return ""
        const local = value.replace(/^file:\/\/\/([a-z]:\/)/i, "$1").replace(/^file:/i, "")
        return decodeURIComponent(local)
    }
    function chooseWallpaperFolder(parentWindow) {
        const picker = Qt.createComponent(Qt.resolvedUrl("../../widgets/_optical/WallpaperPicker.qml"))
        if (picker.status !== Component.Ready) { console.warn(picker.errorString()); return }
        const dialog = picker.createObject(glass, { ownerBar: glass, parentWindow: parentWindow ?? glass.Window.window })
        if (dialog) dialog.open()
    }
    function resetPrefs() {
        BarPrefs.share(BarPrefs.parse(""))
        setAutoHide(false)
    }
    // One switch for every bar, which also holds after a restart
    function setAutoHide(on) {
        BarPrefs.bars.forEach(bar => bar.context.autoHide = on)
        setPref("autoHideAtStart", on)
    }
    // The widgets read their panels' colour from the theme, which is made anew when its file changes
    // Keep the saved glass levels intact when the user needs more contrast.
    readonly property real panelTint: prefs.highContrast ? Math.max(0.84, prefs.panelTint) : prefs.panelTint
    readonly property real barShade: Math.max(prefs.highContrast ? 0.68 * docked : 0, prefs.tint, prefs.shadeBright ? docked * (1 - dockedCeiling / Math.max(dockedCeiling, dockedLight)) : 0)
    // How light it is behind the panels and behind the bar, 0 to 1 and not known below 0. Measured once while the glass
    // is drawn. What a window shows is not known: a light one behind a panel counts as a white page, a dark one as nothing.
    property real wallpaperLight: -1
    property real barLight: -1
    readonly property real panelLight: panelGlide.value
    Optical.Glide { id: panelGlide; goal: !glass.prefs.shadeBright ? 0 : glass.cover?.near ? 1 : Math.max(0, glass.wallpaperLight); duration: glass.reducedMotion ? 0 : 240 }
    // The bar's glass is darker than what it shows: these follow refresh-glass.ps1 and the clear glass below
    readonly property real glassLight: glassGlide.value
    Optical.Glide {
        id: glassGlide
        duration: glass.reducedMotion ? 0 : 240
        goal: {
            if (glass.clearGlass) return glass.cover?.page ? 0.80 : 0
            return glass.throughGlass(0.21)
        }
    }
    // Docked there are no capsules, so the glass itself is darker then. That is also how light it may be under a capsule
    // for someone who does not want it darkened on light ground.
    readonly property real dockedLight: clearGlass ? (cover?.page ? 0.80 : 0) : throughGlass(0.43)
    function throughGlass(more) {
        const light = Math.max(0, barLight), t = Math.max(0, Math.min(1, (light - 0.34) / 0.51)), dim = 0.10 + more*t*t*(3 - 2*t)
        return light*(1 - dim) + 0.074*dim
    }
    // No lighter than this may the glass behind white text be
    readonly property real panelCeiling: 0.305
    readonly property real glassCeiling: 0.425
    readonly property real dockedCeiling: 0.33
    // How much of the capsules' dark blue the light glass needs under white text
    readonly property real capsuleShade: {
        const own = Math.min(0.92, (clearGlass ? 0.50 : 0.16) + prefs.capsule)
        if (prefs.shadeBright) return Math.max(own, shadeFor(glassLight, 0.079, glassCeiling))
        return 1 - (1 - own)*(1 - (clearGlass ? 0 : shadeFor(glassLight, 0.079, Math.max(0.10, dockedLight))))
    }
    // The bar's shadow. Most of it falls past the bar's window, where BarShadow.qml draws it.
    readonly property real shadowSoft: 12
    readonly property real shadowDrop: 4
    readonly property real shadowStrength: 0.22
    readonly property bool shadowWanted: edgeBar && matched && !flat && !asleep && cover !== null && readyForOptics
        && GraphicsInfo.api !== GraphicsInfo.Software && (Window.window?.flags & Qt.WindowStaysOnTopHint) !== 0
    property var barShadow: null
    onShadowWantedChanged: if (shadowWanted && !barShadow) {
        const made = Qt.createComponent(Qt.resolvedUrl("optical-glass/BarShadow.qml"))
        if (made.status === Component.Ready) barShadow = made.createObject(null, { glass: glass })
        else console.warn("LiquidYASB shadow: " + made.errorString())
    }
    // How much of a dark colour brings that light down to the ceiling. Nothing changes below it, and from there on it
    // grows without a step.
    function shadeFor(light, dark, ceiling) { return light <= ceiling || dark >= ceiling ? 0 : (light - ceiling) / (light - dark) }
    // A panel keeps its own colour. Under it comes as much of the bar glass's dark blue as the light behind it asks for.
    function shaded(ground, strength, light) {
        const room = (panelCeiling - lightOf(ground)*strength) / Math.max(0.05, 1 - strength), under = shadeFor(light, 0.087, room)
        if (under <= 0) return Qt.alpha(ground, strength)
        const all = 1 - (1 - strength)*(1 - under), part = strength/all, rest = 1 - part
        return Qt.rgba(ground.r*part + 0.063*rest, ground.g*part + 0.090*rest, ground.b*part + 0.133*rest, all)
    }
    function lightOf(c) { return 0.2126*c.r + 0.7152*c.g + 0.0722*c.b }
    // The texts come closer to white on the way from a dark ground to a light one: 0 to 1
    readonly property real lightLift: Math.max(0, Math.min(1, (panelLight - 0.28) / 0.22))
    // The windows that are denser than the panels stay so when the panels get darker
    function denser(more) {
        const a = theme.popup.background.a
        return Math.max(Math.min(0.95, panelTint + more), a > panelTint + 0.001 ? Math.min(0.95, a + (1 - a)*more) : 0)
    }
    onPanelLightChanged: Qt.callLater(tintPanels)
    // The wallpaper's colour, found once while the glass is drawn. Empty if it has none to speak of.
    property string wallpaperTone: ""
    readonly property bool toneFromWallpaper: prefs.toneSource === "wallpaper"
    readonly property color tone: toneFromWallpaper && wallpaperTone ? wallpaperTone : prefs.tone
    readonly property real toneStrength: toneFromWallpaper && !wallpaperTone ? 0 : prefs.toneStrength
    readonly property real panelTone: prefs.tonePanels ? Math.min(prefs.highContrast ? 0.06 : 1, toneStrength) : 0
    onPanelTintChanged: tintPanels()
    onToneChanged: tintPanels()
    onPanelToneChanged: tintPanels()
    onThemeChanged: Qt.callLater(tintPanels)
    // The edges of the glass, each of which can be switched off
    readonly property bool edgePanel: prefs.edgePanel
    readonly property bool edgeBar: prefs.edgeBar
    // The strip lets the wallpaper through, which high contrast is there to keep out
    readonly property bool edgeStrip: prefs.edgeStrip && !prefs.highContrast
    onEdgePanelChanged: { Optical.Edge.light = edgePanel; tintPanels() }
    onEdgeStripChanged: Optical.Edge.strip = edgeStrip
    // The bar's picture is drawn with or without its edge, and the panels' picture only when it is wanted
    readonly property string edgeKey: [edgeBar, edgeStrip].join("|")
    onEdgeKeyChanged: if (readyForOptics) {
        ++watcherGeneration
        watcherReturn.stop()
        restartWatcher.restart()
    }
    // The theme's own colour, kept because the tinted one takes its place
    property var tintedTheme: null
    property color panelBase
    function tintPanels() {
        if (!theme) return
        if (tintedTheme !== theme) {
            tintedTheme = theme
            panelBase = theme.popup.background
            // Copies, as a colour that is only read from the theme follows it
            const copy = c => Qt.rgba(c.r, c.g, c.b, c.a), colors = theme.colors
            themeBase = { text: copy(colors.text), second: copy(colors.textSecondary), third: copy(colors.textTertiary), menu: copy(theme.menu.background),
                radius: theme.popup.radius, border: copy(theme.popup.border),
                bar: String(theme.bar.font.family), popup: String(theme.popup.font.family), list: String(theme.menu.font.family) }
            dressText()
        }
        const mix = (from, to) => from + (to - from) * panelTone
        const ground = Qt.rgba(mix(panelBase.r, tone.r), mix(panelBase.g, tone.g), mix(panelBase.b, tone.b), 1)
        theme.popup.background = shaded(ground, panelTint, panelLight)
        // A panel with a lit edge needs no line around it, and its corners share their centre with what lies inside
        theme.popup.radius = edgePanel ? 34 : themeBase.radius
        theme.popup.border = edgePanel ? Qt.rgba(1, 1, 1, 0.08) : themeBase.border
        const menu = themeBase.menu
        theme.menu.background = shaded(menu, menu.a, panelLight)
        const lift = lightLift
        theme.colors.text = Qt.tint(themeBase.text, Qt.rgba(1, 1, 1, lift))
        theme.colors.textSecondary = Qt.tint(themeBase.second, Qt.rgba(1, 1, 1, 0.56*lift))
        theme.colors.textTertiary = Qt.tint(themeBase.third, Qt.rgba(1, 1, 1, 0.56*lift))
    }
    property var themeBase: null
    // Inter comes with the bar. Letters it does not have, such as Japanese or Arabic ones, Windows draws in its own font.
    Loader { id: interFont; active: glass.prefs.typeface === "inter"; sourceComponent: FontLoader { source: Qt.resolvedUrl("../../assets/Inter.ttf") } }
    readonly property string textFamily: prefs.typeface === "inter" && interFont.item?.status === FontLoader.Ready ? interFont.item.name : ""
    onTextFamilyChanged: dressText()
    function dressText() {
        if (!theme || tintedTheme !== theme) return
        theme.bar.font.family = textFamily || themeBase.bar
        theme.popup.font.family = textFamily || themeBase.popup
        theme.menu.font.family = textFamily || themeBase.list
    }
    // A widget the user turned off takes no place on the bar. YASB makes new ones when config.yaml changes.
    // The names of the widgets in each slot: as config.yaml has them, or as they were moved in the settings.
    // Widgets that are new in config.yaml come after the others of their slot.
    readonly property var places: {
        const result = { "left": [], "center": [], "right": [] }, waiting = []
        for (const slot of Object.keys(result))
            for (const widget of context.widgets[slot] ?? []) waiting.push([slot, widget.name])
        for (const place of prefs.places) {
            const cut = place.indexOf("/"), slot = place.slice(0, cut), name = place.slice(cut+1)
            const at = waiting.findIndex(widget => widget[1] === name)
            if (at < 0 || !result[slot]) continue
            waiting.splice(at, 1)
            result[slot].push(name)
        }
        waiting.forEach(widget => result[widget[0]].push(widget[1]))
        return result
    }
    onPlacesChanged: Qt.callLater(adoptWidgets)
    // Takes a widget to a place in a slot. What config.yaml says stays as it is.
    function moveWidget(name, slot, index) {
        const next = {}
        for (const key of Object.keys(places)) next[key] = places[key].filter(other => other !== name)
        next[slot].splice(Math.max(0, Math.min(next[slot].length, index)), 0, name)
        setPref("places", Object.keys(next).reduce((all, key) => all.concat(next[key].map(other => key + "/" + other)), []))
    }
    // Moved widgets keep running: only their row changes
    function arrangeWidgets() {
        const rows = { "left": leftSlot.content, "center": centerSlot.content, "right": rightSlot.content }
        const widgetsIn = row => Array.from(row.children).filter(child => child.modelData?.name)
        const loaders = [].concat(...Object.values(rows).map(widgetsIn))
        for (const slot of Object.keys(rows)) {
            const wanted = []
            for (const name of places[slot]) {
                const at = loaders.findIndex(loader => loader.modelData.name === name)
                if (at >= 0) wanted.push(loaders.splice(at, 1)[0])
            }
            const now = widgetsIn(rows[slot])
            if (now.length === wanted.length && now.every((loader, index) => loader === wanted[index])) continue
            // A row shows its items in the order they came to it
            wanted.forEach(loader => loader.parent = widgetTransit)
            wanted.forEach(loader => loader.parent = rows[slot])
        }
    }
    Item { id: widgetTransit; parent: glass; visible: false }
    // The hidden ones as the bar has them. A widget that comes back takes its place first and is shown two frames later:
    // Qt draws nothing of an item that is shown and given another parent in the same frame, only its room stays.
    property var away: prefs.hidden
    property int framesToShow: 0
    onPrefsChanged: {
        const back = away.filter(name => !prefs.hidden.includes(name))
        const next = prefs.hidden.concat(back)
        if (next.join("/") !== away.join("/")) away = next
        if (back.length === 0) return
        framesToShow = 2
        glass.Window.window?.update()
    }
    Connections {
        target: glass.framesToShow > 0 ? glass.Window.window : null
        function onFrameSwapped() {
            if (--glass.framesToShow === 0) glass.away = glass.prefs.hidden
            glass.Window.window.update()
        }
    }
    // Moving a new Loader before its first rendered frame can leave its content
    // missing even though the Row reports the right width. Wait once per bar.
    property bool firstFrameReady: false
    Connections {
        target: glass.firstFrameReady ? null : glass.Window.window
        function onFrameSwapped() {
            glass.firstFrameReady = true
            Qt.callLater(glass.adoptWidgets)
        }
    }
    // A widget of this bar, also one that is hidden, or null
    function widgetItem(name) {
        for (const slot of slots)
            for (const child of slot.content.children)
                if (child.modelData?.name === name) return child.item ?? null
        return null
    }
    function adoptWidgets() {
        // Apply visibility immediately so hidden widgets stay hidden during startup.
        if (firstFrameReady) arrangeWidgets()
        for (const slot of slots)
            for (const child of slot.content.children)
                if (child.modelData?.name)
                    child.visible = Qt.binding(function () {
                        return this.status === Loader.Ready && !glass.away.includes(this.modelData.name)
                    })
    }
    Connections { target: glass.leftSlot.content; function onChildrenChanged() { Qt.callLater(glass.adoptWidgets) } }
    Connections { target: glass.centerSlot.content; function onChildrenChanged() { Qt.callLater(glass.adoptWidgets) } }
    Connections { target: glass.rightSlot.content; function onChildrenChanged() { Qt.callLater(glass.adoptWidgets) } }
    function writePrefs() {
        savePrefs.stop()
        if (prefsFile) FileStore.write(prefsFile, JSON.stringify(prefs, null, 2))
    }
    // The capsule in the middle comes alive for a moment when a widget has something to tell: it grows out of what it
    // shows, tells it and goes back. While it is quiet none of this exists, no timer runs and nothing is drawn.
    readonly property url islandUrl: Qt.resolvedUrl("../../widgets/_optical/Island.qml")
    property var news: null
    // The Control Center is open, where the volume is seen anyway
    property bool panelOpen: false
    // The record, its popup, and Control Center follow one Windows session.
    readonly property Optical.Playback mediaSession: Optical.Playback {
        asleep: glass.asleep
        detailed: glass.panelOpen || glass.mediaPanelOpen
    }
    property bool mediaPanelOpen: false
    property real islandShare: 0
    readonly property bool islandOn: news !== null && !newsBelow
    // With Auto Hide the bar is not there: then only the capsule comes down, in a window of its own
    property bool newsBelow: false
    property var drop: null
    onNewsBelowChanged: if (!newsBelow) drop?.leave()
    Connections { target: glass.context; function onAutoHideChanged() { glass.loseIsland() } }
    // The focus timer, whose time stands beside the clock while it runs
    property var counter: null
    property bool timeBesideClock: false
    property real islandGoal: 0
    readonly property real islandWidth: islandGlide.value
    Optical.Glide { id: islandGlide; goal: glass.islandGoal; on: glass.islandShare === 1 && !glass.reducedMotion; duration: 240; curve: Easing.OutCubic }
    readonly property real islandRoom: {
        const middle = leftPadding + centerSlot.x + centerSlot.contentStart + centerSlot.contentLength/2
        const from = leftPadding + leftSlot.x + leftSlot.contentStart + leftSlot.contentLength, to = leftPadding + rightSlot.x + rightSlot.contentStart
        return Math.max(0, Math.min(460, 2*Math.min(middle-from, to-middle) - 40))
    }
    // A widget calls this with { kind, group, title, text, glyph, ink, seconds, actions … }. False when it was not shown.
    // One that waits for an answer is not covered by those that only tell something.
    function announce(what) {
        if (!prefs.tells.includes(what.group) || behindFullScreen) return false
        const below = context.autoHide
        if (!below && (vertical || !matched || !Window.window?.visible || islandRoom < 200)) return false
        if (news && news.kind !== what.kind && (news.actions?.length ?? 0) > 0 && !(what.kind === "ring")) return false
        if (below && !drop) {
            const made = readMenu("IslandDrop", Component.PreferSynchronous)
            drop = made.status === Component.Ready ? made.createObject(null, { bar: glass }) : null
            if (!drop) { console.warn("IslandDrop:", made.errorString()); return false }
        }
        const before = news
        news = what
        if (before && before.kind !== what.kind) before.closed?.()
        if (what.seconds > 0) { islandEnd.interval = what.seconds*1000; islandEnd.restart() } else islandEnd.stop()
        newsBelow = below
        if (below) { drop.appear(what); return true }
        if (!islandLoader.item) islandLoader.setSource(islandUrl, { theme: theme, reducedMotion: reducedMotion, room: islandRoom, news: what, height: groupHeight })
        else { islandLoader.item.room = islandRoom; islandLoader.item.news = what }
        if (!islandLoader.item) { news = null; return false }
        islandGoal = Math.min(islandRoom, islandLoader.item.implicitWidth)
        islandMove.stop()
        islandMove.to = 1
        islandMove.duration = reducedMotion ? 0 : 460
        islandMove.start()
        return true
    }
    function dismiss(kind) {
        if (!news || (kind && news.kind !== kind)) return
        const ended = news
        news = null
        newsBelow = false
        islandEnd.stop()
        islandMove.stop()
        islandMove.to = 0
        islandMove.duration = reducedMotion ? 0 : 300
        islandMove.start()
        ended.closed?.()
    }
    // Hidden, or under a full-screen app, it cannot be seen: its widget is told
    function loseIsland() {
        const lost = news?.lost
        if (news) { dismiss(""); lost?.() }
    }
    readonly property bool islandSeen: Window.window?.visible === true && !behindFullScreen && !context.autoHide
    onIslandSeenChanged: if (!islandSeen && !newsBelow) loseIsland()
    Timer { id: islandEnd; onTriggered: if (islandLoader.item?.hovered || glass.drop?.hovered) restart(); else glass.dismiss("") }
    Optical.Move {
        id: islandMove
        target: glass; name: "islandShare"
        curve: to === 1 ? Easing.OutBack : Easing.OutCubic
        overshoot: 0.9
        onFinished: if (glass.islandShare === 0) islandLoader.source = ""
    }
    Loader {
        id: islandLoader
        parent: glass
        z: 5
        readonly property rect place: glass.islandShare > 0 ? glass.groupRects(glass.centerSlot)[0] ?? Qt.rect(0, 0, 0, 0) : Qt.rect(0, 0, 0, 0)
        x: Math.round(place.x + (place.width-width)/2); y: place.y
        height: glass.groupHeight
        width: glass.islandWidth
        enabled: glass.islandOn
        opacity: Math.max(0, Math.min(1, (glass.islandShare-0.35)/0.5))
        Connections {
            target: islandLoader.item
            function onImplicitWidthChanged() { glass.islandGoal = Math.min(glass.islandRoom, islandLoader.item.implicitWidth) }
            function onActed(run) { glass.dismiss(""); run?.() }
        }
    }
    // What stands there otherwise steps back
    Binding { target: glass.centerSlot; property: "opacity"; value: Math.max(0, 1-glass.islandShare*2.2); when: glass.islandShare > 0; restoreMode: Binding.RestoreValue }
    Binding { target: glass.centerSlot; property: "enabled"; value: false; when: glass.islandOn; restoreMode: Binding.RestoreValue }

    // YASB calls this for a right-click beside the widgets. Without the widgets' folder its own menu opens.
    function openContextMenu(position) {
        openedMenu?.close()
        const own = menu("GlassMenu")
        if (own) {
            settingsAnchor.x = position.x
            own.openAt(settingsAnchor)
        } else if (contextMenu) {
            openedMenu = contextMenu.createObject(null, {
                bar: glass, position: mapToGlobal(position),
                area: Qt.rect(Screen.virtualX, Screen.virtualY, Screen.width, Screen.height)
            })
        }
    }
    function openSettings(item, bell) {
        menu("BarSettings")?.openAt(item, bell)
    }
    Item { id: settingsAnchor; parent: glass; width: 1; height: glass.height }
    // A slider changes its setting many times, the file is written once it rests
    Timer { id: savePrefs; interval: 400; onTriggered: glass.writePrefs() }
    // YASB puts the bar below everything when an app goes full screen, and hears that the app left it only while
    // the bar reserves space. Auto Hide ends that, so the bar would then come back behind every window for good.
    // Setting the window's flag again puts it on top. It is done while the bar is hidden, so nothing flickers.
    function keepOnTop() {
        const window = glass.Window.window
        if (!window || !(window.flags & Qt.WindowStaysOnTopHint)) return
        const flags = window.flags
        window.flags = flags & ~Qt.WindowStaysOnTopHint
        // Qt writes the window's native style anew, so a click would take the focus without this
        window.flags = flags | Qt.WindowDoesNotAcceptFocus
    }
    // While something fills the screen nothing of the bar can be seen, so the bar sleeps: its window is gone, which ends
    // all drawing, and nothing is measured or asked. Only alarms and timers, which YASB keeps itself, still wait. Under
    // a game the watcher ends too. It stays for a video or a browser, which can leave the full screen without a word.
    property bool asleep: false
    property bool deep: false
    // The game's window
    property int filler: 0
    // Whether the bar was there to come back to. With Auto Hide it is not.
    property bool seenBefore: false
    // A game's own word is taken at once. Anything else can fill the screen for a moment only.
    function screenFilled(what) {
        if (what.game) { napLater.stop(); fallAsleep(what) }
        else if (!asleep && !napLater.running) napLater.start()
        else if (asleep && deep) fallAsleep(what)
    }
    Timer { id: napLater; interval: 700; onTriggered: if (glass.cover?.full) glass.fallAsleep(glass.cover) }
    function fallAsleep(what) {
        filler = what.by ?? 0
        deep = what.game === true
        napOver.stop()
        if (!asleep) {
            const window = glass.Window.window
            seenBefore = window?.visible === true && !context.autoHide
            asleep = true
            clearHoverGap(); cancelPressVisual()
            window?.hide()
        }
        // What it still had to say is not for the next
        if (deep) { watcherReturn.stop(); restartWatcher.stop(); ++watcherGeneration; if (wallpaperWatcher.running) wallpaperWatcher.kill() }
    }
    // Asks the watcher whether the screen is still full
    function lookAgain() {
        if (!asleep || !deep) return
        ++watcherGeneration
        restartWatcher.restart()
        napOver.restart()
    }
    // It says so within a second or two, later while the game keeps the PC busy. Without an answer the bar comes back.
    Timer { id: napOver; interval: 15000; onTriggered: if (glass.asleep && glass.deep) glass.wake() }
    function wake() {
        napLater.stop(); napOver.stop()
        if (!asleep) return
        asleep = false
        deep = false
        filler = 0
        if (!context.autoHide && seenBefore) { keepOnTop(); glass.Window.window?.show() }
        updateLens()
        wakeBlur.restart()
        if (!wallpaperWatcher.running) restartWatcher.restart()
    }
    // Windows tells of every change of the window in front, but not when the same window only becomes smaller, as a
    // game does that goes from full screen to a window. Its size is asked for that.
    Loader {
        id: gameWatch
        active: glass.asleep && glass.deep
        sourceComponent: Optical.GameWatch {
            screenName: glass.screenName
            filler: glass.filler
            cleared: glass.smallYetFull
            onGone: glass.lookAgain()
            onShrunk: glass.wake()
            onUnsure: size => { glass.smallYetFull = size; glass.lookAgain() }
        }
    }
    // A window the watcher called full although it looks smaller than the screen from here
    property string smallYetFull: ""
    Connections {
        target: glass.Window.window
        function onVisibleChanged() {
            // YASB can show it again, as when the pointer comes to the edge with Auto Hide. It stays gone under a game.
            if (glass.Window.window.visible) { if (glass.asleep) Qt.callLater(() => { if (glass.asleep) glass.Window.window.hide() }); return }
            if (glass.asleep) return
            if (glass.context.autoHide) Qt.callLater(glass.keepOnTop)
            else if (autoHideEnded.running) Qt.callLater(glass.comeBack)
        }
    }
    // YASB shows the bar when Auto Hide is turned off, but not if the bar is just sliding away: it still counts as
    // shown then, and stays hidden for good once the slide ends. The menu's click can fall in that moment.
    Connections {
        target: glass.context
        function onAutoHideChanged() { if (glass.context.autoHide) autoHideEnded.stop(); else autoHideEnded.restart() }
    }
    Timer { id: autoHideEnded; interval: 1000 }
    function comeBack() {
        if (asleep) seenBefore = true
        else if (!context.autoHide) glass.Window.window?.show()
    }
    // Auto Hide needs the bar's window on the screen
    Timer { id: autoHideStart; interval: 1500; onTriggered: glass.context.autoHide = true }
    Component.onDestruction: {
        if (barShadow) { barShadow.close(); barShadow.destroy() }
        BarPrefs.leave(glass)
        windowLens?.destroy()
        drop?.destroy()
        if (savePrefs.running) writePrefs()
    }
    function keyPart(s) {
        // Bounded keys: even long geometry keys never become filesystem path components.
        if (!s) return ""
        let a = 2166136261, b = 5381
        for (let i = 0; i < s.length; ++i) {
            const u = s.charCodeAt(i)
            a = Math.imul(a ^ u, 16777619)
            b = Math.imul(b, 33) ^ u
        }
        return (a >>> 0).toString(16) + "-" + (b >>> 0).toString(16)
    }
    readonly property int monitorX: Screen.virtualX
    readonly property int monitorY: Screen.virtualY
    property int watcherGeneration: 0
    property int textureRevision: 0
    property int textureMade: 0
    readonly property string cacheFile: {
        const n = keyPart(name), m = keyPart(geometryKey)
        if (!n || !m) return ""
        return opticalData.file("optics/" + n + "/" + m + "/glass.png")
    }
    readonly property string watcherPath: decodeURIComponent(Qt.resolvedUrl("optical-glass/watch-wallpaper.ps1").toString().replace(/^file:\/\/\//, ""))
    readonly property int logicalW: Screen.width
    readonly property int logicalH: Screen.height
    readonly property int barOriginX: Window.window ? Math.round(Window.window.x + x - Screen.virtualX) : 0
    readonly property int barOriginY: Window.window ? Math.round(Window.window.y + y - Screen.virtualY) : 0
    // Auto Hide slides the window, but its glass is made for the place where the bar rests
    property int restOriginY: 0
    readonly property bool resting: !context.autoHide
    onBarOriginYChanged: if (resting) restOriginY = barOriginY
    onRestingChanged: if (resting) restOriginY = barOriginY
    readonly property string geometryKey: [name, monitorX, monitorY, logicalW, logicalH, Screen.devicePixelRatio, barOriginX, restOriginY, Math.round(width), Math.round(height), matched].join("|")
    onGeometryKeyChanged: if (readyForOptics) {
        ++watcherGeneration
        ++textureRevision
        textureAvailable = false
        cover = null
        Optical.Edge.tell(Screen.virtualX, Screen.virtualY, { windows: null })
        textureMade = 0
        watcherLosses = 0
        watcherReturn.stop()
        restartWatcher.restart()
    }
    property bool readyForOptics: false
    Component.onCompleted: {
        readyForOptics = true
        Optical.Edge.light = edgePanel
        Optical.Edge.strip = edgeStrip
        keepMenus()
        restartWatcher.restart()
        BarPrefs.join(glass)
        tintPanels()
        adoptWidgets()
        if (prefs.autoHideAtStart && !context.autoHide) autoHideStart.start()
    }
    // YASB's Process stops its own child at destruction. A geometry change is debounced,
    // so dragging or DPI/rotation changes do not create many renderer processes.
    Timer {
        id: restartWatcher
        interval: 360
        onTriggered: {
            if (wallpaperWatcher.running) { wallpaperWatcher.kill(); restartWatcher.restart(); return }
            if (glass.matched && glass.cacheFile && glass.logicalW > 0 && glass.logicalH > 0) wallpaperWatcher.run()
        }
    }
    readonly property real insetX: 8*(1-docked)
    readonly property real insetY: 2*(1-docked)
    radius: 0
    padding: Math.round(22-11*docked)
    topPadding: 0
    bottomPadding: 0
    spacing: prefs.spacing
    color: "transparent"
    border.width: 0
    // Live glass is clear, and only the capsules the text sits on are frosted
    readonly property bool clearGlass: liveGlass && matched
    // Behind a full-screen window Windows stops drawing the blur, and afterwards it can keep the old one until
    // a window under it changes. The lens is one: it comes under the bar for a moment, with nothing in it.
    property bool wakingBlur: false
    readonly property bool behindFullScreen: asleep || cover?.full === true
    onBehindFullScreenChanged: if (behindFullScreen) loseIsland(); else { wakeBlur.restart(); updateLens() }
    Timer {
        id: wakeBlur
        interval: glass.wakingBlur ? 120 : 250
        onTriggered: { glass.wakingBlur = !glass.wakingBlur; if (glass.wakingBlur) restart() }
    }
    // Docked to a maximized window the bar has no capsules, so there all of it is frosted
    opacity: asleep ? 0 : 1
    backdropShapes: asleep ? [] : flat ? [{x:0,y:0,width:width,height:height,radius:0}]
        : clearGlass ? [].concat(...Array.from(slots, slot => groupRects(slot))).map(r => {
            return { x: r.x, y: r.y, width: r.width, height: r.height, radius: r.height/2 }
        })
        : [{x:8,y:2,width:Math.max(1,width-16),height:Math.max(1,height-4),radius:15}]
    // The window under the bar, bent at the glass's edge. It is a window of its own, so it has no parent here:
    // YASB would take it for an open popup of the bar and never hide the bar.
    property var windowLens: null
    // Once made it stays: a new one has to be sorted under the bar, which would show
    readonly property bool lensWanted: prefs.liveGlass && matched && readyForOptics && cover !== null
        && (glass.Window.window?.flags & Qt.WindowStaysOnTopHint) !== 0
    onLensWantedChanged: Qt.callLater(updateLens)
    // YASB puts the bar behind a full-screen window, where the lens must not stay in front of it
    readonly property var lensUnder: settled && !flat && (context.autoHide || !cover.full) ? cover : null
    function updateLens() {
        // It would bring the bar up in front of a game that YASB just put it behind: a game that changes the resolution
        // has the bar look at everything anew, a moment after it opened
        if (behindFullScreen || lensWanted === (windowLens !== null)) return
        if (!lensWanted) {
            const old = windowLens
            windowLens = null
            old.close(); old.destroy()
            return
        }
        const made = Qt.createComponent(Qt.resolvedUrl("optical-glass/LiveLens.qml"))
        if (made.status !== Component.Ready) { console.warn("LiquidYASB lens: " + made.errorString()); return }
        windowLens = made.createObject(null, { glass: glass, under: Qt.binding(() => glass.lensUnder), waking: Qt.binding(() => glass.wakingBlur),
            restY: Qt.binding(() => Math.round((glass.restOriginY + 2) * Screen.devicePixelRatio)) })
        windowLens.show()
        // The new window came up in front of the bar
        keepOnTop()
    }

    Process {
        id: wallpaperWatcher
        command: [Environment.value("SystemRoot") + "/System32/WindowsPowerShell/v1.0/powershell.exe",
            "-NoLogo","-NoProfile","-NonInteractive","-WindowStyle","Hidden",
            "-ExecutionPolicy","Bypass","-File",glass.watcherPath,"-CacheFile",glass.cacheFile,
            "-MonitorX",String(glass.monitorX),"-MonitorY",String(glass.monitorY),
            "-Generation",String(glass.watcherGeneration),
            "-LogicalWidth",String(glass.logicalW),"-LogicalHeight",String(glass.logicalH),
            "-BarWidth",String(Math.round(glass.width)),"-BarHeight",String(Math.round(glass.height)),
            "-BarX",String(glass.barOriginX),"-BarY",String(glass.restOriginY),
            "-Edge",glass.edgeBar ? "1" : "0","-Strip",glass.edgeStrip ? "1" : "0"]
        shell: false
        interval: 0
        timeout: 0
        format: "jsonLines"
        onReceived: value => {
            // Ignore the previous process even if the layout returns to its original position.
            if (!value || value.generation !== glass.watcherGeneration) return
            if (value.status === "windows") {
                glass.cover = value
                Optical.Edge.tell(Screen.virtualX, Screen.virtualY, { windows: value.wins ?? null })
                if (value.full) glass.screenFilled(value)
                else { napLater.stop(); glass.wake() }
                return
            }
            if (value.status === "media") { glass.mediaSession.acceptState(value); return }
            if (value.status === "devices") { glass.bluetoothHere = value.bluetooth; glass.wifiRadio = value.wifi; return }
            if (value.status === "ready") watcherSteady.start()
            // The wallpaper as the screen shows it, for the strip along a panel's edge
            if (value.status === "ready" || value.status === "unavailable")
                Optical.Edge.tell(Screen.virtualX, Screen.virtualY, { picture: value.status === "ready" && glass.edgeStrip && value.glass
                    ? value.glass.replace(/glass\.png$/, "screen.jpg") + "?v=" + (value.made ?? 0) : "" })
            // After a game the picture is still the one from before
            if (value.status === "ready" && glass.textureAvailable && value.made && value.made === glass.textureMade) return
            const revision = ++glass.textureRevision
            glass.textureMade = value.made ?? 0
            if (value.status === "ready" && value.glass && value.compact) {
                glass.systemMotion = value.motion !== false
                glass.wallpaperTone = /^#[0-9a-f]{6}$/.test(value.tone ?? "") ? value.tone : ""
                glass.wallpaperLight = value.light ?? -1
                glass.barLight = value.barLight ?? -1
                lens.source = ""; compact.source = ""
                Qt.callLater(() => {
                    if (revision !== glass.textureRevision || value.generation !== glass.watcherGeneration) return
                    lens.source = value.glass; compact.source = value.compact
                    glass.textureAvailable = true
                })
            } else { glass.textureAvailable = false }
        }
        onFailed: error => glass.watcherEnded()
        onFinished: code => glass.watcherEnded()
    }
    // The watcher runs as long as the bar. If it ends by itself it is started again, later each time and three
    // times at most, and the picture it made stays until then. One that ran for a minute counts as sound.
    property int watcherLosses: 0
    Timer { id: watcherSteady; interval: 60000; onTriggered: glass.watcherLosses = 0 }
    Timer { id: watcherReturn; interval: 1000*Math.pow(4, glass.watcherLosses); onTriggered: { ++glass.watcherLosses; restartWatcher.restart() } }
    function watcherEnded() {
        watcherSteady.stop()
        // A game has the screen: it was ended on purpose, and looks again when the window in front changes
        if (asleep && deep) return
        // One that ends under a video cannot tell when that is over
        if (asleep) wake()
        cover = null
        Optical.Edge.tell(Screen.virtualX, Screen.virtualY, { windows: null })
        // Stopped on purpose for a new place of the bar, which starts the next one
        if (restartWatcher.running || watcherReturn.running) return
        // What the ended one still had to say is not for the next
        ++watcherGeneration
        if (watcherLosses < 3) { watcherReturn.start(); return }
        ++textureRevision
        textureAvailable = false
    }
    Optical.Shadow {
        parent: glass.background
        width: glass.width; height: glass.height
        body: Qt.rect(glass.insetX, glass.insetY, glass.width - 2*glass.insetX, glass.height - 2*glass.insetY)
        radius: body.height/2
        soft: glass.shadowSoft; drop: glass.shadowDrop; strength: glass.edgeBar && glass.matched ? glass.shadowStrength : 0
        ends: glass.edge === "bottom" ? Qt.point(0, 2) : Qt.point(2, 0)
        opacity: 1 - glass.docked
    }
    Rectangle {
        parent: glass.background
        x: glass.insetX; y: glass.insetY
        width: Math.max(1, glass.width-2*x)
        height: Math.max(1, glass.height-2*y)
        radius: 15*(1-glass.docked)
        color: glass.theme.bar.background
        visible: !liveLens.visible && (!glass.textured || lens.status !== Image.Ready || compact.status !== Image.Ready)
    }
    // The glass over live content. The same light as refresh-glass.ps1 bakes into the wallpaper texture, laid over
    // the bent window as a dark and a white layer. Drawn once for each size, so a video behind it costs the bar nothing.
    Item {
        parent: glass.background
        x: glass.coverLeft; width: glass.coverRight - x
        height: glass.height
        clip: true
        Canvas {
            id: liveLens
            x: glass.insetX - parent.x; y: glass.insetY
            // Not from x, which also holds how far the clip around it begins from the bar's end
            width: Math.max(1, glass.width-2*glass.insetX)
            height: Math.max(1, glass.height-2*y)
            visible: glass.liveGlass && glass.matched
            // The texture darkens each pixel by its own brightness, 0.10 to 0.53. A window's pixels cannot be read
            // here, so one value has to serve dark and light windows alike
            readonly property real dim: 0.22
            onVisibleChanged: if (visible) requestPaint()
            onAvailableChanged: requestPaint()
            onPaint: {
                const c = getContext("2d")
                if (!c || width < 8 || height < 8) return
                c.reset()
                const s = Screen.devicePixelRatio, w = Math.round(width*s), h = Math.round(height*s), r = h/2*(1-glass.docked)
                const smooth = (a, b, x) => { const t = Math.max(0, Math.min(1, (x-a)/(b-a))); return t*t*(3-2*t) }
                const cell = (px, py, across) => {
                    // Away from the round ends the nearest edge is straight above or below
                    const ex = px < r ? px-r : px > w-r ? px-(w-r) : 0, up = py < h/2, ey = up ? Math.min(0, py-r) : Math.max(0, py-(h-r))
                    const round = ex !== 0 && ey !== 0, far = Math.hypot(ex, ey)
                    const inside = round ? r-far : up ? py : h-py, aa = 1-smooth(-0.45, 0.65, -inside)
                    if (aa < 0.002) return
                    const gx = round ? ex/far : 0, gy = round ? ey/far : up ? -1 : 1
                    const facing = Math.max(0, Math.min(1, -0.40*gx-0.92*gy)), opposite = Math.max(0, Math.min(1, 0.40*gx+0.92*gy))
                    let light, shade = 0
                    if (glass.edgeBar) {
                        const u = inside/s, ridge = Math.exp(-Math.pow((u-1.35)/0.8, 2))
                        shade = 0.30*Math.exp(-Math.pow((u-0.3)/0.9, 2))
                        light = 0.46*ridge*Math.pow(facing, 2.1) + 0.24*ridge*Math.pow(opposite, 3.2)
                            + 0.055*Math.exp(-Math.pow((u-2.8)/1.9, 2))*facing
                    } else {
                        const rim = Math.exp(-Math.pow((inside-0.65)/0.85, 2))
                        light = 0.29*rim*Math.pow(facing, 2.1) + 0.12*rim*Math.pow(opposite, 3.2)
                            + 0.045*Math.exp(-Math.pow((inside-2.2)/1.8, 2))*facing
                    }
                    const left = (px-0.5)/s, top = (py-0.5)/s
                    c.fillStyle = Qt.rgba(11/255, 20/255, 32/255, dim*aa)
                    c.fillRect(left, top, across/s, 1/s)
                    if (shade > 0.002) {
                        c.fillStyle = Qt.rgba(0, 0, 0, shade*aa)
                        c.fillRect(left, top, across/s, 1/s)
                    }
                    if (light < 0.002) return
                    c.fillStyle = Qt.rgba(1, 1, 1, light*aa)
                    c.fillRect(left, top, across/s, 1/s)
                }
                const end = Math.min(Math.ceil(h/2), Math.floor(w/2))
                for (let y = 0; y < h; ++y) {
                    for (let x = 0; x < end; ++x) { cell(x+0.5, y+0.5, 1); cell(w-x-0.5, y+0.5, 1) }
                    if (w > 2*end) cell(end+0.5, y+0.5, w-2*end)
                }
            }
            Connections {
                target: glass
                function onDockedChanged() { if (liveLens.visible) liveLens.requestPaint() }
                function onEdgeBarChanged() { if (liveLens.visible) liveLens.requestPaint() }
            }
        }
    }

    Image {
        id: lens
        parent: glass.background
        x: glass.insetX; y: glass.insetY
        width: Math.max(1, glass.width-2*x)
        height: Math.max(1, glass.height-2*y)
        source: ""
        fillMode: Image.Stretch
        smooth: true
        cache: false
        opacity: (1-glass.docked)*glass.wallpaperShare
        visible: glass.matched && glass.textureAvailable && status === Image.Ready && opacity>0
    }
    Repeater {
        parent: glass.background
        model: glass.settled && glass.textureAvailable && glass.matched && !glass.flat ? glass.gaps : []
        delegate: Item {
            required property var modelData
            parent: glass.background
            x: modelData[0]; width: modelData[1] - x
            height: glass.height
            clip: true
            Image {
                x: lens.x - parent.x; y: lens.y
                width: lens.width; height: lens.height
                source: lens.source
                fillMode: Image.Stretch
                smooth: true
                cache: false
            }
        }
    }
    Image {
        id: compact
        parent: glass.background
        anchors.fill: parent
        source: ""
        fillMode: Image.Stretch
        smooth: true
        cache: false
        opacity: glass.docked*glass.wallpaperShare
        visible: glass.matched && glass.textureAvailable && status === Image.Ready && opacity>0
    }
    Rectangle {
        parent: glass.background
        // Items that name their parent are not stacked in the order written here, so without this the
        // wallpaper's picture covers it. The capsules follow at 1.
        z: 0.5
        x: glass.insetX; y: glass.insetY
        width: Math.max(1, glass.width-2*x)
        height: Math.max(1, glass.height-2*y)
        radius: 15*(1-glass.docked)
        color: Qt.alpha("#000000", glass.barShade)
        visible: glass.barShade > 0
    }
    // The chosen colour lies over the darkness, so it keeps its strength on dark glass
    Rectangle {
        parent: glass.background
        z: 0.6
        x: glass.insetX; y: glass.insetY
        width: Math.max(1, glass.width-2*x)
        height: Math.max(1, glass.height-2*y)
        radius: 15*(1-glass.docked)
        color: Qt.alpha(glass.tone, glass.prefs.highContrast ? Math.min(0.06, glass.toneStrength) : glass.toneStrength)
        visible: glass.toneStrength > 0
    }
    // Both group capsules and hover highlights use the same bar-local coordinates.
    readonly property real groupHeight: Math.min(26, Math.max(0,height-8))
    readonly property real hoverHeight: Math.max(0, groupHeight-4)
    readonly property real groupPad: 7
    readonly property real hoverPad: 3

    // A widget that stands alone stays outside the glass, which then ends before it and goes on after it
    function standsAlone(child) { return child?.item?.standsAlone === true }
    function groupRects(slot) {
        const rects = widgetRects(slot)
        if (slot !== centerSlot || islandShare <= 0) return rects
        const from = rects[0] ?? Qt.rect(width/2, (height-groupHeight)/2, 0, groupHeight), last = rects[rects.length-1] ?? from
        const start = from.x + (last.x + last.width - from.x)/2, wide = last.x + last.width - from.x
        const now = Math.max(groupHeight, wide + (islandWidth-wide)*islandShare)
        return [Qt.rect(start - now/2, from.y, now, from.height)]
    }
    function widgetRects(slot) {
        const from = leftPadding + slot.x + slot.contentStart, runs = []
        const glassOf = (start, end) => Qt.rect(from + start - groupPad, (height-groupHeight)/2, end - start + groupPad*2, groupHeight)
        if (!(slot.contentLength > 0)) return []
        const shown = vertical ? [] : Array.from(slot.content.children).filter(child => child.visible && child.width > 1).sort((a, b) => a.x - b.x)
        if (!shown.some(child => standsAlone(child))) return [glassOf(0, slot.contentLength)]
        let run = null
        for (const child of shown) {
            if (standsAlone(child)) { run = null; continue }
            if (!run) { run = { start: child.x, end: 0 }; runs.push(run) }
            run.end = child.x + child.width
        }
        return runs.map(run => glassOf(run.start, run.end))
    }
    // The glass a widget sits on
    function groupRect(slot, child) {
        const groups = groupRects(slot)
        return groups.find(r => child && widgetRect(slot, child).x < r.x + r.width) ?? groups[0] ?? Qt.rect(0, 0, 0, 0)
    }
    function widgetRect(slot, child) {
        return Qt.rect(leftPadding + slot.x + slot.contentStart + child.x,
                       topPadding + slot.y + child.y,
                       child.width, child.height)
    }
    function isClockLens(child,depth) {
        if(!child)return false
        if(child.liquidClockLens===true)return true
        if(depth<=0)return false
        for(const item of child.children)
            if(isClockLens(item,depth-1))return true
        return false
    }
    function highlightRect(slot, child) {
        const r = widgetRect(slot, child)
        const h=isClockLens(child,2) ? Math.min(24,groupHeight-1) : hoverHeight
        return Qt.rect(r.x-hoverPad, (height-h)/2,
                       r.width+2*hoverPad, h)
    }

    Repeater {
        parent: glass.background
        // Two for each slot: one widget at most stands alone, and it can part the glass in two
        model: 6
        delegate: Rectangle {
            required property int index
            readonly property rect bounds: glass.groupRects([glass.leftSlot, glass.centerSlot, glass.rightSlot][index >> 1])[index % 2] ?? Qt.rect(0, 0, 0, 0)
            z: 1
            x: bounds.x
            y: bounds.y
            width: bounds.width
            height: bounds.height
            radius: height/2
            // The text sits on these, so over live content they keep it readable above a white page
            color: Qt.alpha("#0d1522", Math.max(glass.prefs.highContrast ? 0.70 : 0, glass.capsuleShade))
            border.width: 1
            border.color: Qt.alpha("#ffffff",0.10)
            opacity: 1-glass.docked
            visible: bounds.width>0 && opacity>0
        }
    }

    HoverHandler {
        id: barPointer
        // Without this, the Bar's default content alias makes the handler's
        // coordinates relative to its padded content area, not the whole bar.
        parent: glass
        target: null
        blocking: false
        onHoveredChanged: if (!hovered) glass.clearHoverGap()
        onPointChanged: if (glass.gapHeld && !glass.hoverHit && !glass.nearLens(glass.lensTo,point.position)) glass.clearHoverGap()
    }
    readonly property var hoverHit: barPointer.hovered ? hitAt(barPointer.point.position) : null
    function hitAt(p) {
        if (p.y < glass.insetY || p.y >= glass.height-glass.insetY) return null
        for (const slot of glass.slots) {
            if (islandOn && slot === centerSlot) continue
            for (const child of slot.content.children) {
                // The light runs over the glass, and one that stands alone has none
                if (!child.visible || child.width <= 1 || child.height <= 1 || standsAlone(child)) continue
                const r = glass.widgetRect(slot, child)
                if (p.x >= r.x && p.x < r.x+r.width && p.y >= r.y && p.y < r.y+r.height)
                    return { widget: child, slot: slot }
            }
        }
        return null
    }
    readonly property rect hoverTarget: hoverHit
        ? glass.highlightRect(hoverHit.slot, hoverHit.widget)
        : Qt.rect(0,0,0,0)
    property var lastHoverSlot: null
    property Item lastHoverWidget: null
    property Item pressOwner: null
    property var pressSlot: null
    property point pressStart: Qt.point(0,0)
    property point pressLast: Qt.point(0,0)
    readonly property bool pressOwnerValid: pressOwner!==null && pressOwner.visible && pressOwner.enabled
    function validatePressOwner() {
        if(!pressOwnerValid && (pressHeld || Math.abs(pressPhase)>0.001))cancelPressVisual()
    }
    // Do not mutate a dependency from inside its binding evaluation.
    onPressOwnerValidChanged: Qt.callLater(glass.validatePressOwner)
    onVisibleChanged: if(!visible && (pressOwner || pressHeld))cancelPressVisual()
    readonly property rect paintedLens: pressOwner ? pressLensRect(movingLens,pressPhase,
        pressSlot ? groupRect(pressSlot,pressOwner) : Qt.rect(0,0,width,height)) : movingLens
    // A decorative, owner-captured gel press. No item, label or hit target scales.
    function pressLensRect(base,phase,limit) {
        phase=Math.max(-1,Math.min(1,phase))
        if(Math.abs(phase)<0.0001 || base.width<2 || base.height<2) return base
        const squeeze=Math.min(4,Math.max(2,base.height*0.11))
        const spread=Math.min(3,Math.max(2,base.width*0.06))
        const pop=Math.min(base.height>=23.5 && base.height<=24.5 ? 1 : 2,Math.max(1.5,base.height*0.075))
        const dw=phase>=0 ? phase*spread : phase*1.1
        const dh=phase>=0 ? -phase*squeeze : -phase*pop
        const x=Math.max(limit.x,base.x-dw/2)
        const y=Math.max(limit.y,base.y-dh/2)
        const right=Math.min(limit.x+limit.width,base.x+base.width+dw/2)
        const bottom=Math.min(limit.y+limit.height,base.y+base.height+dh/2)
        return Qt.rect(x,y,Math.max(0,right-x),Math.max(0,bottom-y))
    }
    property bool pressHeld: false
    property real pressPhase: 0
    readonly property bool ownsPressLens: pressOwnerValid && (pressHeld || pressRebound.running)
    readonly property real pressEnergy: Math.max(pressHeld ? 0.72 : 0, Math.abs(pressPhase))
    Optical.Move {
        id: pressSqueeze
        target: glass; name: "pressPhase"; to: 1
        duration: 70; curve: Easing.OutCubic
    }
    SequentialAnimation {
        id: pressRebound
        Optical.Move { inner: true; target: glass; name: "pressPhase"; to: -1; duration: 75; curve: Easing.OutCubic }
        Optical.Move { inner: true; target: glass; name: "pressPhase"; to: 0; duration: 125; curve: Easing.OutCubic }
        onStopped: Optical.Motion.halt(glass, "pressPhase")
        onFinished: if (!pressHeld) pressOwner=null
    }
    function beginPressVisual() {
        pressSqueeze.stop(); pressRebound.stop()
        pressHeld=true
        if(reducedMotion) pressPhase=0
        else {
            // Rapid re-press begins from the currently rendered shape.
            pressSqueeze.start()
        }
    }
    function endPressVisual() {
        if(!pressHeld)return
        pressHeld=false
        pressSqueeze.stop(); pressRebound.stop()
        if(reducedMotion) {pressPhase=0;pressOwner=null}
        else pressRebound.start()
    }
    function cancelPressVisual() {
        pressSqueeze.stop();pressRebound.stop()
        pressHeld=false;pressPhase=0;pressOwner=null
    }
    function movedBeyondPress(start,point) {
        return Math.hypot(start.x-point.x,start.y-point.y)>10
    }

    function barClickAt(item,p) {
        if(!item || !item.visible || !item.enabled || item.opacity<0.04)return false
        const inside=item.contains(item.mapFromItem(glass,p.x,p.y))
        if(item.clip && !inside)return false
        if(item.opticalSlider===true || (item as T.Slider) || (item as T.TextField))return false
        for(let i=item.children.length-1;i>=0;i--)
            if(barClickAt(item.children[i],p))return true
        if(!inside)return false
        if(item as T.AbstractButton)return true
        const area=item as MouseArea
        if(area && (area.acceptedButtons & Qt.LeftButton) && area.cursorShape!==Qt.SizeAllCursor && !area.drag.target)return true
        for(const obj of item.data)
            if(obj instanceof TapHandler && obj.enabled && (obj.acceptedButtons & Qt.LeftButton))return true
        return false
    }
    function beginBarPress(p) {
        const hit=hitAt(p)
        const eligible=!!hit && hit.widget.enabled && barClickAt(hit.widget,p)
        if(!eligible){cancelPressVisual();return}
        if(pressOwner && pressOwner!==hit.widget)cancelPressVisual()
        pressOwner=hit.widget;pressSlot=hit.slot;pressStart=p;pressLast=p
        const rect=highlightRect(hit.slot,hit.widget)
        lensTravel.stop();lensFrom=rect;lensTo=rect;lensProgress=1
        beginPressVisual()
    }
    function maintainBarPress(p,ending) {
        if(!pressOwner)return
        const hit=hitAt(p)
        if(!pressOwnerValid || !hit || hit.widget!==pressOwner || hit.slot!==pressSlot || movedBeyondPress(pressStart,p)) {
            cancelPressVisual();return
        }
        pressLast=p
        if(ending)endPressVisual()
    }
    // Qt delivers pointer events front-to-back. Observe before the child
    // MouseArea/TapHandler can take the exclusive grab, but never take one
    // ourselves. This transparent pane has no MouseArea or click action.
    Item {
        id: pressPane
        parent: glass
        anchors.fill: parent
        z: 10000
        PointHandler {
            id: barPressPointer
            target: null
            acceptedButtons: Qt.LeftButton
            onActiveChanged: if(active) glass.beginBarPress(point.position); else glass.maintainBarPress(glass.pressLast,true)
            // Qt resets handlerPoint to (0,0) when inactive. Retain the last
            // pressed position; local pane coordinates are bar coordinates.
            onPointChanged: if(active && glass.pressHeld && (point.pressedButtons & Qt.LeftButton)) glass.maintainBarPress(point.position,false)
            onCanceled: glass.cancelPressVisual()
        }
    }

    // Adjacent controls share a lens, not a second click target. Geometry is
    // evaluated in local logical pixels; distant controls must never sweep.
    function sameLensRect(a,b) {
        return Math.abs(a.x-b.x)<0.05 && Math.abs(a.y-b.y)<0.05
            && Math.abs(a.width-b.width)<0.05 && Math.abs(a.height-b.height)<0.05
    }
    function adjacentLens(a,b) {
        if (a.width<2 || a.height<2 || b.width<2 || b.height<2) return false
        const dx=Math.abs(a.x+a.width/2-b.x-b.width/2)
        const dy=Math.abs(a.y+a.height/2-b.y-b.height/2)
        const ox=Math.min(a.x+a.width,b.x+b.width)-Math.max(a.x,b.x)
        const oy=Math.min(a.y+a.height,b.y+b.height)-Math.max(a.y,b.y)
        // Edge gap and proportional cross-overlap, not a fixed centre cutoff:
        // the Control Center's two ~161 px tiles are legitimate neighbours.
        const maxX=Math.min(260,(a.width+b.width)*0.5+16)
        const maxY=Math.min(260,(a.height+b.height)*0.5+16)
        return (dx>0.5 && dx<=maxX && ox>=-14 && oy>=Math.min(a.height,b.height)*0.72)
            || (dy>0.5 && dy<=maxY && oy>=-14 && ox>=Math.min(a.width,b.width)*0.72)
    }
    function lensBetween(a,b,t) {
        t=Math.max(0,Math.min(1,t))
        const u=t*(0.25+t*(2.25-1.5*t))
        const cx=a.x+(b.x-a.x)*u, cy=a.y+(b.y-a.y)*u
        const w=a.width+(b.width-a.width)*u, h=a.height+(b.height-a.height)*u
        const dx=b.x+b.width/2-a.x-a.width/2, dy=b.y+b.height/2-a.y-a.height/2
        const maxPull=Math.min(7,Math.max(4,Math.min(a.height,b.height)*0.085))
        const pull=Math.min(maxPull,Math.hypot(dx,dy)*0.15)*Math.sin(Math.PI*t)
        // Stretch along the direction of travel; strictly bounded by the
        // union of the departing and arriving controls, without overshoot.
        const x=Math.max(Math.min(a.x,b.x),cx+(Math.abs(dx)>=Math.abs(dy)&&dx<0?-pull:0))
        const y=Math.max(Math.min(a.y,b.y),cy+(Math.abs(dy)>Math.abs(dx)&&dy<0?-pull:0))
        const right=Math.min(Math.max(a.x+a.width,b.x+b.width),cx+w+(Math.abs(dx)>=Math.abs(dy)&&dx>0?pull:0))
        const bottom=Math.min(Math.max(a.y+a.height,b.y+b.height),cy+h+(Math.abs(dy)>Math.abs(dx)&&dy>0?pull:0))
        return Qt.rect(x,y,Math.max(0,right-x),Math.max(0,bottom-y))
    }
    function nearLens(rect,p) {
        if(rect.width<2 || rect.height<2) return false
        const dx=Math.max(rect.x-p.x,0,p.x-rect.x-rect.width)
        const dy=Math.max(rect.y-p.y,0,p.y-rect.y-rect.height)
        return Math.hypot(dx,dy)<=14
    }
    function minorRetarget(a,b) {
        return Math.max(Math.abs(a.x-b.x),Math.abs(a.y-b.y),
            Math.abs(a.width-b.width),Math.abs(a.height-b.height))<=4
    }
    property bool gapHeld: false
    readonly property real lensEnergy: reducedMotion ? 0 : Math.sin(Math.PI*lensProgress)
    property rect lensFrom: Qt.rect(0,0,0,0)
    property rect lensTo: Qt.rect(0,0,0,0)
    property real lensProgress: 1
    readonly property rect movingLens: lensBetween(lensFrom,lensTo,lensProgress)
    Optical.Move {
        id: lensTravel
        target: glass
        name: "lensProgress"
        from: 0; to: 1; duration: 215
        // Geometry easing is calculated once in lensBetween.
        curve: Easing.Linear
    }
    function placeLens(rect, glide, followMinor) {
        if (sameLensRect(lensTo,rect)) return
        if (followMinor && lensTravel.running && minorRetarget(lensTo,rect)) {
            // A hovered tile animates its own scale; do not interrupt the
            // lens on every geometry notification from that animation.
            lensTo=rect
            return
        }
        const start=movingLens
        const old=lensTo
        lensTravel.stop()
        if (glide && adjacentLens(old,rect) &&
                (adjacentLens(start,rect) || minorRetarget(start,rect))) {
            lensFrom=start; lensTo=rect; lensProgress=0
            lensTravel.start()
        } else {
            lensFrom=rect; lensTo=rect; lensProgress=1
        }
    }
    onReducedMotionChanged: if (reducedMotion) {
        lensTravel.stop(); lensFrom=lensTo; lensProgress=1
        clearHoverGap()
        cancelPressVisual()
    }

    function clearHoverGap() {
        gapBridge.stop(); gapHeld=false
        lastHoverSlot=null; lastHoverWidget=null
    }
    Timer {
        id: gapBridge
        interval: 65; repeat: false
        onTriggered: glass.clearHoverGap()
    }
    onHoverTargetChanged: {
        // A native click may open a popup and withdraw bar hover during release.
        // Actual drags/leave while held are handled by the passive point
        // stream; a valid released pop is allowed to finish once (200 ms).
        if(pressOwner && hoverHit && (hoverHit.widget!==pressOwner || hoverHit.slot!==pressSlot))cancelPressVisual()
        if (!hoverHit) {
            if (!reducedMotion && barPointer.hovered && lastHoverWidget &&
                    nearLens(lensTo,barPointer.point.position)) {
                if (!gapHeld) {gapHeld=true; gapBridge.start()}
            } else clearHoverGap()
            return
        }
        const next=hoverHit
        const same=lastHoverWidget===next.widget
        const glide=!glass.reducedMotion && glass.prefs.hoverLight && (gapHeld || hoverGlow.opacity>0.2) &&
            lastHoverSlot===next.slot && !same
        gapBridge.stop(); gapHeld=false
        placeLens(hoverTarget,glide,same)
        lastHoverSlot=next.slot; lastHoverWidget=next.widget
    }

    ShaderEffect {
        id: lightGlass
        readonly property bool usable: GraphicsInfo.api !== GraphicsInfo.Software && status !== ShaderEffect.Error
        readonly property Image picture: glass.docked > 0.5 ? compact : lens
        parent: glass.background
        z: 3
        x: hoverGlow.x; y: hoverGlow.y; width: hoverGlow.width; height: hoverGlow.height
        opacity: hoverGlow.opacity
        visible: hoverGlow.shown && usable
        property Item wallpaper: picture
        property real radius: height/2
        property real fluid: 0
        property real press: 0
        readonly property size size: Qt.size(width, height)
        readonly property point light: Qt.point(Math.max(0, Math.min(width, hoverGlow.lightX)), Math.max(0, Math.min(height, hoverGlow.lightY)))
        readonly property size imageSize: Qt.size(picture.width, picture.height)
        readonly property point imageOffset: Qt.point(x - picture.x, y - picture.y)
        readonly property real e: hoverGlow.fluidEnergy
        readonly property real p: hoverGlow.pressEnergy
        readonly property vector4d shine: Qt.vector4d(Math.max(23, Math.min(68, width*0.65)), 0.19+0.075*e+0.04*p, 0.09, 0.015)
        readonly property vector4d rim: Qt.vector4d(Math.max(18, Math.min(45, width*0.7)), Math.min(0.9, 0.47+0.28*e+0.17*p), 0.19+0.09*e, 0.015)
        readonly property vector4d shape: Qt.vector4d(0.32, 1.1+0.35*e+0.8*p, !glass.reducedMotion && glass.textured && picture.status === Image.Ready ? 0.34 : 0, 1)
        readonly property vector2d lift: Qt.vector2d(3, 6)
        fragmentShader: "optical-glass/light.frag.qsb"
    }
    Canvas {
        id: hoverGlow
        parent: glass.background
        z: 3
        x: glass.paintedLens.x
        y: glass.paintedLens.y
        width: glass.paintedLens.width
        height: glass.paintedLens.height
        opacity: glowGlide.value
        Optical.Glide {
            id: glowGlide
            goal: !glass.prefs.hoverLight ? 0 : glass.hoverHit || glass.ownsPressLens ? 1 : glass.gapHeld ? 0.68 : 0
            duration: glass.reducedMotion ? 0 : 105; curve: Easing.OutCubic
        }
        readonly property bool shown: opacity > 0.001 && width > 0 && glass.prefs.hoverLight
        visible: shown && !lightGlass.usable
        onShownChanged: followLight()
        antialiasing: true
        // The light trails the pointer. A Behavior would keep the whole window rendering at the
        // display's rate (200 Hz here) for as long as the pointer moves, so ease it in 16 ms steps.
        readonly property real targetX: !glass.reducedMotion && glass.ownsPressLens ? Math.max(0,Math.min(width,glass.pressLast.x-x)) :
            (glass.hoverHit || glass.gapHeld) && !glass.reducedMotion ? Math.max(0,Math.min(width,barPointer.point.position.x-x)) : width/2
        readonly property real targetY: !glass.reducedMotion && glass.ownsPressLens ? Math.max(0,Math.min(height,glass.pressLast.y-y)) :
            (glass.hoverHit || glass.gapHeld) && !glass.reducedMotion ? Math.max(0,Math.min(height,barPointer.point.position.y-y)) : height/2
        property real lightX: 0
        property real lightY: 0
        // How far the light trails, taken per step so pointer events alone never repaint
        property real lightLag: 0
        function followLight() {
            if (!shown || glass.reducedMotion) { lightPacer.stop(); lightX = targetX; lightY = targetY; lightLag = 0 }
            else if (!lightPacer.running) lightPacer.start()
        }
        onTargetXChanged: followLight()
        onTargetYChanged: followLight()
        Optical.Pacer {
            id: lightPacer
            onBeat: {
                const dx = hoverGlow.targetX-hoverGlow.lightX, dy = hoverGlow.targetY-hoverGlow.lightY
                const done = Math.abs(dx) < 0.25 && Math.abs(dy) < 0.25
                hoverGlow.lightX = done ? hoverGlow.targetX : hoverGlow.lightX+dx*0.32
                hoverGlow.lightY = done ? hoverGlow.targetY : hoverGlow.lightY+dy*0.32
                hoverGlow.lightLag = Math.hypot(hoverGlow.targetX-hoverGlow.lightX,hoverGlow.targetY-hoverGlow.lightY)
                if (done) stop()
            }
        }
        readonly property real fluidEnergy: glass.reducedMotion || !(glass.hoverHit || glass.gapHeld) ? 0 :
            Math.max(glass.lensEnergy,Math.min(0.72,lightLag/22))
        readonly property real pressEnergy: glass.pressEnergy
        onPressEnergyChanged: if (visible) requestPaint()
        onFluidEnergyChanged: if (visible) requestPaint()
        onLightXChanged: if (visible) requestPaint()
        onLightYChanged: if (visible) requestPaint()
        onXChanged: if (visible) requestPaint()
        onYChanged: if (visible) requestPaint()
        onWidthChanged: if (visible) requestPaint()
        onHeightChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onAvailableChanged: if (available && visible) requestPaint()
        Connections {
            target: glass
            function onDockedChanged() { if (hoverGlow.visible) hoverGlow.requestPaint() }
        }

        onPaint: {
            const c = getContext("2d")
            if (!c || width < 2 || height < 2) return
            c.reset()
            c.clearRect(0,0,width,height)
            const w = width, h = height, r = h/2
            const px = Math.max(0,Math.min(w,lightX))
            const py = Math.max(0,Math.min(h,lightY))
            c.save()
            c.beginPath()
            c.roundedRect(0.5,0.5,w-1,h-1,r-0.5,r-0.5)
            c.clip()
            // Re-use the wallpaper texture, not a screenshot. Each scanline
            // bends at the rounded lens rim and magnifies the material subtly.
            const image = glass.docked > 0.5 ? compact : lens
            if (!glass.reducedMotion && glass.textured && image.status === Image.Ready) {
                const sx = image.sourceSize.width / image.width
                const sy = image.sourceSize.height / image.height
                c.globalAlpha = 0.34
                for (let row=0; row<h; row+=2) {
                    const t = (row+1-h/2)/(h/2)
                    const bend = 0.07 + 0.11*Math.pow(Math.abs(t),3)
                    const sw = Math.max(1,w*(1-bend)*sx)
                    // A fractional final row can round to a null QImage source rectangle.
                    const sh = Math.max(1,Math.min(2,h-row)*sy*0.90)
                    const ox = Math.max(0,Math.min(image.sourceSize.width-sw,(x-image.x+w*bend/2+(px-w/2)*0.035)*sx))
                    const oy = Math.max(0,Math.min(image.sourceSize.height-sh,(y-image.y+h/2+(row-h/2)*0.90)*sy))
                    c.drawImage(image,ox,oy,sw,sh,0,row,w,Math.min(2,h-row))
                }
                c.globalAlpha = 1
            }
            // A nearly transparent body; the localized specular light, rather
            // than a uniform white outline, communicates the glass surface.
            const shine = c.createRadialGradient(px,py-3,0,px,py-3,Math.max(23,Math.min(68,w*0.65)))
            shine.addColorStop(0,"rgba(255,255,255,"+(0.19+0.075*fluidEnergy+0.04*pressEnergy)+")")
            shine.addColorStop(0.32,"rgba(255,255,255,0.09)")
            shine.addColorStop(1,"rgba(255,255,255,0.015)")
            c.fillStyle = shine
            c.fillRect(0,0,w,h)
            const lower = c.createLinearGradient(0,0,0,h)
            lower.addColorStop(0,"rgba(255,255,255,0.045)")
            lower.addColorStop(0.6,"rgba(255,255,255,0)")
            lower.addColorStop(1,"rgba(0,0,0,0.085)")
            c.fillStyle = lower
            c.fillRect(0,0,w,h)
            c.restore()
            c.beginPath()
            c.roundedRect(0.65,0.65,w-1.3,h-1.3,r-0.65,r-0.65)
            const rim = c.createRadialGradient(px,Math.max(-4,py-6),0,px,Math.max(-4,py-6),Math.max(18,Math.min(45,w*0.7)))
            rim.addColorStop(0,"rgba(255,255,255,"+Math.min(0.90,0.47+0.28*fluidEnergy+0.17*pressEnergy)+")")
            rim.addColorStop(0.5,"rgba(255,255,255,"+(0.19+0.09*fluidEnergy)+")")
            rim.addColorStop(1,"rgba(255,255,255,0.015)")
            c.lineWidth = 1.1+0.35*fluidEnergy+0.80*pressEnergy
            c.strokeStyle = rim
            c.stroke()
        }
    }
}
