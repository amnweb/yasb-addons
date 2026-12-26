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
    readonly property int totalPages: 6
    property bool closing: false
    property bool pendingMarkComplete: false
    property real animProgress: 0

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
    property int fontsCompleted: 0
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
                fontsCompleted = installedCount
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
            fontsCompleted = parseInt(parts[1], 10) || 0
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
        fontsCompleted = installedCount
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
        fontsCompleted = 0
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

    function fontStatusIcon(id) {
        const status = fontRecord(id).status
        if (status === "installed") return "check_circle"
        if (status === "error") return "cancel"
        if (status === "checking" || status === "downloading" || status === "installing") return "progress_activity"
        return "radio_button_unchecked"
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
            win.fontsCompleted = installedCount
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
    width: 680
    height: 520
    readonly property var targetRect: ControlBus.resolveScreenRect(Screen)
    x: Math.round(targetRect.virtualX + (targetRect.width - width) / 2)
    y: Math.round(targetRect.virtualY + (targetRect.height - height) / 2)
    title: qsTr("Welcome to YASB")

    readonly property var activeWidgets: [
        { icon: "partly_cloudy_day", name: qsTr("Weather"), desc: qsTr("Local temperature, hover summary, 5-day forecast and inline city search.") },
        { icon: "schedule", name: qsTr("Clock"), desc: qsTr("Time and date pill with hover card and click-to-open calendar.") },
        { icon: "music_note", name: qsTr("Media"), desc: qsTr("Now-playing island with artwork, playback controls, visualizer and synced lyrics.") },
        { icon: "battery_charging_full", name: qsTr("Battery"), desc: qsTr("Live battery percentage, charging pulse and compact ring popout.") },
        { icon: "apps", name: qsTr("System Tray"), desc: qsTr("Pinned and overflow tray icons with drag-to-pin support.") },
        { icon: "tune", name: qsTr("Control Center"), desc: qsTr("Wi-Fi, Bluetooth with device battery, audio, brightness, toggles and notifications.") },
        { icon: "wallpaper", name: qsTr("Wallpapers (Alt+E)"), desc: qsTr("Interactive wallpaper gallery with automatic Material You accent extraction.") },
        { icon: "touch_app", name: qsTr("Hot Corners"), desc: qsTr("Top-left scroll adjusts brightness; top-right scroll adjusts volume.") }
    ]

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

        implicitWidth: Math.max(88, btnLabel.implicitWidth + 28)
        implicitHeight: 34
        radius: 10
        opacity: enabledBtn ? 1.0 : 0.45
        color: primary
            ? (btnMouse.pressed ? Qt.alpha(win.theme.colors.accent, 0.85) : btnMouse.containsMouse ? Qt.alpha(win.theme.colors.accent, 0.92) : win.theme.colors.accent)
            : (btnMouse.pressed ? win.theme.colors.controlPressed : btnMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.control)
        border.width: primary ? 0 : 1
        border.color: win.theme.colors.controlBorder
        scale: btnMouse.pressed && enabledBtn ? 0.97 : 1.0

        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic } }

        Text {
            id: btnLabel
            anchors.centerIn: parent
            text: btn.text
            textFormat: Text.PlainText
            color: btn.primary ? win.theme.colors.textOnAccent : win.theme.colors.text
            font.family: win.theme.popup.font.family
            font.pixelSize: 12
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

        Behavior on color { ColorAnimation { duration: 240 } }

        // Draggable header
        Item {
            id: dragHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 46

            DragHandler {
                target: null
                onActiveChanged: if (active) win.startSystemMove()
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 14

                Text {
                    text: ControlBus.projectName
                    textFormat: Text.PlainText
                    color: win.theme.colors.textSecondary
                    font.family: win.theme.popup.font.family
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                // Skip button (pages 0..4)
                Rectangle {
                    visible: win.currentPage < win.totalPages - 1
                    implicitWidth: skipLbl.implicitWidth + 16
                    implicitHeight: 26
                    radius: 8
                    color: skipMouse.containsMouse ? win.theme.colors.hover : "transparent"

                    Text {
                        id: skipLbl
                        anchors.centerIn: parent
                        text: qsTr("Skip")
                        textFormat: Text.PlainText
                        color: win.theme.colors.textSecondary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: skipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.closeWizard(true)
                    }
                }

                // Close button
                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 13
                    color: closeMouse.containsMouse ? win.theme.colors.hover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "close"
                        textFormat: Text.PlainText
                        color: win.theme.colors.textSecondary
                        font.family: win.theme.popup.iconFont.family
                        font.pixelSize: 16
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
        }

        // Page container
        Item {
            id: pageContainer
            anchors.top: dragHeader.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footerBar.top
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            clip: true

            // PAGE 0: WELCOME
            Item {
                id: welcomePage
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 0 ? 1 : 0
                x: win.currentPage === 0 ? 0 : -24
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }

                Flickable {
                    id: welcomeFlickable
                    anchors.fill: parent
                    clip: true
                    contentWidth: width
                    contentHeight: Math.max(height, welcomeContent.y + welcomeContent.implicitHeight + 14)
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 6
                    }

                    ColumnLayout {
                        id: welcomeContent
                        x: 0
                        y: Math.max(10, (welcomeFlickable.height - implicitHeight) / 2)
                        width: welcomeFlickable.width
                        spacing: 18

                    Column {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: qsTr("Welcome to %1").arg(ControlBus.projectName)
                            textFormat: Text.PlainText
                            color: win.theme.colors.text
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 26
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: qsTr("A customizable desktop bar with helpful widgets, quick controls, and a look that suits you.")
                            textFormat: Text.PlainText
                            color: win.theme.colors.textSecondary
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 13
                        }
                    }

                    // Mini Bar Preview
                    WizardCard {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 32
                            spacing: 10

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Bar Preview")
                                textFormat: Text.PlainText
                                color: win.theme.colors.textTertiary
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 11
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 8

                                // Left island
                                Rectangle {
                                    height: 34
                                    implicitWidth: leftPrev.implicitWidth + 20
                                    radius: 17
                                    color: win.theme.popup.background
                                    border.width: 1
                                    border.color: win.theme.colors.border

                                    Row {
                                        id: leftPrev
                                        anchors.centerIn: parent
                                        spacing: 10

                                        Text {
                                            text: "partly_cloudy_day"
                                            color: win.theme.colors.accent
                                            font.family: win.theme.popup.iconFont.family
                                            font.pixelSize: 15
                                        }
                                        Text {
                                            text: "22°"
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            text: "12:30 PM"
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // Center island
                                Rectangle {
                                    height: 34
                                    implicitWidth: centerPrev.implicitWidth + 22
                                    radius: 17
                                    color: win.theme.popup.background
                                    border.width: 1
                                    border.color: win.theme.colors.border

                                    Row {
                                        id: centerPrev
                                        anchors.centerIn: parent
                                        spacing: 8

                                        Rectangle {
                                            width: 18; height: 18; radius: 9
                                            color: win.theme.colors.accent
                                            Text {
                                                anchors.centerIn: parent
                                                text: "music_note"
                                                color: win.theme.colors.textOnAccent
                                                font.family: win.theme.popup.iconFont.family
                                                font.pixelSize: 12
                                            }
                                        }
                                        Text {
                                            text: qsTr("Now Playing")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // Right island
                                Rectangle {
                                    height: 34
                                    implicitWidth: rightPrev.implicitWidth + 20
                                    radius: 17
                                    color: win.theme.popup.background
                                    border.width: 1
                                    border.color: win.theme.colors.border

                                    Row {
                                        id: rightPrev
                                        anchors.centerIn: parent
                                        spacing: 8

                                        Text {
                                            text: "battery_full"
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.iconFont.family
                                            font.pixelSize: 15
                                        }
                                        Text {
                                            text: "wifi"
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.iconFont.family
                                            font.pixelSize: 15
                                        }
                                        Text {
                                            text: "bluetooth"
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.iconFont.family
                                            font.pixelSize: 15
                                        }
                                        Text {
                                            text: "volume_up"
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.iconFont.family
                                            font.pixelSize: 15
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ActionButton {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Get Started")
                        primary: true
                        onClicked: win.currentPage = 1
                    }
                    }
                }
            }

            // PAGE 1: UNDERSTANDING THE BAR
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 1 ? 1 : 0
                x: win.currentPage === 1 ? 0 : (win.currentPage < 1 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    Text {
                        text: qsTr("Understanding the Bar")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: qsTr("Every interaction below is built into your desktop bar:")
                        textFormat: Text.PlainText
                        color: win.theme.colors.textSecondary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10

                        // Left Hot Corner
                        WizardCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 6

                                RowLayout {
                                    spacing: 8
                                    Text {
                                        text: "brightness_6"
                                        color: win.theme.colors.accent
                                        font.family: win.theme.popup.iconFont.family
                                        font.pixelSize: 18
                                    }
                                    Text {
                                        text: qsTr("Left Hot Corner")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: qsTr("Move your pointer to the top-left corner of the screen and scroll the mouse wheel to adjust display brightness.")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                            }
                        }

                        // Right Hot Corner
                        WizardCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 6

                                RowLayout {
                                    spacing: 8
                                    Text {
                                        text: "volume_up"
                                        color: win.theme.colors.accent
                                        font.family: win.theme.popup.iconFont.family
                                        font.pixelSize: 18
                                    }
                                    Text {
                                        text: qsTr("Right Hot Corner")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: qsTr("Move your pointer to the top-right corner of the screen and scroll the mouse wheel to adjust system volume.")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                            }
                        }

                        // Side Control Panel
                        WizardCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 6

                                RowLayout {
                                    spacing: 8
                                    Text {
                                        text: "side_navigation"
                                        color: win.theme.colors.accent
                                        font.family: win.theme.popup.iconFont.family
                                        font.pixelSize: 18
                                    }
                                    Text {
                                        text: qsTr("Side Control Panel")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: qsTr("Click the connectivity pill on the bar, hover the right screen edge, or press Alt+Shift+C to open Wi-Fi, Bluetooth, sliders, toggles, and notifications.")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                            }
                        }

                        // Hover & Click Popups
                        WizardCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 6

                                RowLayout {
                                    spacing: 8
                                    Text {
                                        text: "ads_click"
                                        color: win.theme.colors.accent
                                        font.family: win.theme.popup.iconFont.family
                                        font.pixelSize: 18
                                    }
                                    Text {
                                        text: qsTr("Hover & Click Popups")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: qsTr("Hover over Weather, Clock, Media, Battery, or Connectivity for a quick card. Click Clock for the calendar, Weather for forecast & city search, Media to play/pause, or press Alt+E for Wallpapers.")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }
            }

            // PAGE 2: WIDGETS
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 2 ? 1 : 0
                x: win.currentPage === 2 ? 0 : (win.currentPage < 2 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    Text {
                        text: qsTr("Included Widgets")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: qsTr("All widgets can be customized or toggled later in Settings.")
                        textFormat: Text.PlainText
                        color: win.theme.colors.textSecondary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: width
                        contentHeight: widgetGrid.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        GridLayout {
                            id: widgetGrid
                            width: parent.width
                            columns: 2
                            columnSpacing: 10
                            rowSpacing: 8

                            Repeater {
                                model: win.activeWidgets

                                delegate: WizardCard {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 72

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 10

                                        Rectangle {
                                            Layout.preferredWidth: 34
                                            Layout.preferredHeight: 34
                                            radius: 17
                                            color: Qt.alpha(win.theme.colors.accent, 0.16)

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.icon
                                                color: win.theme.colors.accent
                                                font.family: win.theme.popup.iconFont.family
                                                font.pixelSize: 18
                                            }
                                        }

                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 2

                                            Text {
                                                width: parent.width
                                                text: modelData.name
                                                elide: Text.ElideRight
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            Text {
                                                width: parent.width
                                                text: modelData.desc
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // PAGE 3: WEATHER SETUP
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 3 ? 1 : 0
                x: win.currentPage === 3 ? 0 : (win.currentPage < 3 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    Text {
                        text: qsTr("Weather Setup")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: qsTr("Enter your city to see local weather. You can change it anytime from the Weather widget.")
                        textFormat: Text.PlainText
                        color: win.theme.colors.textSecondary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                    }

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
                                placeholderText: qsTr("Search city (e.g. London, Tokyo, New York)")
                                placeholderTextColor: win.theme.colors.textTertiary
                                color: win.theme.colors.text
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 13
                                onAccepted: win.searchCity(text)
                            }
                        }

                        ActionButton {
                            text: win.searchingCity ? qsTr("Searching…") : qsTr("Search")
                            primary: true
                            enabledBtn: !win.searchingCity
                            onClicked: win.searchCity(cityInput.text)
                        }
                    }

                    Text {
                        visible: ControlBus.weatherCity !== ""
                        text: qsTr("Selected city: %1").arg(ControlBus.weatherCity)
                        color: win.theme.colors.accent
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    Text {
                        visible: win.searchError !== ""
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: win.searchError
                        color: win.theme.colors.warning
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: win.searchResults

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 42
                            radius: 10
                            color: ControlBus.weatherCity === modelData.label
                                ? win.theme.colors.selected
                                : (resMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.card)
                            border.width: 1
                            border.color: ControlBus.weatherCity === modelData.label
                                ? win.theme.colors.accent
                                : win.theme.colors.cardBorder

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 8

                                Text {
                                    text: "location_on"
                                    color: win.theme.colors.accent
                                    font.family: win.theme.popup.iconFont.family
                                    font.pixelSize: 16
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    elide: Text.ElideRight
                                    color: win.theme.colors.text
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 13
                                }

                                Text {
                                    visible: ControlBus.weatherCity === modelData.label
                                    text: "check"
                                    color: win.theme.colors.accent
                                    font.family: win.theme.popup.iconFont.family
                                    font.pixelSize: 16
                                }
                            }

                            MouseArea {
                                id: resMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ControlBus.setWeatherLocation(modelData.label, modelData.lat, modelData.lon)
                                }
                            }
                        }
                    }
                }
            }

            // PAGE 4: APPEARANCE & DEPENDENCIES
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 4 ? 1 : 0
                x: win.currentPage === 4 ? 0 : (win.currentPage < 4 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }

                Flickable {
                    id: appearanceFlickable
                    anchors.fill: parent
                    clip: true
                    contentWidth: width
                    contentHeight: Math.max(height, appearanceContent.implicitHeight + 16)
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 6
                    }

                    ColumnLayout {
                        id: appearanceContent
                        x: 0
                        y: 0
                        width: appearanceFlickable.width
                        spacing: 12

                    Text {
                        text: qsTr("Appearance & Dependencies")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }

                    // Required typography and icon fonts
                    WizardCard {
                        Layout.fillWidth: true
                        implicitHeight: fontsSetupColumn.implicitHeight + 24

                        ColumnLayout {
                            id: fontsSetupColumn
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 10

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                Text {
                                    text: qsTr("Typography & Icon Fonts")
                                    color: win.theme.colors.text
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: qsTr("These two fonts are required for SimplyBar’s intended typography and icons. They are installed for your Windows user only; administrator access is not required.")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 11
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: win.theme.colors.divider
                            }

                            // Google Sans status
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Text {
                                    text: win.fontStatusIcon("gs")
                                    color: win.fontStatusColor("gs")
                                    font.family: win.theme.popup.iconFont.family
                                    font.pixelSize: 18
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: qsTr("Google Sans")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: qsTr("Used for SimplyBar interface typography.")
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: qsTr("Font details ↗")
                                        color: win.theme.colors.accent
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 10
                                        font.underline: true
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openOfficialFonts()
                                        }
                                    }
                                }

                                Text {
                                    text: win.fontStatusText("gs")
                                    color: win.fontStatusColor("gs")
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    horizontalAlignment: Text.AlignRight
                                    Layout.maximumWidth: 130
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: win.theme.colors.divider
                            }

                            // Material Symbols Rounded status
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Text {
                                    text: win.fontStatusIcon("ms")
                                    color: win.fontStatusColor("ms")
                                    font.family: win.theme.popup.iconFont.family
                                    font.pixelSize: 18
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: qsTr("Material Symbols Rounded")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: qsTr("Provides the rounded icons used throughout the bar and widgets.")
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: qsTr("Font details ↗")
                                        color: win.theme.colors.accent
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 10
                                        font.underline: true
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.openMaterialSymbolsSource()
                                        }
                                    }
                                }

                                Text {
                                    text: win.fontStatusText("ms")
                                    color: win.fontStatusColor("ms")
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    horizontalAlignment: Text.AlignRight
                                    Layout.maximumWidth: 130
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: win.theme.colors.divider
                            }

                            // One dedicated action row keeps the install button clear of font details.
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Text {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: qsTr("%1 of %2 fonts installed").arg(win.fontsCompleted).arg(win.fontsTotal)
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 10
                                }

                                ActionButton {
                                    primary: true
                                    text: win.fontsStatus === "installing" ? qsTr("Installing…")
                                        : win.fontsStatus === "error" ? qsTr("Retry installation")
                                        : win.fontsStatus === "installed" || win.fontsStatus === "done" ? qsTr("Check again")
                                        : qsTr("Install fonts")
                                    enabledBtn: win.fontsStatus !== "installing" && win.fontsStatus !== "checking" && win.fontsScriptPath !== ""
                                    onClicked: {
                                        if (win.fontsStatus === "installed" || win.fontsStatus === "done")
                                            win.checkFontsInstalled()
                                        else
                                            win.installFontsAuto()
                                    }
                                }
                            }

                            // Download progress appears only while the installer is running.
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                visible: win.fontsStatus === "installing"

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 6
                                    radius: 3
                                    color: Qt.alpha(win.theme.colors.accent, 0.18)

                                    Rectangle {
                                        width: parent.width * Math.max(0.03, Math.min(1, win.fontsProgress))
                                        height: parent.height
                                        radius: 3
                                        color: win.theme.colors.accent
                                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: win.fontsMessage
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 10
                                    wrapMode: Text.WordWrap
                                }
                            }

                            // Logs remain part of the page's scrollable content.
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                visible: win.fontsLog !== ""

                                Text {
                                    text: qsTr("Installation log")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    id: fontLogText
                                    Layout.fillWidth: true
                                    text: win.fontsLog
                                    wrapMode: Text.WrapAnywhere
                                    color: win.theme.colors.textTertiary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 9
                                    textFormat: Text.PlainText
                                }
                            }
                        }
                    }

                    // Optional Wallpaper Accent helper, grouped with the font dependency above.
                    // Matugen is optional and is not bundled with SimplyBar.
                    WizardCard {
                        Layout.fillWidth: true
                        implicitHeight: matugenColumn.implicitHeight + 20

                        ColumnLayout {
                            id: matugenColumn
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: win.matugenStatus === "installed" ? "check_circle" : "info"
                                    color: win.matugenStatus === "installed" ? win.theme.colors.success : win.theme.colors.accent
                                    font.family: win.theme.popup.iconFont.family
                                    font.pixelSize: 18
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: qsTr("Matugen · Optional")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: win.matugenStatus === "checking"
                                            ? qsTr("Checking for Matugen…")
                                            : win.matugenStatus === "installed"
                                                ? qsTr("Matugen was detected. Wallpaper Accent is ready to use.")
                                                : qsTr("Matugen is optional. To use Wallpaper Accent, add matugen.exe to SimplyBar’s matugen folder. Dark and Light themes work without it.")
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 10
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Item { Layout.fillWidth: true }
                                ActionButton {
                                    visible: win.matugenStatus === "missing"
                                    text: qsTr("Get Matugen")
                                    onClicked: win.openMatugenReleases()
                                }
                            }
                        }
                    }

                    Text {
                        text: qsTr("Theme")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Repeater {
                            model: [
                                { id: "wallpaper", icon: "palette", title: qsTr("Wallpaper Accent"), desc: qsTr("Derives accent & surface tint from your wallpaper (requires Matugen).") },
                                { id: "dark", icon: "dark_mode", title: qsTr("Dark"), desc: qsTr("Deep neutral dark surfaces with consistent contrast.") },
                                { id: "light", icon: "light_mode", title: qsTr("Light"), desc: qsTr("Crisp light surfaces and dark text.") }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool selected: ControlBus.themeMode === modelData.id
                                Layout.fillWidth: true
                                Layout.preferredHeight: 118
                                radius: 14
                                color: selected ? win.theme.colors.selected : (tmMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.card)
                                border.width: selected ? 1.5 : 1
                                border.color: selected ? win.theme.colors.accent : win.theme.colors.cardBorder

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 6

                                    Text {
                                        text: modelData.icon
                                        color: selected ? win.theme.colors.accent : win.theme.colors.text
                                        font.family: win.theme.popup.iconFont.family
                                        font.pixelSize: 22
                                    }

                                    Text {
                                        text: modelData.title
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: modelData.desc
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 11
                                    }
                                }

                                MouseArea {
                                    id: tmMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlBus.setSetting("themeMode", modelData.id)
                                }
                            }
                        }
                    }

                    Text {
                        text: qsTr("Media Widget Accent")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Repeater {
                            model: [
                                { dyn: true, icon: "album", title: qsTr("Dynamic Artwork Accent"), desc: qsTr("Smoothly adapts Media controls & lyrics to the playing song's album art.") },
                                { dyn: false, icon: "format_color_fill", title: qsTr("Use System Accent"), desc: qsTr("Keeps Media controls matched to your bar's selected accent color.") }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool selected: ControlBus.mediaDynamicAccent === modelData.dyn
                                Layout.fillWidth: true
                                Layout.preferredHeight: 88
                                radius: 14
                                color: selected ? win.theme.colors.selected : (maMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.card)
                                border.width: selected ? 1.5 : 1
                                border.color: selected ? win.theme.colors.accent : win.theme.colors.cardBorder

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10

                                    Text {
                                        text: modelData.icon
                                        color: selected ? win.theme.colors.accent : win.theme.colors.text
                                        font.family: win.theme.popup.iconFont.family
                                        font.pixelSize: 22
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Text {
                                            text: modelData.title
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                        }

                                        Text {
                                            width: parent.width
                                            wrapMode: Text.WordWrap
                                            text: modelData.desc
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 11
                                        }
                                    }
                                }

                                MouseArea {
                                    id: maMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlBus.setSetting("mediaDynamicAccent", modelData.dyn)
                                }
                            }
                        }
                    }

                    }
                }
            }

            // PAGE 5: FINISH
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 5 ? 1 : 0
                x: win.currentPage === 5 ? 0 : 24
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 16

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "check_circle"
                        color: win.theme.colors.accent
                        font.family: win.theme.popup.iconFont.family
                        font.pixelSize: 40
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("You're All Set")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                    }

                    WizardCard {
                        Layout.fillWidth: true
                        implicitHeight: summaryCol.implicitHeight + 28

                        ColumnLayout {
                            id: summaryCol
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: qsTr("Weather City")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: ControlBus.weatherCity !== "" ? ControlBus.weatherCity : qsTr("Not set (set anytime in Weather)")
                                    color: win.theme.colors.text
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: qsTr("Appearance")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: ControlBus.themeMode === "wallpaper" ? qsTr("Wallpaper Accent")
                                        : ControlBus.themeMode === "dark" ? qsTr("Dark")
                                        : qsTr("Light")
                                    color: win.theme.colors.text
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: qsTr("Media Accent")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: ControlBus.mediaDynamicAccent ? qsTr("Dynamic Artwork Accent") : qsTr("System / Theme Accent")
                                    color: win.theme.colors.text
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("You can reopen this wizard and adjust your bar from Settings whenever you need.")
                        color: win.theme.colors.textTertiary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 11
                    }
                }
            }
        }

        // Footer with progress dots + Back / Continue / Finish
        Item {
            id: footerBar
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 60

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24

                ActionButton {
                    visible: win.currentPage > 0
                    text: qsTr("Back")
                    onClicked: win.currentPage = Math.max(0, win.currentPage - 1)
                }

                Item {
                    visible: win.currentPage === 0
                    implicitWidth: 88
                }

                Item { Layout.fillWidth: true }

                // Progress dots
                Row {
                    spacing: 6
                    Repeater {
                        model: win.totalPages
                        delegate: Rectangle {
                            required property int index
                            width: index === win.currentPage ? 18 : 6
                            height: 6
                            radius: 3
                            color: index === win.currentPage ? win.theme.colors.accent : Qt.alpha(win.theme.colors.text, 0.22)
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                ActionButton {
                    text: win.currentPage === win.totalPages - 1 ? qsTr("Finish") : qsTr("Continue")
                    primary: true
                    onClicked: {
                        if (win.currentPage === win.totalPages - 1)
                            win.closeWizard(true)
                        else
                            win.currentPage = Math.min(win.totalPages - 1, win.currentPage + 1)
                    }
                }
            }
        }
    }
}
