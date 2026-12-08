pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes

Window {
    id: win

    required property Theme theme

    property int currentPage: 0
    readonly property int totalPages: 6

    // Weather search state
    property bool searchingCity: false
    property string searchError: ""
    property var searchResults: []

    // Font setup state
    property string fontsStatus: "checking"   // "checking" | "installed" | "missing" | "installing" | "done" | "error"
    property string fontsMessage: ""

    readonly property string fontsDirPath: {
        try {
            return FileStore.resolve(Qt.resolvedUrl("../../fonts"))
        } catch (e) {
            return ""
        }
    }

    function checkFontsInstalled() {
        fontsStatus = "checking"
        fontsCheckProc.run()
    }

    // Matugen state
    property string matugenStatus: "checking" // "checking" | "installed" | "missing" | "installing" | "done" | "error"
    property string matugenMessage: ""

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

    function installMatugenAuto() {
        if (matugenDirPath === "" || matugenStatus === "installing")
            return
        matugenStatus = "installing"
        matugenMessage = qsTr("Downloading Matugen from GitHub...")
        const escapedDir = matugenDirPath.replace(/'/g, "''")
        matugenInstallProc.command = [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$ErrorActionPreference='Stop'; ` +
            `$dst='${escapedDir}'; ` +
            `$targetExe=Join-Path $dst 'matugen.exe'; ` +
            `if (Test-Path $targetExe) { Write-Output 'EXISTS'; exit 0 }; ` +
            `$tmp=Join-Path $env:TEMP ('simplybar-matugen-' + [System.Guid]::NewGuid().ToString('N')); ` +
            `New-Item -ItemType Directory -Path $tmp -Force | Out-Null; ` +
            `try { ` +
            `  $rel=Invoke-RestMethod 'https://api.github.com/repos/InioX/matugen/releases/latest' -UseBasicParsing; ` +
            `  $asset=$rel.assets | Where-Object { $_.name -match 'windows.*\\.zip$' -and $_.name -match 'x86_64' } | Select-Object -First 1; ` +
            `  if (-not $asset) { $asset=$rel.assets | Where-Object { $_.name -match 'windows.*\\.zip$' } | Select-Object -First 1 }; ` +
            `  if (-not $asset) { throw 'No Windows release archive found.' }; ` +
            `  $zip=Join-Path $tmp 'matugen.zip'; ` +
            `  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing; ` +
            `  if ($asset.digest -and $asset.digest -match '^sha256:([0-9a-fA-F]{64})$') { ` +
            `    $expected=$Matches[1].ToLowerInvariant(); ` +
            `    $actual=(Get-FileHash -Path $zip -Algorithm SHA256).Hash.ToLowerInvariant(); ` +
            `    if ($actual -ne $expected) { throw 'Checksum verification failed.' } ` +
            `  }; ` +
            `  $extractDir=Join-Path $tmp 'extract'; ` +
            `  Expand-Archive -Path $zip -DestinationPath $extractDir -Force; ` +
            `  $exe=Get-ChildItem $extractDir -Recurse -Filter 'matugen.exe' | Select-Object -First 1; ` +
            `  if (-not $exe) { throw 'matugen.exe not found in archive.' }; ` +
            `  if (!(Test-Path $dst)) { New-Item -ItemType Directory -Path $dst -Force | Out-Null }; ` +
            `  Copy-Item $exe.FullName $targetExe; ` +
            `  Write-Output 'OK' ` +
            `} finally { ` +
            `  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue ` +
            `}`
        ]
        matugenInstallProc.run()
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
            `if ((Test-Path $p) -or (Get-Command matugen.exe -EA SilentlyContinue)) { '1' } else { '0' }`
        ]
        onFinished: win.matugenStatus = (String(output).trim() === "1") ? "installed" : "missing"
        onFailed: win.matugenStatus = "missing"
    }

    Process {
        id: matugenInstallProc
        format: "text"
        timeout: 120000
        onFinished: {
            const res = String(output).trim()
            if (res === "OK" || res === "EXISTS") {
                win.matugenStatus = "done"
                win.matugenMessage = res === "EXISTS"
                    ? qsTr("Matugen is already present. Wallpaper Accent is ready.")
                    : qsTr("Matugen installed! Wallpaper Accent is ready.")
            } else {
                win.matugenStatus = "error"
                win.matugenMessage = qsTr("Could not install Matugen. You can download it manually from Releases.")
            }
        }
        onFailed: {
            win.matugenStatus = "error"
            win.matugenMessage = qsTr("Download failed. Check your connection or use Releases to install manually.")
        }
    }

    function installFontsAuto() {
        if (fontsStatus === "installing")
            return
        fontsStatus = "installing"
        fontsMessage = qsTr("Downloading and installing Google Sans & Material Symbols Rounded...")
        const escapedDir = fontsDirPath.replace(/'/g, "''")
        fontsInstallProc.command = [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$ErrorActionPreference='Stop'; ` +
            `$src='${escapedDir}'; $dst=Join-Path $env:LOCALAPPDATA 'Microsoft\\Windows\\Fonts'; ` +
            `$stateDir=Join-Path (Join-Path $env:LOCALAPPDATA 'YASB') 'data\\byvineet.simplybar'; ` +
            `$legacyMan=Join-Path $env:LOCALAPPDATA 'YASB\\simplybar-fonts.txt'; ` +
            `$manifest=Join-Path $stateDir 'simplybar-fonts.txt'; ` +
            `if (!(Test-Path $stateDir)) { New-Item -ItemType Directory -Path $stateDir -Force | Out-Null }; ` +
            `if (!(Test-Path $manifest) -and (Test-Path $legacyMan)) { Copy-Item $legacyMan $manifest -Force }; ` +
            `$reg='HKCU:\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts'; ` +
            `$regAll='HKLM:\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts'; ` +
            `if (!(Test-Path $dst)) { New-Item -ItemType Directory -Path $dst -Force | Out-Null }; ` +
            `$tmp=Join-Path $env:TEMP ('simplybar-fonts-' + [System.Guid]::NewGuid().ToString('N')); ` +
            `New-Item -ItemType Directory -Path $tmp -Force | Out-Null; ` +
            `try { ` +
            `  $fonts=@(` +
            `    @{ file='GoogleSans.ttf'; reg='Google Sans (TrueType)'; url='https://github.com/google/fonts/raw/main/ofl/googlesans/GoogleSans%5BGRAD%2Copsz%2Cwght%5D.ttf' },` +
            `    @{ file='MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf'; reg='Material Symbols Rounded (TrueType)'; url='https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf' }` +
            `  ); ` +
            `  $count=0; ` +
            `  foreach ($f in $fonts) { ` +
            `    $hasUser=Get-ItemProperty $reg -Name $f.reg -EA SilentlyContinue; ` +
            `    $hasSys=Get-ItemProperty $regAll -Name $f.reg -EA SilentlyContinue; ` +
            `    $target=Join-Path $dst $f.file; ` +
            `    if ($hasUser -or $hasSys -or (Test-Path $target)) { $count++; continue }; ` +
            `    $tmpFile=Join-Path $tmp $f.file; ` +
            `    $local=if ($src) { Join-Path $src $f.file } else { '' }; ` +
            `    if ($local -and (Test-Path $local)) { Copy-Item $local $tmpFile -Force } ` +
            `    else { Invoke-WebRequest -Uri $f.url -OutFile $tmpFile -UseBasicParsing }; ` +
            `    if ((Test-Path $tmpFile) -and ((Get-Item $tmpFile).Length -gt 10000)) { ` +
            `      Copy-Item $tmpFile $target; ` +
            `      New-ItemProperty -Path $reg -Name $f.reg -Value $target -PropertyType String -Force | Out-Null; ` +
            `      $entry=$f.file + '|' + $f.reg; ` +
            `      $existing=if (Test-Path $manifest) { Get-Content $manifest } else { @() }; ` +
            `      if ($existing -notcontains $entry) { Add-Content -Path $manifest -Value $entry }; ` +
            `      $count++ ` +
            `    } ` +
            `  }; ` +
            `  Write-Output $count ` +
            `} finally { ` +
            `  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue ` +
            `}`
        ]
        fontsInstallProc.run()
    }

    function openOfficialFonts() {
        Qt.openUrlExternally("https://fonts.google.com/icons")
    }

    Process {
        id: fontsCheckProc
        format: "text"
        command: [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$reg='HKCU:\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts'; ` +
            `$regAll='HKLM:\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts'; ` +
            `$hasGS=(Get-ItemProperty $reg -Name 'Google Sans (TrueType)' -EA SilentlyContinue) -or (Get-ItemProperty $regAll -Name 'Google Sans (TrueType)' -EA SilentlyContinue); ` +
            `$hasMS=(Get-ItemProperty $reg -Name 'Material Symbols Rounded (TrueType)' -EA SilentlyContinue) -or (Get-ItemProperty $regAll -Name 'Material Symbols Rounded (TrueType)' -EA SilentlyContinue); ` +
            `if ($hasGS -and $hasMS) { '1' } else { '0' }`
        ]
        onFinished: win.fontsStatus = (String(output).trim() === "1") ? "installed" : "missing"
        onFailed: win.fontsStatus = "missing"
    }

    Process {
        id: fontsInstallProc
        format: "text"
        onFinished: {
            const count = parseInt(String(output).trim(), 10) || 0
            if (count > 0) {
                win.fontsStatus = "done"
                win.fontsMessage = qsTr("Installed! Restart YASB if icons don't appear immediately.")
            } else {
                win.fontsStatus = "error"
                win.fontsMessage = qsTr("Fonts could not be installed. Use the Google Fonts button to download and install them manually.")
            }
        }
        onFailed: {
            win.fontsStatus = "error"
            win.fontsMessage = qsTr("Automatic install failed. Try manual install.")
        }
    }

    function openWizard() {
        currentPage = 0
        searchError = ""
        searchResults = []
        cityInput.text = ControlBus.weatherCity
        checkFontsInstalled()
        checkMatugenInstalled()
        ControlBus.onboardingOpen = true
        show()
        raise()
        requestActivate()
    }

    function closeWizard(markComplete: bool) {
        if (markComplete)
            ControlBus.completeOnboarding()
        else
            ControlBus.onboardingOpen = false
        hide()
    }

    function searchCity(query: string) {
        const trimmed = (query || "").trim()
        if (trimmed.length < 2) {
            searchError = qsTr("Please enter at least 2 characters.")
            searchResults = []
            return
        }
        searchingCity = true
        searchError = ""
        searchResults = []

        const req = new XMLHttpRequest()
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
    x: Math.round(Screen.virtualX + (Screen.width - width) / 2)
    y: Math.round(Screen.virtualY + (Screen.height - height) / 2)
    title: qsTr("Welcome to SimplyBar")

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

        Behavior on color { ColorAnimation { duration: 130 } }
        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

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
        color: Qt.alpha(win.theme.colors.background, Math.max(0.88, ControlBus.surfaceOpacity))
        border.width: 1
        border.color: win.theme.colors.border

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

            // ── PAGE 0: WELCOME ───────────────────────────────
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 0 ? 1 : 0
                x: win.currentPage === 0 ? 0 : -24
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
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
                            text: qsTr("A customizable YASB desktop bar with modular widgets, quick controls, wallpaper-based theming, and interactive desktop features.")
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

                    // Font Setup Card
                    WizardCard {
                        Layout.fillWidth: true
                        implicitHeight: fontSetupRow.implicitHeight + 20

                        RowLayout {
                            id: fontSetupRow
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                text: win.fontsStatus === "installed" || win.fontsStatus === "done" ? "check_circle" : "font_download"
                                color: win.fontsStatus === "installed" || win.fontsStatus === "done" ? win.theme.colors.success : win.theme.colors.accent
                                font.family: win.theme.popup.iconFont.family
                                font.pixelSize: 20
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: qsTr("Optional Fonts (Recommended)")
                                    color: win.theme.colors.text
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    text: win.fontsMessage !== ""
                                        ? win.fontsMessage
                                        : win.fontsStatus === "installed"
                                            ? qsTr("Google Sans and Material Symbols Rounded are installed and ready.")
                                            : win.fontsStatus === "installing"
                                                ? qsTr("Downloading and installing optional fonts...")
                                                : qsTr("Google Sans (text) and Material Symbols Rounded (icons) are optional open-source fonts. SimplyBar works without them, though icons render best with Material Symbols Rounded.")
                                    color: win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 11
                                }
                            }

                            ActionButton {
                                visible: win.fontsStatus !== "installed" && win.fontsStatus !== "done"
                                text: win.fontsStatus === "installing" ? qsTr("Installing…") : qsTr("Install Fonts")
                                enabledBtn: win.fontsStatus !== "installing"
                                onClicked: win.installFontsAuto()
                            }

                            ActionButton {
                                text: qsTr("Google Fonts")
                                onClicked: win.openOfficialFonts()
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

            // ── PAGE 1: UNDERSTANDING THE BAR ─────────────────
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 1 ? 1 : 0
                x: win.currentPage === 1 ? 0 : (win.currentPage < 1 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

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

            // ── PAGE 2: WIDGETS ───────────────────────────────
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 2 ? 1 : 0
                x: win.currentPage === 2 ? 0 : (win.currentPage < 2 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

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

            // ── PAGE 3: WEATHER SETUP ─────────────────────────
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 3 ? 1 : 0
                x: win.currentPage === 3 ? 0 : (win.currentPage < 3 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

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
                        text: qsTr("Enter your city for local weather powered by Open-Meteo (no API key required). You can also change your city anytime by clicking the Weather widget.")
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

            // ── PAGE 4: APPEARANCE & THEMES ───────────────────
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 4 ? 1 : 0
                x: win.currentPage === 4 ? 0 : (win.currentPage < 4 ? 24 : -24)
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 14

                    Text {
                        text: qsTr("Appearance & Themes")
                        textFormat: Text.PlainText
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 20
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

                    // Matugen requirement notice for Wallpaper Accent
                    WizardCard {
                        visible: ControlBus.themeMode === "wallpaper"
                        Layout.fillWidth: true
                        implicitHeight: matugenRow.implicitHeight + 16

                        RowLayout {
                            id: matugenRow
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10

                            Text {
                                text: win.matugenStatus === "installed" || win.matugenStatus === "done" ? "check_circle" : "info"
                                color: win.matugenStatus === "installed" || win.matugenStatus === "done" ? win.theme.colors.success : win.theme.colors.accent
                                font.family: win.theme.popup.iconFont.family
                                font.pixelSize: 18
                            }

                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: win.matugenMessage !== ""
                                    ? win.matugenMessage
                                    : (win.matugenStatus === "installed"
                                        ? qsTr("Matugen (optional) is installed — Wallpaper Accent is active.")
                                        : qsTr("Matugen is optional. SimplyBar works normally without it, and uses it only to extract colors from your wallpaper."))
                                color: win.theme.colors.textSecondary
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 11
                            }

                            ActionButton {
                                visible: win.matugenStatus !== "installed" && win.matugenStatus !== "done"
                                text: win.matugenStatus === "installing" ? qsTr("Installing…") : qsTr("Install Matugen")
                                enabledBtn: win.matugenStatus !== "installing"
                                onClicked: win.installMatugenAuto()
                            }

                            ActionButton {
                                visible: win.matugenStatus !== "installed" && win.matugenStatus !== "done"
                                text: qsTr("Releases")
                                onClicked: win.openMatugenReleases()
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

                    Item { Layout.fillHeight: true }
                }
            }

            // ── PAGE 5: FINISH ────────────────────────────────
            Item {
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: win.currentPage === 5 ? 1 : 0
                x: win.currentPage === 5 ? 0 : 24
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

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
                        text: qsTr("You can reopen this wizard or customize everything anytime from Control Center → Settings.")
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
