import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../bus"

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        property var folders: {
            if (ControlBus.wallpaperFolder && ControlBus.wallpaperFolder.length > 0)
                return [ControlBus.wallpaperFolder]
            try {
                return [FileStore.resolve("%USERPROFILE%/Pictures/Wallpapers")]
            } catch (e) {
                return []
            }
        }
        property var animations: ["circle", "slide_top", "diamond", "split"]
        property var runAfter: []

        property bool showInBar: ControlBus.wallpapersShowInBar     // false = hidden on bar, opens via hotkey only
        property string icon: "wallpaper"
        property int iconSize: theme.bar.iconFont.pixelSize
        property string hotkey: "alt+e"
        property string hotkeyScreen: "active"

        // Slices & layout (tuned for 1280x800)
        property int thumbnailWidth: 650   // Crisp for 360x202 cards, fast GPU upload
        property int sliceWidth: 480       // Width of each slice card
        property int sliceHeight: 270      // Height of each slice card (16:9)
        property real sliceSkew: -0.14     // Editorial slanted slices
        property real selectedScale: 1.24  // Focus without crowding neighbours
        property int sliceSpacing: -10     // Slight overlap keeps the carousel compact
        property int gridColumns: 4        // Grid mode: 4 columns fit 1280x800 cleanly
        property bool startInGrid: false
        property bool singleClickApply: true

        // Popup shape & animation
        property int popupRadius: 0        // Full-screen gallery surface
        property int slideDuration: 300

        // Adaptive Matugen theming: extract a Material You palette from the
        // current wallpaper and apply it live to the shared theme.
        // Re-generates immediately when a wallpaper is applied, on startup
        // (instantly from cache, then checked in background), and on this
        // lightweight re-check interval for external wallpaper changes.
        property bool adaptiveAccent: ControlBus.themeMode === "wallpaper"
        property int accentRecheckMs: 30000

        property color accentColor: theme.colors.accent
        property color textColor: theme.colors.text
        property color placeholderColor: Qt.alpha("#808080", 0.3)

        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }

    property string lastAnimation: ""
    property bool gridMode: settings.startInGrid
    property string activePath: ""
    property bool suppressClickSpring: false

    // True infinite carousel: many virtual copies of the real image list
    readonly property int realCount: (library.images || []).length
    readonly property int loopCopies: 12          // enough runway with fewer repeated delegates
    readonly property int virtualCount: realCount > 0 ? realCount * loopCopies : 0
    readonly property int middleStart: realCount > 0 ? realCount * Math.floor(loopCopies / 2) : 0

    function realIndex(virtualIdx) {
        if (realCount <= 0) return 0
        return ((virtualIdx % realCount) + realCount) % realCount
    }

    function goToIndex(delta) {
        // delta is relative step from current
        if (realCount <= 0) return
        let next = sliceList.currentIndex + delta
        // Keep inside a safe middle band; recenter by five sets when near edges
        if (next < realCount * 2) {
            next += realCount * 5
            sliceList.highlightMoveDuration = 0
            sliceList.currentIndex = next
            sliceList.highlightMoveDuration = root.settings.slideDuration
        } else if (next > virtualCount - realCount * 3) {
            next -= realCount * 5
            sliceList.highlightMoveDuration = 0
            sliceList.currentIndex = next
            sliceList.highlightMoveDuration = root.settings.slideDuration
        } else {
            sliceList.currentIndex = next
        }
        gridView.currentIndex = realIndex(sliceList.currentIndex)
    }

    function jumpToReal(realIdx) {
        if (realCount <= 0) return
        const target = middleStart + realIdx
        sliceList.highlightMoveDuration = 0
        sliceList.currentIndex = target
        sliceList.positionViewAtIndex(target, ListView.Center)
        sliceList.highlightMoveDuration = root.settings.slideDuration
        gridView.currentIndex = realIdx
    }

    visible: settings.showInBar
    implicitWidth: settings.showInBar ? barBtn.implicitWidth : 0
    implicitHeight: settings.showInBar ? barBtn.implicitHeight : 0

    Component.onDestruction: popup.hide()

    function pickRandomAnimation() {
        const pool = settings.animations
        if (!pool || pool.length === 0) return ""
        if (pool.length === 1) return pool[0]
        const candidates = pool.filter(a => a !== lastAnimation)
        const chosen = candidates[Math.floor(Math.random() * candidates.length)]
        lastAnimation = chosen
        return chosen
    }

    function applyWallpaper(path) {
        if (!path) return
        if (root.settings.adaptiveAccent)
            root.applyMatugenForWallpaper(path, false)
        library.animation = pickRandomAnimation()
        library.setWallpaper(path)
    }

    function applyRandomWallpaper() {
        const list = library.images || []
        if (list.length === 0) return
        const idx = Math.floor(Math.random() * list.length)
        root.jumpToReal(idx)
        gridView.currentIndex = idx
        applyWallpaper(list[idx].path)
    }

    function syncActiveIndex() {
        const list = library.images || []
        const activeIdx = library.currentIndex(bar.screenName)
        if (activeIdx >= 0 && activeIdx < list.length) {
            activePath = list[activeIdx].path
            if (root.realIndex(sliceList.currentIndex) !== activeIdx || sliceList.currentIndex < 0)
                root.jumpToReal(activeIdx)
            gridView.currentIndex = activeIdx
            gridView.positionViewAtIndex(activeIdx, GridView.Center)
        }
    }

    function updatePopupGeometry() {
        popup.width = Screen.width
        popup.height = gridMode
            ? Math.min(Math.round(Screen.height * 0.58), 490)
            : Math.ceil(settings.sliceHeight * settings.selectedScale) + 84

        // Full width, vertically centered on the current monitor
        popup.x = Screen.virtualX
        popup.y = Math.round(Screen.virtualY + (Screen.height - popup.height) / 2)
    }

    // Periodically sync folder in background when closed so newly added
    // wallpapers appear automatically without slowing down Alt+E.
    Timer {
        id: folderWatchTimer
        interval: 20000
        repeat: true
        running: !popup.visible
        onTriggered: library.refresh()
    }

    function togglePopup() {
        try {
            if (popup.visible) {
                popup.close()
                return
            }
            library.refresh()
            updatePopupGeometry()
            popup.open()
            syncActiveIndex()
            Qt.callLater(root.syncActiveIndex)
            galleryScope.forceActiveFocus()
        } catch (e) {
            // A failure here (bad screen geometry, unreadable folders) must
            // never leave the gallery half-open or throw into the hotkey.
            console.warn("Wallpapers: could not open the gallery:", e)
            try { popup.close() } catch (ignored) { }
        }
    }

    WallpaperLibrary {
        id: library
        folders: root.settings.folders
        onImagesChanged: {
            root.syncActiveIndex()
            if (root.settings.adaptiveAccent)
                Qt.callLater(root.preCacheMissingWallpapers)
        }
        onCurrentChanged: root.syncActiveIndex()
        onWallpaperSet: path => {
            root.activePath = path
            if (root.settings.adaptiveAccent)
                root.applyMatugenForWallpaper(path, true)
            if (root.settings.runAfter && root.settings.runAfter.length > 0) {
                const escaped = path.replace(/"/g, '\\"')
                afterProc.command = root.settings.runAfter
                    .map(cmd => cmd.replace(/\{image\}/g, escaped))
                    .join(" && ")
                afterProc.run()
            }
        }
    }

    Process {
        id: afterProc
        shell: true
    }

    // Runs matugen-theme.ps1 silently via wscript.exe (GUI subsystem, zero console
    // flash/flicker). Previously generated palettes are cached per wallpaper in
    // matugen-cache.json and applied in-memory in 0 ms without spawning any process.
    // Both files live in this addon's data folder (ControlBus.dataFile);
    // pre-1.1 copies in the shared %LOCALAPPDATA%\\YASB folder are read once
    // and carried over, so existing palettes survive the move.
    readonly property string matugenPalettePath: ControlBus.dataFile("matugen-palette.json")
    readonly property string matugenCachePath: ControlBus.dataFile("matugen-cache.json")

    // Reads a Matugen file from the data folder, falling back to the
    // pre-1.1 shared location and carrying its content over once.
    function readMatugenFile(path: string, legacyPath: string): string {
        try {
            const raw = FileStore.read(path)
            if (raw && String(raw).trim().length > 0)
                return String(raw)
        } catch (e) { }
        try {
            const legacy = FileStore.read(legacyPath)
            if (legacy && String(legacy).trim().length > 0) {
                try { FileStore.write(path, String(legacy)) } catch (e) { }
                return String(legacy)
            }
        } catch (e) { }
        return ""
    }
    property string matugenScriptPath: ""
    property string hiddenRunnerPath: ""
    property var paletteCache: ({})
    property string lastAppliedPaletteJson: ""
    property string lastHandledWallpaper: ""
    property bool accentInitialized: false

    function normalizeWallpaperKey(path) {
        return (path || "").replace(/\//g, "\\").trim().toLowerCase()
    }

    function loadPaletteCache() {
        try {
            const raw = root.readMatugenFile(root.matugenCachePath, "%LOCALAPPDATA%\\YASB\\matugen-cache.json")
            if (raw && raw.trim().length > 0) {
                const parsed = JSON.parse(raw.trim())
                if (parsed && typeof parsed === "object")
                    root.paletteCache = parsed
            }
        } catch (e) {
            console.warn("Wallpapers: failed to read Matugen cache:", e)
        }
    }

    function applyPaletteJson(rawText) {
        if (!settings.adaptiveAccent || !accentInitialized)
            return
        const trimmed = (rawText || "").trim()
        if (trimmed.length === 0 || trimmed === root.lastAppliedPaletteJson)
            return
        try {
            const parsed = JSON.parse(trimmed)
            if (parsed && parsed.primary) {
                root.lastAppliedPaletteJson = trimmed
                ControlBus.matugenPalette = parsed
                ControlBus.applyAppearanceAll()
            }
        } catch (e) {
            console.warn("Wallpapers: failed to parse Matugen palette:", e)
        }
    }

    function applyMatugenForWallpaper(path, fromWallpaperSet) {
        if (!settings.adaptiveAccent || !accentInitialized || !path)
            return
        const key = normalizeWallpaperKey(path)
        if (fromWallpaperSet && root.lastHandledWallpaper === key)
            return
        root.lastHandledWallpaper = key

        const entry = root.paletteCache ? root.paletteCache[key] : null
        if (entry && entry.colors && entry.colors.primary) {
            const jsonStr = JSON.stringify(entry.colors)
            if (jsonStr !== root.lastAppliedPaletteJson) {
                root.lastAppliedPaletteJson = jsonStr
                ControlBus.matugenPalette = entry.colors
                ControlBus.applyAppearanceAll()
                try { FileStore.write(root.matugenPalettePath, jsonStr) } catch (ignored) {}
            }
            return
        }

        if (root.hiddenRunnerPath.length > 0 && root.matugenScriptPath.length > 0) {
            matugenApplyProc.command = [
                "wscript.exe", "//B", "//Nologo", root.hiddenRunnerPath,
                "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
                "-File", root.matugenScriptPath, "-WallpaperPath", path, "-Force"
            ]
            matugenApplyProc.run()
        }
    }

    function preCacheMissingWallpapers() {
        if (!settings.adaptiveAccent || !accentInitialized)
            return
        if (root.hiddenRunnerPath.length === 0 || root.matugenScriptPath.length === 0)
            return
        if (matugenPreCacheProc.running)
            return
        const list = library.images || []
        if (list.length === 0)
            return

        let hasMissing = false
        for (let i = 0; i < list.length; i++) {
            const p = list[i] && list[i].path ? list[i].path : ""
            if (!p) continue
            const key = normalizeWallpaperKey(p)
            const entry = root.paletteCache ? root.paletteCache[key] : null
            if (!entry || !entry.colors || !entry.colors.primary) {
                hasMissing = true
                break
            }
        }
        if (!hasMissing)
            return

        const foldersArg = (root.settings.folders || []).join(";")
        if (!foldersArg)
            return
        matugenPreCacheProc.command = [
            "wscript.exe", "//B", "//Nologo", root.hiddenRunnerPath,
            "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
            "-File", root.matugenScriptPath, "-PreCacheFolder", foldersArg
        ]
        matugenPreCacheProc.run()
    }

    function syncMatugenFromDisk() {
        root.loadPaletteCache()
        try {
            const raw = root.readMatugenFile(root.matugenPalettePath, "%LOCALAPPDATA%\\YASB\\matugen-palette.json")
            root.applyPaletteJson(raw)
        } catch (e) {
            console.warn("Wallpapers: failed to read Matugen palette:", e)
        }
    }

    Connections {
        target: root.theme
        function onDarkChanged() {
            if (root.settings.adaptiveAccent && ControlBus.matugenPalette)
                ControlBus.applyAppearanceAll()
        }
    }

    Process {
        id: matugenRunner

        format: "text"
        interval: root.settings.adaptiveAccent ? root.settings.accentRecheckMs : 0
        timeout: 20000
        onFinished: root.syncMatugenFromDisk()
        onFailed: error => console.warn("Wallpapers: Matugen check failed:", error)
    }

    Process {
        id: matugenApplyProc

        format: "text"
        timeout: 20000
        onFinished: root.syncMatugenFromDisk()
        onFailed: error => console.warn("Wallpapers: Matugen apply failed:", error)
    }

    Process {
        id: matugenPreCacheProc

        format: "text"
        timeout: 180000
        onFinished: root.loadPaletteCache()
        onFailed: error => console.warn("Wallpapers: Matugen pre-cache failed:", error)
    }

    Component.onCompleted: {
        // Everything the Matugen integration needs is assembled here, wrapped so a
        // bad path or missing file can never stop the widget from loading.
        try {
            root.matugenScriptPath = FileStore.resolve(Qt.resolvedUrl("matugen-theme.ps1"))
            root.hiddenRunnerPath = FileStore.resolve(Qt.resolvedUrl("run-hidden.vbs"))
            matugenRunner.command = [
                "wscript.exe", "//B", "//Nologo", root.hiddenRunnerPath,
                "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
                "-File", root.matugenScriptPath
            ]
        } catch (e) {
            console.warn("Wallpapers: could not resolve Matugen runner files:", e)
        }
        // Instant theme from the cached Matugen palette & per-wallpaper cache
        try {
            accentInitialized = true
            if (root.settings.adaptiveAccent) {
                root.loadPaletteCache()
                const cached = root.readMatugenFile(root.matugenPalettePath, "%LOCALAPPDATA%\\YASB\\matugen-palette.json")
                root.applyPaletteJson(cached)
            }
        } catch (e) {
            console.warn("Wallpapers: cached Matugen palette not applied:", e)
        }
        // Preload wallpaper library in the background so Alt+E opens
        // immediately centered on the currently applied wallpaper.
        Qt.callLater(() => library.refresh())
    }

    Hotkey {
        keys: root.settings.hotkey
        screen: root.settings.hotkeyScreen
        onActivated: root.togglePopup()
    }

    Item {
        id: barBtn
        visible: root.settings.showInBar
        implicitWidth: barIcon.implicitWidth + 8
        implicitHeight: root.bar.height

        Label {
            id: barIcon
            anchors.centerIn: parent
            text: root.settings.icon
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
            color: root.settings.textColor
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.togglePopup()
        }
    }

    BackdropPopup {
        id: popup
        property real reveal: 0

        anchor: root
        theme: root.theme
        color: "transparent"

        enter: NumberAnimation {
            target: popup
            property: "reveal"
            to: 1
            duration: root.theme.popup.openDuration
            easing.type: Easing.OutCubic
        }
        exit: NumberAnimation {
            target: popup
            property: "reveal"
            to: 0
            duration: root.theme.popup.closeDuration
            easing.type: Easing.InCubic
        }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
            } else {
                galleryScope.forceActiveFocus()
            }
        }

        // Transparent clip surface for the gallery, with a restrained
        // scrim that leaves the current desktop visible around the previews.
        Rectangle {
            id: surface
            anchors.fill: parent
            opacity: popup.reveal
            radius: root.settings.popupRadius
            color: root.theme.popup.background
            border.width: 1
            border.color: root.theme.popup.border
            clip: true

            FocusScope {
                id: galleryScope
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 40
                anchors.leftMargin: 0
                anchors.rightMargin: 0
                focus: true

                Keys.onPressed: event => {
                    const list = library.images || []
                    const count = list.length

                    if (event.key === Qt.Key_G) {
                        root.gridMode = !root.gridMode
                        root.updatePopupGeometry()
                        event.accepted = true
                        return
                    }
                    if (event.key === Qt.Key_R) {
                        root.applyRandomWallpaper()
                        event.accepted = true
                        return
                    }
                    if (count === 0) return

                    let idx = root.gridMode ? gridView.currentIndex : sliceList.currentIndex
                    const stepRow = root.gridMode ? root.settings.gridColumns : 1

                    if (event.key === Qt.Key_Left || event.key === Qt.Key_A || event.key === Qt.Key_H) {
                        if (root.gridMode) {
                            gridView.currentIndex = root.realIndex(gridView.currentIndex - 1)
                        } else {
                            root.goToIndex(-1)
                        }
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D || event.key === Qt.Key_L) {
                        if (root.gridMode) {
                            gridView.currentIndex = root.realIndex(gridView.currentIndex + 1)
                        } else {
                            root.goToIndex(1)
                        }
                    } else if (root.gridMode && (event.key === Qt.Key_Up || event.key === Qt.Key_W || event.key === Qt.Key_K)) {
                        gridView.currentIndex = root.realIndex(gridView.currentIndex - stepRow)
                    } else if (root.gridMode && (event.key === Qt.Key_Down || event.key === Qt.Key_S || event.key === Qt.Key_J)) {
                        gridView.currentIndex = root.realIndex(gridView.currentIndex + stepRow)
                    } else if (event.key === Qt.Key_Home) {
                        if (root.gridMode)
                            gridView.currentIndex = 0
                        else
                            root.jumpToReal(0)
                    } else if (event.key === Qt.Key_End) {
                        if (root.gridMode)
                            gridView.currentIndex = count - 1
                        else
                            root.jumpToReal(count - 1)
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        const realIdx = root.gridMode ? gridView.currentIndex : root.realIndex(sliceList.currentIndex)
                        if (realIdx >= 0 && realIdx < count) {
                            root.applyWallpaper(list[realIdx].path)
                        }
                        event.accepted = true
                        return
                    } else {
                        return
                    }
                    event.accepted = true
                }

                // Centered Landscape Slices Carousel
                ListView {
                    id: sliceList
                    anchors.fill: parent
                    visible: !root.gridMode
                    orientation: ListView.Horizontal
                    spacing: root.settings.sliceSpacing
                    clip: true
                    model: root.virtualCount
                    keyNavigationEnabled: false
                    preferredHighlightBegin: Math.round((width - root.settings.sliceWidth) / 2)
                    preferredHighlightEnd: Math.round((width + root.settings.sliceWidth) / 2)
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    highlightMoveDuration: root.settings.slideDuration
                    cacheBuffer: Math.max(root.settings.sliceWidth * 6, 2400)

                    WheelHandler {
                        onWheel: event => {
                            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                            if (delta === 0) return
                            root.goToIndex(delta > 0 ? -1 : 1)
                        }
                    }

                    delegate: Item {
                        id: sliceDelegate
                        required property int index

                        readonly property var modelData: (library.images && library.images.length > 0)
                            ? library.images[root.realIndex(index)]
                            : ({ path: "" })
                        readonly property bool isCurrent: ListView.isCurrentItem
                        readonly property bool isActiveWall: modelData.path === root.activePath

                        width: root.settings.sliceWidth
                        height: sliceList.height
                        z: isCurrent ? 20 : (mouseArea.containsMouse ? 10 : 1)

                        Item {
                            id: sliceCard
                            anchors.centerIn: parent
                            width: root.settings.sliceWidth
                            height: root.settings.sliceHeight
                            clip: true
                            opacity: sliceDelegate.isCurrent ? 1.0 : (mouseArea.containsMouse ? 0.92 : 0.72)
                            scale: sliceDelegate.isCurrent ? root.settings.selectedScale : (mouseArea.containsMouse ? 0.96 : 0.88)

                            Behavior on scale {
                                enabled: !root.suppressClickSpring
                                NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.65 }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                            }

                            transform: Matrix4x4 {
                                readonly property real s: root.settings.sliceSkew
                                matrix: Qt.matrix4x4(
                                    1, s, 0, -s * sliceCard.height / 2,
                                    0, 1, 0, 0,
                                    0, 0, 1, 0,
                                    0, 0, 0, 1
                                )
                            }

                            WallpaperThumbnail {
                                id: sliceThumb
                                path: sliceDelegate.modelData.path
                                size: Qt.size(
                                    root.settings.thumbnailWidth,
                                    Math.round(root.settings.thumbnailWidth * 9 / 16)
                                )
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: root.settings.placeholderColor
                                visible: thumbImg.status !== Image.Ready
                            }

                            Image {
                                id: thumbImg
                                x: -Math.abs(root.settings.sliceSkew) * sliceCard.height / 2
                                width: sliceCard.width + Math.abs(root.settings.sliceSkew) * sliceCard.height
                                height: sliceCard.height
                                source: sliceThumb.source
                                sourceSize: Qt.size(
                                    root.settings.thumbnailWidth,
                                    Math.round(root.settings.thumbnailWidth * 9 / 16)
                                )
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                smooth: true
                                mipmap: true

                                transform: Matrix4x4 {
                                    readonly property real s: root.settings.sliceSkew
                                    matrix: Qt.matrix4x4(
                                        1, -s, 0, s * sliceCard.height / 2,
                                        0, 1, 0, 0,
                                        0, 0, 1, 0,
                                        0, 0, 0, 1
                                    )
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                                antialiasing: true
                                border.width: sliceDelegate.isCurrent ? 2 : 1
                                border.color: sliceDelegate.isCurrent
                                    ? root.settings.accentColor
                                    : (sliceDelegate.isActiveWall
                                        ? Qt.alpha(root.settings.accentColor, 0.55)
                                        : Qt.alpha("#ffffff", 0.16))
                            }

                            MouseArea {
                                id: mouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    galleryScope.forceActiveFocus()
                                    root.suppressClickSpring = true
                                    sliceList.highlightMoveDuration = 0
                                    sliceList.currentIndex = sliceDelegate.index
                                    sliceList.highlightMoveDuration = root.settings.slideDuration
                                    gridView.currentIndex = root.realIndex(sliceDelegate.index)
                                    Qt.callLater(() => { root.suppressClickSpring = false })
                                    if (root.settings.singleClickApply || sliceDelegate.isCurrent)
                                        root.applyWallpaper(sliceDelegate.modelData.path)
                                }
                                onDoubleClicked: root.applyWallpaper(sliceDelegate.modelData.path)
                            }
                        }
                    }
                }

                // Optional Landscape Slices Grid (press G to toggle)
                GridView {
                    id: gridView
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    visible: root.gridMode
                    clip: true
                    model: library.images
                    keyNavigationEnabled: false
                    cellWidth: Math.floor(width / root.settings.gridColumns)
                    cellHeight: Math.round((cellWidth - 16) * 9 / 16) + 18
                    preferredHighlightBegin: Math.round((height - cellHeight) / 2)
                    preferredHighlightEnd: Math.round((height + cellHeight) / 2)
                    highlightRangeMode: GridView.ApplyRange

                    delegate: Item {
                        id: gridDelegate
                        required property var modelData
                        required property int index

                        readonly property bool isCurrent: GridView.isCurrentItem
                        width: gridView.cellWidth
                        height: gridView.cellHeight
                        z: isCurrent ? 20 : (gridMouse.containsMouse ? 10 : 1)

                        Item {
                            id: gridCard
                            anchors.centerIn: parent
                            width: gridDelegate.width - 26
                            height: gridDelegate.height - 20
                            clip: true
                            scale: gridDelegate.isCurrent ? 1.12 : (gridMouse.containsMouse ? 1.04 : 0.96)
                            opacity: gridDelegate.isCurrent ? 1.0 : 0.82

                            transform: Matrix4x4 {
                                readonly property real s: root.settings.sliceSkew * 0.65
                                matrix: Qt.matrix4x4(
                                    1, s, 0, -s * gridCard.height / 2,
                                    0, 1, 0, 0,
                                    0, 0, 1, 0,
                                    0, 0, 0, 1
                                )
                            }

                            WallpaperThumbnail {
                                id: gridThumb
                                path: gridDelegate.modelData.path
                                size: Qt.size(
                                    root.settings.thumbnailWidth,
                                    Math.round(root.settings.thumbnailWidth * 9 / 16)
                                )
                            }

                            Image {
                                x: -Math.abs(root.settings.sliceSkew * 0.65) * gridCard.height / 2
                                width: gridCard.width + Math.abs(root.settings.sliceSkew * 0.65) * gridCard.height
                                height: gridCard.height
                                source: gridThumb.source
                                sourceSize: Qt.size(
                                    root.settings.thumbnailWidth,
                                    Math.round(root.settings.thumbnailWidth * 9 / 16)
                                )
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                smooth: true
                                mipmap: true

                                transform: Matrix4x4 {
                                    readonly property real s: root.settings.sliceSkew * 0.65
                                    matrix: Qt.matrix4x4(
                                        1, -s, 0, s * gridCard.height / 2,
                                        0, 1, 0, 0,
                                        0, 0, 1, 0,
                                        0, 0, 0, 1
                                    )
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                                antialiasing: true
                                border.width: gridDelegate.isCurrent ? 2 : 1
                                border.color: gridDelegate.isCurrent
                                    ? root.settings.accentColor
                                    : Qt.alpha("#ffffff", 0.16)
                            }

                            MouseArea {
                                id: gridMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    galleryScope.forceActiveFocus()
                                    if (root.settings.singleClickApply || gridDelegate.isCurrent) {
                                        gridView.currentIndex = gridDelegate.index
                                        sliceList.currentIndex = gridDelegate.index
                                        root.applyWallpaper(gridDelegate.modelData.path)
                                    } else {
                                        gridView.currentIndex = gridDelegate.index
                                        sliceList.currentIndex = gridDelegate.index
                                    }
                                }
                                onDoubleClicked: root.applyWallpaper(gridDelegate.modelData.path)
                            }
                        }
                    }
                }
            }

            // Sleek bottom status & keybind hint bar
            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                height: 36

                readonly property var currentItem: {
                    const list = library.images || []
                    if (list.length === 0) return null
                    const idx = root.gridMode ? gridView.currentIndex : root.realIndex(sliceList.currentIndex)
                    return (idx >= 0 && idx < list.length) ? list[idx] : null
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.gridMode
                        ? "G Carousel  ·  R Random  ·  Enter Apply  ·  Esc Close"
                        : "G Grid  ·  R Random  ·  Enter Apply  ·  Esc Close"
                    color: root.theme.colors.textTertiary
                    font.family: root.theme.popup.font.family
                    font.pixelSize: 11
                }
            }
        }
    }
}
