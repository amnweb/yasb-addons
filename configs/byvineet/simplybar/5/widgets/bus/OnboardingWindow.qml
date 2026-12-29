pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Common
import Yasb.Themes

Window {
    id: win

    DataFolder { id: dataFolder }
    readonly property string fontManifestPath: dataFolder.file("simplybar-fonts.txt")

    required property Theme theme

    property int currentPage: 0
    readonly property var steps: [
        { title: qsTr("Welcome"), heading: qsTr("Welcome to %1").arg(ControlBus.projectName), sub: qsTr("Set up your bar in a few short steps. Every choice can be changed later in Settings.") },
        { title: qsTr("Look"), heading: qsTr("Pick a look"), sub: qsTr("Set the colors, opacity and animation speed. Changes apply right away.") },
        { title: qsTr("Widgets"), heading: qsTr("Choose your widgets"), sub: qsTr("Switch on what you want to use.") },
        { title: qsTr("Weather & time"), heading: qsTr("Weather and time"), sub: qsTr("Tell us where you are and how you like to read the time.") },
        { title: qsTr("Shortcuts"), heading: qsTr("Keyboard shortcuts"), sub: qsTr("Optional. You can skip this step. To change one, click it and press the new keys (with Ctrl, Alt, Shift or Win).") },
        { title: qsTr("Finish"), heading: qsTr("You're all set"), sub: qsTr("Here is how to use your bar.") }
    ]
    readonly property int totalPages: steps.length

    // Icons are hidden until their font is loaded, otherwise their names show as text
    readonly property bool iconsReady: fontsStatus !== "done"
        && ["installed", "checking"].indexOf(fontRecord("ms").status) >= 0
    readonly property bool fontsReady: fontsStatus === "installed"

    function goTo(page: int) {
        currentPage = Math.max(0, Math.min(totalPages - 1, page))
    }
    property bool closing: false
    property bool pendingMarkComplete: false
    property real animProgress: 0

    readonly property var widgetList: [
        { key: "workspacesHotkey", icon: "grid_view", name: qsTr("Workspaces"), desc: qsTr("Needs Komorebi/GlazeWM"), on: "ksEnabled" },
        { key: "weatherHotkey", icon: "partly_cloudy_day", name: qsTr("Weather"), desc: qsTr("Conditions and forecast"), on: "weatherEnabled" },
        { key: "clockHotkey", icon: "schedule", name: qsTr("Clock"), desc: qsTr("Time, date and calendar"), on: "clockEnabled" },
        { key: "activeWindowHotkey", icon: "web_asset", name: qsTr("Active Window"), desc: qsTr("The focused app and its title"), on: "activeWindowEnabled" },
        { key: "mediaHotkey", icon: "music_note", name: qsTr("Media"), desc: qsTr("Player and synced lyrics"), on: "mediaEnabled" },
        { key: "systrayHotkey", icon: "apps", name: qsTr("System Tray"), desc: qsTr("Your tray icons"), on: "systrayEnabled" },
        { key: "batteryHotkey", icon: "battery_full", name: qsTr("Battery"), desc: qsTr("Charge level and alerts"), on: "batteryEnabled" },
        { key: "statusPillHotkey", icon: "wifi", name: qsTr("Connectivity"), desc: qsTr("Wi-Fi, Bluetooth and volume"), on: "controlCenterPillEnabled" },
        { key: "wallpapersHotkey", icon: "wallpaper", name: qsTr("Wallpapers"), desc: qsTr("Gallery and transitions"), on: "wallpapersEnabled" },
        { key: "controlCenterHotkey", icon: "tune", name: qsTr("Control Center"), desc: qsTr("Right-edge quick settings"), on: "controlCenterEnabled" },
        { key: "notesTodoHotkey", icon: "sticky_note_2", name: qsTr("Notes & Todo"), desc: qsTr("Left-edge notes and tasks"), on: "notesTodoEnabled" },
        { key: "performanceHotkey", icon: "monitoring", name: qsTr("Performance"), desc: qsTr("CPU, memory, network"), on: "performanceEnabled" },
        { key: "hotCornersHotkey", icon: "ads_click", name: qsTr("Hot Corners"), desc: qsTr("Scroll screen corners"), on: "hotCornersEnabled" }
    ]

    function widgetOn(key: string): bool {
        return (key in ControlBus.prefs ? ControlBus.prefs[key] : ControlBus[key]) === true
    }
    function setWidgetOn(key: string, on: bool): void {
        if (key in ControlBus.prefs)
            ControlBus.setPref(key, on)
        else
            ControlBus.setSetting(key, on)
    }
    function keyText(keys: string): string {
        return String(keys).split("+").map(p => p.charAt(0).toUpperCase() + p.slice(1)).join("+")
    }
    function hotkeyProblem(): string {
        const used = ({})
        for (const w of widgetList) {
            const keys = ControlBus[w.key]
            if (!keys)
                continue
            if (used[keys])
                return qsTr("%1 and %2 share a shortcut, so both will open.").arg(used[keys]).arg(w.name)
            used[keys] = w.name
            if (HotkeyHub.refused[w.key])
                return qsTr("Windows or another app already uses the %1 shortcut. Pick another.").arg(w.name)
        }
        return ""
    }

    // Weather search state
    property bool searchingCity: false
    property string searchError: ""
    property var searchResults: []

    // Font setup state
    property string fontsStatus: "checking"   // "checking" | "installed" | "missing" | "installing" | "done" | "error"
    property string fontsMessage: ""
    property string fontsLog: ""
    property real fontsProgress: 0          // 0.0 – 1.0
    property var fontItems: [
        { id: "gs", name: "Google Sans", status: "pending", detail: "" },
        { id: "ms", name: "Material Symbols Rounded", status: "pending", detail: "" }
    ]

    readonly property string fontsDirPath: {
        try {
            return FileStore.resolve(Qt.resolvedUrl("../../fonts"))
        } catch (e) {
            return ""
        }
    }
    readonly property string fontsScriptPath: fontsDirPath !== ""
        ? fontsDirPath.replace(/[\\/]$/, "") + "/install-fonts.ps1"
        : ""
    property string fontsActiveFont: ""
    readonly property int fontsTotal: 2

    function _setFontItemStatus(id, status, detail) {
        const next = []
        for (let i = 0; i < fontItems.length; i++) {
            const item = fontItems[i]
            if (item.id === id)
                next.push({ id: item.id, name: item.name, status: status, detail: detail || "" })
            else
                next.push(item)
        }
        fontItems = next
    }

    function _resetFontItems(status, detail) {
        const next = []
        for (let i = 0; i < fontItems.length; i++) {
            const item = fontItems[i]
            next.push({ id: item.id, name: item.name, status: status, detail: detail || "" })
        }
        fontItems = next
    }

    function checkFontsInstalled() {
        fontsStatus = "checking"
        fontsMessage = qsTr("Checking installed fonts…")
        fontsLog = ""
        fontsProgress = 0
        _resetFontItems("checking", "")
        if (fontsScriptPath === "") {
            fontsStatus = "missing"
            fontsMessage = qsTr("Could not locate the font installer in the SimplyBar folder.")
            _resetFontItems("missing", qsTr("Installer not found"))
            return
        }
        fontsCheckProc.run()
    }

    // Matugen is optional and is installed separately.
    property string matugenStatus: "checking" // "checking" | "installed" | "missing"

    readonly property string matugenDirPath: {
        try {
            return FileStore.resolve(Qt.resolvedUrl("../../matugen"))
        } catch (e) {
            return ""
        }
    }

    function checkMatugenInstalled() {
        matugenStatus = "checking"
        matugenCheckProc.run()
    }

    function openMatugenReleases() {
        Qt.openUrlExternally("https://github.com/InioX/matugen/releases")
    }

    // Frees the Search button if the city lookup never answers
    Timer {
        interval: 12000
        running: win.searchingCity
        onTriggered: {
            win.searchingCity = false
            win.searchError = qsTr("Unable to reach weather geocoding service.")
        }
    }

    Process {
        id: matugenCheckProc
        format: "text"
        command: [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$p='${win.matugenDirPath.replace(/'/g, "''")}\\matugen.exe'; ` +
            `if (Test-Path -LiteralPath $p -PathType Leaf) { '1' } else { '0' }`
        ]
        onFinished: win.matugenStatus = (String(output).trim() === "1") ? "installed" : "missing"
        onFailed: win.matugenStatus = "missing"
    }


    function appendFontLog(message) {
        const next = fontsLog ? fontsLog.split("\n") : []
        next.push(String(message))
        // Keep the log useful without allowing a long download session to grow memory.
        fontsLog = next.slice(-48).join("\n")
    }

    function handleFontInstallerLine(rawLine) {
        const line = String(rawLine || "").trim()
        if (!line)
            return

        const parts = line.split("\t")
        const event = parts[0]

        if (event === "LOG") {
            appendFontLog(parts.slice(1).join(" "))
            return
        }

        if (event === "FONT" && parts.length >= 4) {
            const id = parts[1]
            const status = parts[2]
            const detail = parts.slice(3).join(" ")
            _setFontItemStatus(id, status, detail)
            if (status === "downloading" || status === "installing" || status === "checking") {
                const item = fontItems.find(entry => entry.id === id)
                fontsActiveFont = item ? item.name : id
                fontsMessage = detail
            } else if (status === "installed") {
                const installedCount = fontItems.filter(entry => entry.status === "installed").length
                fontsProgress = installedCount / fontsTotal
                fontsActiveFont = ""
            } else if (status === "error") {
                fontsActiveFont = ""
            }
            appendFontLog((fontItems.find(entry => entry.id === id)?.name || id) + ": " + detail)
            return
        }

        if (event === "PROGRESS" && parts.length >= 3) {
            const id = parts[1]
            const percent = Math.max(0, Math.min(100, parseInt(parts[2], 10) || 0))
            const index = id === "gs" ? 0 : 1
            fontsProgress = Math.min(0.98, (index + percent / 100) / fontsTotal)
            const item = fontItems.find(entry => entry.id === id)
            fontsActiveFont = item ? item.name : id
            fontsMessage = qsTr("Downloading %1 · %2%").arg(fontsActiveFont).arg(percent)
            _setFontItemStatus(id, "downloading", qsTr("Downloading · %1%").arg(percent))
            return
        }

        if (event === "PROGRESSBYTES" && parts.length >= 3) {
            const id = parts[1]
            const index = id === "gs" ? 0 : 1
            const item = fontItems.find(entry => entry.id === id)
            fontsActiveFont = item ? item.name : id
            fontsMessage = qsTr("Downloading %1 · %2 KB received").arg(fontsActiveFont).arg(parts[2])
            fontsProgress = Math.max(fontsProgress, Math.min(0.95, (index + 0.1) / fontsTotal))
            return
        }

        if (event === "RESULT") {
            return
        }

        if (event === "FATAL") {
            appendFontLog(qsTr("Installer error: %1").arg(parts.slice(1).join(" ")))
            return
        }

        appendFontLog(line)
    }

    function finishFontInstall(exitCode) {
        // A process can fail before it reports a per-font result. Mark any unresolved
        // font as failed so the UI never leaves a misleading "Pending" state.
        for (let i = 0; i < fontItems.length; i++) {
            const item = fontItems[i]
            if (item.status !== "installed" && item.status !== "error")
                _setFontItemStatus(item.id, "error", qsTr("Installer did not complete this font."))
        }

        const installedCount = fontItems.filter(item => item.status === "installed").length
        const failedNames = fontItems.filter(item => item.status !== "installed").map(item => item.name)
        fontsActiveFont = ""

        if (installedCount === fontsTotal) {
            fontsStatus = "done"
            fontsProgress = 1
            fontsMessage = qsTr("Both fonts are installed and registered. Restart YASB to load them.")
            appendFontLog(qsTr("Installation completed successfully."))
        } else {
            fontsStatus = "error"
            fontsProgress = installedCount / fontsTotal
            fontsMessage = installedCount > 0
                ? qsTr("Installed %1 of %2 fonts. Retry to install the remaining font(s).").arg(installedCount).arg(fontsTotal)
                : qsTr("Font installation failed. Check the log below and retry.")
            if (failedNames.length > 0)
                appendFontLog(qsTr("Needs attention: %1").arg(failedNames.join(", ")))
        }
    }

    function installFontsAuto() {
        if (fontsStatus === "installing" || fontsScriptPath === "")
            return

        fontsStatus = "installing"
        fontsMessage = qsTr("Preparing Google Sans and Material Symbols Rounded…")
        fontsLog = ""
        fontsProgress = 0
        fontsActiveFont = ""
        _resetFontItems("pending", qsTr("Waiting"))
        appendFontLog(qsTr("Starting the official font installer…"))

        const cmd = [
            "powershell.exe", "-NoLogo", "-NoProfile", "-NonInteractive",
            "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", fontsScriptPath, "-Action", "Install"
        ]
        if (win.fontManifestPath !== "")
            cmd.push("-ManifestPath", win.fontManifestPath)
        fontsInstallProc.command = cmd
        fontsInstallProc.run()
    }

    function openOfficialFonts() {
        Qt.openUrlExternally("https://github.com/google/fonts/tree/main/ofl/googlesans")
    }

    function openMaterialSymbolsSource() {
        Qt.openUrlExternally("https://github.com/google/material-design-icons/tree/master/variablefont")
    }

    function fontRecord(id) {
        for (let i = 0; i < fontItems.length; i++) {
            if (fontItems[i].id === id)
                return fontItems[i]
        }
        return { id: id, name: id, status: "missing", detail: "" }
    }

    function fontStatusText(id) {
        const item = fontRecord(id)
        if (item.status === "installed") return qsTr("Installed")
        if (item.status === "missing") return qsTr("Not installed")
        if (item.status === "checking") return qsTr("Checking…")
        if (item.status === "downloading") return qsTr("Downloading…")
        if (item.status === "installing") return qsTr("Installing…")
        if (item.status === "error") return qsTr("Failed")
        return fontsStatus === "installing" ? qsTr("Waiting…") : qsTr("Not checked")
    }

    function fontStatusColor(id) {
        const status = fontRecord(id).status
        if (status === "installed") return win.theme.colors.success
        if (status === "error") return win.theme.colors.critical
        if (status === "checking" || status === "downloading" || status === "installing") return win.theme.colors.accent
        return win.theme.colors.textSecondary
    }

    Process {
        id: fontsCheckProc
        format: "text"
        timeout: 30000
        command: [
            "powershell.exe", "-NoLogo", "-NoProfile", "-NonInteractive",
            "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", win.fontsScriptPath, "-Action", "Check"
        ]
        onFinished: {
            const lines = String(output).split(/\r?\n/)
            for (let i = 0; i < lines.length; i++) {
                const parts = lines[i].split("\t")
                if (parts[0] === "FONT" && parts.length >= 4)
                    win._setFontItemStatus(parts[1], parts[2], parts.slice(3).join(" "))
            }

            const installedCount = win.fontItems.filter(item => item.status === "installed").length
            win.fontsProgress = installedCount / win.fontsTotal

            if (installedCount === win.fontsTotal) {
                win.fontsStatus = "installed"
                win.fontsMessage = qsTr("Google Sans and Material Symbols Rounded are installed and ready.")
            } else {
                const missing = win.fontItems.filter(item => item.status !== "installed").map(item => item.name)
                win.fontsStatus = "missing"
                win.fontsMessage = qsTr("Still needed: %1").arg(missing.join(", "))
            }
        }
        onFailed: function(error) {
            win.fontsStatus = "error"
            win.fontsMessage = qsTr("Could not verify installed fonts. You can still try installing them.")
            win._resetFontItems("error", qsTr("Could not verify installation status."))
            win.appendFontLog(qsTr("Font check failed: %1").arg(String(error || fontsCheckProc.error || "Unknown process error")))
        }
    }

    Process {
        id: fontsInstallProc
        format: "lines"
        timeout: 600000
        onReceived: function(value) {
            win.handleFontInstallerLine(String(value))
        }
        onFinished: function(exitCode) {
            win.finishFontInstall(exitCode)
        }
        onFailed: function(error) {
            const detail = String(error || fontsInstallProc.error || "Unknown process error")
            win.appendFontLog(qsTr("Process failed: %1").arg(detail))
            if (fontsInstallProc.errorOutput)
                win.appendFontLog(String(fontsInstallProc.errorOutput).trim())
            win.finishFontInstall(fontsInstallProc.exitCode)
        }
    }

    function openWizard() {
        currentPage = 0
        searchError = ""
        searchResults = []
        cityInput.text = ControlBus.weatherCity
        checkFontsInstalled()
        checkMatugenInstalled()
        if (visible && !closing) {
            raise()
            requestActivate()
            return
        }
        closing = false
        pendingMarkComplete = false
        closeAnim.stop()
        ControlBus.onboardingOpen = true
        show()
        raise()
        requestActivate()
        openAnim.restart()
    }

    function closeWizard(markComplete: bool) {
        if (!visible || closing)
            return
        closing = true
        HotkeyHub.paused = false
        pendingMarkComplete = markComplete
        openAnim.stop()
        closeAnim.restart()
    }

    NumberAnimation {
        id: openAnim
        target: win
        property: "animProgress"
        from: 0
        to: 1
        duration: ControlBus.motionSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: ControlBus.motionSpatialCurve
    }

    SequentialAnimation {
        id: closeAnim
        NumberAnimation {
            target: win
            property: "animProgress"
            to: 0
            duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ControlBus.motionFadeOutCurve
        }
        ScriptAction {
            script: {
                win.closing = false
                if (win.pendingMarkComplete)
                    ControlBus.completeOnboarding()
                else
                    ControlBus.onboardingOpen = false
                win.hide()
            }
        }
    }

    function searchCity(query: string) {
        const trimmed = (query || "").trim()
        if (trimmed.length < 2) {
            searchError = qsTr("Please enter at least 2 characters.")
            searchResults = []
            return
        }
        if (!ControlBus.isOnline) {
            searchError = qsTr("You're offline. Check your connection and try again — you can also set your city later in Weather.")
            searchResults = []
            return
        }
        searchingCity = true
        searchError = ""
        searchResults = []

        const req = new XMLHttpRequest()
        req.timeout = 10000
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE)
                return
            searchingCity = false
            if (req.status !== 200) {
                searchError = qsTr("Unable to reach weather geocoding service. You can set this later in Weather.")
                return
            }
            try {
                const json = JSON.parse(req.responseText)
                const list = json && json.results ? json.results : []
                if (list.length === 0) {
                    searchError = qsTr("No matching cities found for \"%1\".").arg(trimmed)
                    searchResults = []
                    return
                }
                searchResults = list.map(item => {
                    const parts = [item.name]
                    if (item.admin1 && item.admin1 !== item.name)
                        parts.push(item.admin1)
                    if (item.country)
                        parts.push(item.country)
                    return {
                        label: parts.join(", "),
                        name: item.name,
                        lat: item.latitude,
                        lon: item.longitude
                    }
                })
            } catch (e) {
                searchError = qsTr("Failed to parse location results.")
            }
        }
        req.open("GET", `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(trimmed)}&count=5&language=en&format=json`)
        req.send()
    }

    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    width: 780
    height: 560
    readonly property var targetRect: ControlBus.resolveScreenRect(Screen)
    x: Math.round(targetRect.virtualX + (targetRect.width - width) / 2)
    y: Math.round(targetRect.virtualY + (targetRect.height - height) / 2)
    title: qsTr("Welcome to %1").arg(ControlBus.projectName)

    component Label: Text {
        textFormat: Text.PlainText
        color: win.theme.colors.text
        font.family: win.theme.popup.font.family
        font.pixelSize: 13
    }

    component Hint: Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: win.theme.colors.textSecondary
        font.pixelSize: 12
    }

    component Glyph: SbGlyph {
        theme: win.theme
        visible: win.iconsReady
        color: win.theme.colors.accent
        font.pixelSize: 20
    }

    component WizardCard: Rectangle {
        radius: 14
        color: win.theme.colors.card
        border.width: 1
        border.color: win.theme.colors.cardBorder
    }

    component ActionButton: Rectangle {
        id: btn
        property string text: ""
        property bool primary: false
        property bool enabledBtn: true
        signal clicked()

        implicitWidth: Math.max(96, btnLabel.implicitWidth + 32)
        implicitHeight: 36
        radius: 10
        opacity: enabledBtn ? 1.0 : 0.45
        color: primary
            ? (btnMouse.pressed ? Qt.alpha(win.theme.colors.accent, 0.85) : btnMouse.containsMouse ? Qt.alpha(win.theme.colors.accent, 0.92) : win.theme.colors.accent)
            : (btnMouse.pressed ? win.theme.colors.controlPressed : btnMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.control)
        border.width: activeFocus ? 2 : primary ? 0 : 1
        border.color: activeFocus ? win.theme.colors.text : win.theme.colors.controlBorder
        activeFocusOnTab: enabledBtn
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: if (enabledBtn) btn.clicked()
        Keys.onReturnPressed: if (enabledBtn) btn.clicked()
        Keys.onSpacePressed: if (enabledBtn) btn.clicked()

        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

        Label {
            id: btnLabel
            anchors.centerIn: parent
            text: btn.text
            color: btn.primary ? win.theme.colors.textOnAccent : win.theme.colors.text
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            enabled: btn.enabledBtn
            hoverEnabled: true
            cursorShape: btn.enabledBtn ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btn.clicked()
        }
    }

    // A large pick-one tile
    component ChoiceTile: Rectangle {
        id: tile
        property string icon
        property string title
        property string desc
        property bool selected: false
        signal clicked()

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        implicitHeight: tileColumn.implicitHeight + 28
        radius: 14
        color: selected ? win.theme.colors.selected : tileMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.card
        border.width: selected || activeFocus ? 2 : 1
        border.color: selected || activeFocus ? win.theme.colors.accent : win.theme.colors.cardBorder
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton
        Accessible.name: title
        Accessible.checked: selected
        Accessible.onPressAction: tile.clicked()
        Keys.onReturnPressed: tile.clicked()
        Keys.onSpacePressed: tile.clicked()

        ColumnLayout {
            id: tileColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 6

            Glyph { text: tile.icon; font.pixelSize: 24 }
            Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: tile.title; font.weight: Font.DemiBold }
            Hint { text: tile.desc }
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
    }

    // One "how to use it" line on the last step
    component Tip: WizardCard {
        id: tip
        property string icon
        property string title
        property string desc

        Layout.fillWidth: true
        implicitHeight: tipRow.implicitHeight + 22

        RowLayout {
            id: tipRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 14
            spacing: 12

            Glyph { text: tip.icon }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: tip.title; font.weight: Font.DemiBold }
                Hint { text: tip.desc }
            }
        }
    }

    // A scrolling step that fades in when it is current
    component Page: Flickable {
        id: page
        required property int step
        default property alias body: column.data

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight + 8
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        visible: opacity > 0.01
        enabled: win.currentPage === step
        opacity: win.currentPage === step ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
        onEnabledChanged: if (enabled) contentY = 0
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }

        ColumnLayout {
            id: column
            width: page.width - 10
            spacing: 12
        }
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: 20
        color: Qt.alpha(win.theme.colors.background, ControlBus.surfaceOpacity)
        border.width: 1
        border.color: win.theme.colors.border
        opacity: win.animProgress
        scale: 0.95 + 0.05 * win.animProgress
        transformOrigin: Item.Center

        Behavior on color { ColorAnimation { duration: ControlBus.ms(240) } }

        // Step list
        Item {
            id: sidebar
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 200

            DragHandler {
                target: null
                onActiveChanged: if (active) win.startSystemMove()
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 4

                Label {
                    Layout.leftMargin: 8
                    Layout.topMargin: 4
                    Layout.bottomMargin: 14
                    text: ControlBus.projectName
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: win.steps
                    delegate: Rectangle {
                        id: stepRow
                        required property var modelData
                        required property int index
                        readonly property bool current: index === win.currentPage
                        readonly property bool passed: index < win.currentPage

                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 10
                        color: current ? win.theme.colors.selected : stepMouse.containsMouse ? win.theme.colors.hover : "transparent"
                        border.width: activeFocus ? 1 : 0
                        border.color: win.theme.colors.accent
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Step %1: %2").arg(index + 1).arg(modelData.title)
                        Accessible.onPressAction: win.goTo(index)
                        Keys.onReturnPressed: win.goTo(index)
                        Keys.onSpacePressed: win.goTo(index)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 10

                            Rectangle {
                                implicitWidth: 22
                                implicitHeight: 22
                                radius: 11
                                color: stepRow.current || stepRow.passed ? win.theme.colors.accent : "transparent"
                                border.width: 1
                                border.color: stepRow.current || stepRow.passed ? win.theme.colors.accent : win.theme.colors.controlBorder

                                Label {
                                    anchors.centerIn: parent
                                    text: stepRow.passed ? "✓" : stepRow.index + 1
                                    color: stepRow.current || stepRow.passed ? win.theme.colors.textOnAccent : win.theme.colors.textSecondary
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: stepRow.modelData.title
                                color: stepRow.current ? win.theme.colors.text : win.theme.colors.textSecondary
                                font.weight: stepRow.current ? Font.DemiBold : Font.Normal
                            }
                        }

                        MouseArea {
                            id: stepMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.goTo(stepRow.index)
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                ActionButton {
                    Layout.fillWidth: true
                    visible: win.currentPage < win.totalPages - 1
                    text: qsTr("Skip setup")
                    onClicked: win.closeWizard(true)
                }
            }
        }

        Rectangle {
            anchors.left: sidebar.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 14
            anchors.bottomMargin: 14
            width: 1
            color: win.theme.colors.divider
        }

        // Heading of the current step
        Item {
            id: dragHeader
            anchors.top: parent.top
            anchors.left: sidebar.right
            anchors.right: parent.right
            height: headerColumn.implicitHeight + 34

            DragHandler {
                target: null
                onActiveChanged: if (active) win.startSystemMove()
            }

            ColumnLayout {
                id: headerColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 28
                anchors.rightMargin: 54
                anchors.topMargin: 20
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: win.steps[win.currentPage].heading
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                }
                Hint { text: win.steps[win.currentPage].sub }
            }

            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 14
                width: 28
                height: 28
                radius: 14
                color: closeMouse.containsMouse ? win.theme.colors.hover : "transparent"
                Accessible.role: Accessible.Button
                Accessible.name: qsTr("Close")
                Accessible.onPressAction: win.closeWizard(true)

                // A plain character, so it shows even before the icon font is installed
                Label {
                    anchors.centerIn: parent
                    text: "✕"
                    color: win.theme.colors.textSecondary
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.closeWizard(true)
                }
            }
        }

        Item {
            anchors.top: dragHeader.bottom
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.bottom: footerBar.top
            anchors.leftMargin: 28
            anchors.rightMargin: 18

            // STEP 1: WELCOME AND FONTS
            Page {
                step: 0

                WizardCard {
                    Layout.fillWidth: true
                    implicitHeight: fontsColumn.implicitHeight + 32

                    ColumnLayout {
                        id: fontsColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 16
                        spacing: 10

                        Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: win.fontsReady ? qsTr("✓  Your fonts are ready")
                                : win.fontsStatus === "done" ? qsTr("✓  Fonts installed")
                                : win.fontsStatus === "checking" ? qsTr("Checking your fonts…")
                                : qsTr("First, install two free fonts")
                            color: win.fontsReady || win.fontsStatus === "done" ? win.theme.colors.success : win.theme.colors.text
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }

                        Hint {
                            text: win.fontsReady ? qsTr("Nothing to do here. Select Next to continue.")
                                : win.fontsStatus === "done" ? qsTr("Restart YASB to see the new text and icons. You can finish setup first.")
                                : qsTr("The bar needs them to show text and icons correctly. No administrator access is needed.")
                        }

                        Repeater {
                            model: win.fontsReady ? [] : win.fontItems
                            delegate: RowLayout {
                                id: fontRow
                                required property var modelData
                                Layout.fillWidth: true
                                Label { Layout.fillWidth: true; text: fontRow.modelData.name }
                                Label { text: win.fontStatusText(fontRow.modelData.id); color: win.fontStatusColor(fontRow.modelData.id); font.pixelSize: 12 }
                                Label {
                                    text: qsTr("About ↗")
                                    color: win.theme.colors.accent
                                    font.pixelSize: 12
                                    Layout.leftMargin: 8
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: fontRow.modelData.id === "gs" ? win.openOfficialFonts() : win.openMaterialSymbolsSource()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            visible: win.fontsStatus === "installing"
                            implicitHeight: 6
                            radius: 3
                            color: Qt.alpha(win.theme.colors.accent, 0.18)

                            Rectangle {
                                width: parent.width * Math.max(0.03, Math.min(1, win.fontsProgress))
                                height: parent.height
                                radius: 3
                                color: win.theme.colors.accent
                                Behavior on width { NumberAnimation { duration: ControlBus.ms(240); easing.type: Easing.OutCubic } }
                            }
                        }

                        Hint {
                            visible: win.fontsStatus === "installing" || win.fontsStatus === "error"
                            text: win.fontsMessage
                        }

                        ActionButton {
                            visible: !win.fontsReady && win.fontsStatus !== "done" && win.fontsStatus !== "checking"
                            primary: true
                            enabledBtn: win.fontsStatus !== "installing" && win.fontsScriptPath !== ""
                            text: win.fontsStatus === "installing" ? qsTr("Installing…")
                                : win.fontsStatus === "error" ? qsTr("Try again")
                                : qsTr("Install fonts")
                            onClicked: win.installFontsAuto()
                        }

                        // The log only matters when something went wrong
                        Hint {
                            visible: win.fontsStatus === "error" && win.fontsLog !== ""
                            text: win.fontsLog
                            wrapMode: Text.WrapAnywhere
                            color: win.theme.colors.textTertiary
                            font.pixelSize: 10
                        }
                    }
                }
            }

            // STEP 2: LOOK
            Page {
                step: 1

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Repeater {
                        model: [
                            { id: "wallpaper", icon: "palette", title: qsTr("Match wallpaper"), desc: qsTr("Colors follow your desktop picture.") },
                            { id: "dark", icon: "dark_mode", title: qsTr("Dark"), desc: qsTr("Dark background, light text.") },
                            { id: "light", icon: "light_mode", title: qsTr("Light"), desc: qsTr("Light background, dark text.") }
                        ]
                        delegate: ChoiceTile {
                            required property var modelData
                            icon: modelData.icon
                            title: modelData.title
                            desc: modelData.desc
                            selected: ControlBus.themeMode === modelData.id
                            onClicked: ControlBus.setSetting("themeMode", modelData.id)
                        }
                    }
                }

                // Only shown when the chosen look needs the extra tool
                WizardCard {
                    Layout.fillWidth: true
                    visible: ControlBus.themeMode === "wallpaper" && win.matugenStatus === "missing"
                    implicitHeight: matugenColumn.implicitHeight + 28

                    ColumnLayout {
                        id: matugenColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        spacing: 8

                        Label { text: qsTr("One extra step for Match wallpaper"); font.weight: Font.DemiBold }
                        Hint { text: qsTr("Download the free tool Matugen and put matugen.exe in the matugen folder inside SimplyBar. Or choose Dark or Light, which need nothing extra.") }

                        RowLayout {
                            spacing: 8
                            ActionButton { text: qsTr("Get Matugen"); onClicked: win.openMatugenReleases() }
                            ActionButton { text: qsTr("Check again"); onClicked: win.checkMatugenInstalled() }
                        }
                    }
                }

                Label { Layout.topMargin: 6; text: qsTr("Accent color"); font.pixelSize: 15; font.weight: Font.DemiBold }
                Hint { text: qsTr("Auto follows your wallpaper or Windows accent. Or type a hex code or pick your own color.") }

                SbAccentPicker {
                    theme: win.theme
                    value: ControlBus.customAccent
                    onPicked: hex => ControlBus.setSetting("customAccent", hex)
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Label { Layout.fillWidth: true; text: qsTr("Bar and popup opacity"); font.pixelSize: 15; font.weight: Font.DemiBold }
                    Label { text: Math.round(ControlBus.surfaceOpacity * 100) + "%"; color: win.theme.colors.textSecondary; font.pixelSize: 12 }
                }

                SbSlider {
                    theme: win.theme
                    format: v => Math.round(v * 100) + "%"
                    Layout.fillWidth: true
                    from: 0.45
                    to: 0.95
                    stepSize: 0.05
                    value: ControlBus.surfaceOpacity
                    onMoved: v => ControlBus.setSetting("surfaceOpacity", v)
                }

                SbPrefRows {
                    Layout.topMargin: 6
                    theme: win.theme
                    rows: [{ key: "motionScale", label: qsTr("Animation speed"),
                        hint: ControlBus.prefs.reduceMotion ? qsTr("Reduce motion is on in Settings, so animations are off.") : qsTr("How quickly things open and move."),
                        choices: [{ value: 0.6, label: qsTr("Fast") }, { value: 1.0, label: qsTr("Normal") }, { value: 1.35, label: qsTr("Relaxed") }] }]
                }
            }

            // STEP 3: WIDGETS
            Page {
                step: 2

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 6

                    Repeater {
                        model: win.widgetList
                        delegate: WizardCard {
                            id: cell
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 50

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Glyph { text: cell.modelData.icon; font.pixelSize: 18 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Label { Layout.fillWidth: true; elide: Text.ElideRight; text: cell.modelData.name; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    Hint { wrapMode: Text.NoWrap; elide: Text.ElideRight; text: cell.modelData.desc; font.pixelSize: 11 }
                                }
                                SbPillSwitch {
                                    theme: win.theme
                                    checked: win.widgetOn(cell.modelData.on)
                                    Accessible.name: cell.modelData.name
                                    onToggled: {
                                        win.setWidgetOn(cell.modelData.on, checked)
                                        checked = Qt.binding(() => win.widgetOn(cell.modelData.on))
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // STEP 4: WEATHER AND TIME
            Page {
                step: 3

                Label { text: qsTr("Your city"); font.weight: Font.DemiBold }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: 10
                        color: win.theme.colors.control
                        border.width: 1
                        border.color: cityInput.activeFocus ? win.theme.colors.accent : win.theme.colors.controlBorder

                        TextField {
                            id: cityInput
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            background: null
                            placeholderText: qsTr("Type a city name, e.g. London")
                            placeholderTextColor: win.theme.colors.textTertiary
                            color: win.theme.colors.text
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 13
                            onAccepted: win.searchCity(text)
                        }
                    }

                    ActionButton {
                        text: win.searchingCity ? qsTr("Searching…") : qsTr("Search")
                        enabledBtn: !win.searchingCity
                        onClicked: win.searchCity(cityInput.text)
                    }
                }

                Hint {
                    visible: win.searchError !== ""
                    text: win.searchError
                    color: win.theme.colors.warning
                }

                Hint {
                    visible: win.searchResults.length > 0
                    text: qsTr("Select your city from the list:")
                }

                Repeater {
                    model: win.searchResults
                    delegate: Rectangle {
                        id: result
                        required property var modelData
                        readonly property bool selected: ControlBus.weatherCity === modelData.label
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: 10
                        color: selected ? win.theme.colors.selected : resMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.card
                        border.width: 1
                        border.color: selected ? win.theme.colors.accent : win.theme.colors.cardBorder

                        Label {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            text: (result.selected ? "✓  " : "") + result.modelData.label
                        }

                        MouseArea {
                            id: resMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlBus.setWeatherLocation(result.modelData.label, result.modelData.lat, result.modelData.lon)
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    visible: ControlBus.weatherCity !== ""
                    text: qsTr("✓  Selected city: %1").arg(ControlBus.weatherCity)
                    color: win.theme.colors.success
                    font.weight: Font.DemiBold
                }

                SbRow {
                    theme: win.theme
                    title: qsTr("Temperature")
                    value: ControlBus.weatherUnits
                    choices: [{ value: "metric", label: qsTr("Celsius") }, { value: "imperial", label: qsTr("Fahrenheit") }]
                    onPicked: v => ControlBus.setSetting("weatherUnits", v)
                }

                SbRow {
                    theme: win.theme
                    title: qsTr("Clock")
                    value: ControlBus.clock24Hour
                    choices: [{ value: true, label: qsTr("24-hour") }, { value: false, label: qsTr("12-hour") }]
                    onPicked: v => ControlBus.setSetting("clock24Hour", v)
                }
            }

            // STEP 5: SHORTCUTS
            Page {
                step: 4

                Hint {
                    visible: text !== ""
                    text: win.hotkeyProblem()
                    color: win.theme.colors.warning
                }

                Hint { text: qsTr("Only widgets you switched on are listed. Press Esc to cancel.") }

                Repeater {
                    model: win.widgetList
                    delegate: WizardCard {
                        id: keyRow
                        required property var modelData
                        Layout.fillWidth: true
                        visible: win.widgetOn(modelData.on)
                        implicitHeight: 44

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 10

                            Glyph { text: keyRow.modelData.icon; font.pixelSize: 18 }
                            Label { Layout.fillWidth: true; elide: Text.ElideRight; text: keyRow.modelData.name }
                            SbHotkeyPicker {
                                theme: win.theme
                                value: ControlBus[keyRow.modelData.key]
                                action: keyRow.modelData.key
                                defaultValue: ({ wallpapersHotkey: "alt+e", notesTodoHotkey: "alt+shift+n", controlCenterHotkey: "alt+shift+c" })[keyRow.modelData.key] ?? ""
                                onHotkeyPicked: keys => ControlBus.setSetting(keyRow.modelData.key, keys)
                            }
                        }
                    }
                }
            }

            // STEP 6: HOW TO USE IT
            Page {
                step: 5

                Tip {
                    icon: "ads_click"
                    title: qsTr("Point and click")
                    desc: qsTr("Rest the mouse on a widget for a quick look. Click it to open more.")
                }

                Tip {
                    readonly property var actions: ({ brightness: qsTr("brightness"), volume: qsTr("volume") })
                    readonly property string leftDoes: actions[ControlBus.hotCornersLeftAction] ?? ""
                    readonly property string rightDoes: actions[ControlBus.hotCornersRightAction] ?? ""
                    visible: win.widgetOn("hotCornersEnabled") && (leftDoes !== "" || rightDoes !== "")
                    icon: "mouse"
                    title: qsTr("Scroll in the top corners")
                    desc: [leftDoes !== "" ? qsTr("Top-left changes %1.").arg(leftDoes) : "",
                           rightDoes !== "" ? qsTr("Top-right changes %1.").arg(rightDoes) : ""].filter(Boolean).join(" ")
                }

                Tip {
                    visible: win.widgetOn("controlCenterEnabled")
                    icon: "tune"
                    title: qsTr("Quick settings")
                    desc: ControlBus.controlCenterHotkey === ""
                        ? qsTr("Move the mouse to the right edge of the screen.")
                        : qsTr("Move the mouse to the right edge of the screen, or press %1.").arg(win.keyText(ControlBus.controlCenterHotkey))
                }

                Tip {
                    visible: win.widgetOn("notesTodoEnabled")
                    icon: "sticky_note_2"
                    title: qsTr("Notes and tasks")
                    desc: ControlBus.notesTodoHotkey === ""
                        ? qsTr("Open them from the left edge of the screen.")
                        : qsTr("Open them from the left edge of the screen, or press %1.").arg(win.keyText(ControlBus.notesTodoHotkey))
                }

                Tip {
                    visible: win.widgetOn("controlCenterEnabled")
                    icon: "drag_indicator"
                    title: qsTr("Make it yours")
                    desc: qsTr("Choose Arrange in Control Center to drag bar widgets and reorder its sections.")
                }

                Hint { text: qsTr("To run this setup again, open Settings and choose Open wizard.") }
            }
        }

        Item {
            id: footerBar
            anchors.bottom: parent.bottom
            anchors.left: sidebar.right
            anchors.right: parent.right
            height: 68

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 28
                anchors.rightMargin: 24

                ActionButton {
                    visible: win.currentPage > 0
                    text: qsTr("Back")
                    onClicked: win.goTo(win.currentPage - 1)
                }

                Item { Layout.fillWidth: true }

                Label {
                    Layout.rightMargin: 10
                    text: qsTr("Step %1 of %2").arg(win.currentPage + 1).arg(win.totalPages)
                    color: win.theme.colors.textTertiary
                    font.pixelSize: 12
                }

                ActionButton {
                    primary: true
                    text: win.currentPage === win.totalPages - 1 ? qsTr("Finish") : qsTr("Next")
                    onClicked: {
                        if (win.currentPage === win.totalPages - 1)
                            win.closeWizard(true)
                        else
                            win.goTo(win.currentPage + 1)
                    }
                }
            }
        }
    }
}
