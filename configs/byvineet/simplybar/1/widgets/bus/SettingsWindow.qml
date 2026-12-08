pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes

Window {
    id: win

    required property Theme theme

    property string currentPage: "general"
    property bool autostartEnabled: false
    property bool autostartBusy: false
    property string statusBanner: ""

    // Weather city search state
    property bool searchingCity: false
    property string searchError: ""
    property var searchResults: []

    readonly property var navPages: [
        { id: "general", icon: "tune", label: qsTr("General") },
        { id: "appearance", icon: "palette", label: qsTr("Appearance") },
        { id: "widgets", icon: "widgets", label: qsTr("Widgets") },
        { id: "media", icon: "music_note", label: qsTr("Media") },
        { id: "weather", icon: "partly_cloudy_day", label: qsTr("Weather") },
        { id: "behavior", icon: "touch_app", label: qsTr("Behavior") },
        { id: "about", icon: "info", label: qsTr("About") }
    ]

    function openPage(page: string) {
        if (page && page.length > 0)
            currentPage = page
        statusBanner = ""
        searchError = ""
        searchResults = []
        folderField.text = ControlBus.wallpaperFolder
        checkAutostart()
        ControlBus.settingsOpen = true
        show()
        raise()
        requestActivate()
    }

    function closeSettings() {
        ControlBus.settingsOpen = false
        hide()
    }

    function checkAutostart() {
        autostartChecker.run()
    }

    function toggleAutostart(enable: bool) {
        if (autostartBusy)
            return
        autostartBusy = true
        autostartToggler.command = [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$ErrorActionPreference='Stop'; & 'yasbc.exe' ${enable ? "enable-autostart" : "disable-autostart"}; exit $LASTEXITCODE`
        ]
        autostartToggler.run()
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
                searchError = qsTr("Unable to reach weather geocoding service.")
                return
            }
            try {
                const json = JSON.parse(req.responseText)
                const list = json && json.results ? json.results : []
                if (list.length === 0) {
                    searchError = qsTr("No matching cities found for \"%1\".").arg(trimmed)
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

    Process {
        id: autostartChecker
        format: "text"
        command: [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            "if (Get-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run' -Name 'YASB' -ErrorAction SilentlyContinue) { '1' } else { '0' }"
        ]
        onFinished: win.autostartEnabled = (String(output).trim() === "1")
    }

    Process {
        id: autostartToggler
        format: "text"
        onFinished: {
            win.autostartBusy = false
            win.checkAutostart()
        }
        onFailed: error => {
            win.autostartBusy = false
            win.statusBanner = qsTr("Could not change autostart: make sure yasbc.exe is on your PATH, or use YASB's own tray menu.")
        }
    }

    Process {
        id: folderPicker
        format: "text"
        timeout: 600000
        command: [
            "powershell", "-NoProfile", "-STA", "-WindowStyle", "Hidden", "-Command",
            "Add-Type -AssemblyName System.Windows.Forms;" +
            "$f = New-Object System.Windows.Forms.Form; $f.TopMost = $true;" +
            "$d = New-Object System.Windows.Forms.FolderBrowserDialog;" +
            "$d.Description = 'Select Wallpaper Folder';" +
            "if ($d.ShowDialog($f) -eq [System.Windows.Forms.DialogResult]::OK) { $d.SelectedPath }"
        ]
        onFinished: {
            const p = String(output).trim()
            if (p.length > 0) {
                folderField.text = p
                ControlBus.setSetting("wallpaperFolder", p)
            }
        }
    }

    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    width: 780
    height: 560
    x: Math.round(Screen.virtualX + (Screen.width - width) / 2)
    y: Math.round(Screen.virtualY + (Screen.height - height) / 2)
    title: qsTr("SimplyBar Settings")

    component Card: Rectangle {
        radius: 14
        color: win.theme.colors.card
        border.width: 1
        border.color: win.theme.colors.cardBorder
    }

    component ToggleRow: RowLayout {
        id: trow
        property string title: ""
        property string subtitle: ""
        property bool checked: false
        signal toggled(bool value)

        Layout.fillWidth: true
        spacing: 12

        Column {
            Layout.fillWidth: true
            spacing: 2

            Text {
                width: parent.width
                text: trow.title
                color: win.theme.colors.text
                font.family: win.theme.popup.font.family
                font.pixelSize: 13
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                visible: trow.subtitle !== ""
                wrapMode: Text.WordWrap
                text: trow.subtitle
                color: win.theme.colors.textSecondary
                font.family: win.theme.popup.font.family
                font.pixelSize: 11
            }
        }

        Rectangle {
            Layout.preferredWidth: 42
            Layout.preferredHeight: 24
            radius: 12
            color: trow.checked ? win.theme.colors.accent : win.theme.colors.control
            border.width: 1
            border.color: trow.checked ? win.theme.colors.accent : win.theme.colors.controlBorder
            Behavior on color { ColorAnimation { duration: 150 } }

            Rectangle {
                x: trow.checked ? parent.width - width - 3 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                radius: 9
                color: trow.checked ? win.theme.colors.textOnAccent : win.theme.colors.text
                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: trow.toggled(!trow.checked)
            }
        }
    }

    component PillButton: Rectangle {
        id: pbtn
        property string text: ""
        property bool primary: false
        signal clicked()

        implicitWidth: Math.max(76, pLbl.implicitWidth + 24)
        implicitHeight: 32
        radius: 9
        color: primary
            ? (pMouse.pressed ? Qt.alpha(win.theme.colors.accent, 0.85) : pMouse.containsMouse ? Qt.alpha(win.theme.colors.accent, 0.92) : win.theme.colors.accent)
            : (pMouse.pressed ? win.theme.colors.controlPressed : pMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.control)
        border.width: primary ? 0 : 1
        border.color: win.theme.colors.controlBorder

        Text {
            id: pLbl
            anchors.centerIn: parent
            text: pbtn.text
            color: pbtn.primary ? win.theme.colors.textOnAccent : win.theme.colors.text
            font.family: win.theme.popup.font.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: pMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pbtn.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Qt.alpha(win.theme.colors.background, Math.max(0.90, ControlBus.surfaceOpacity))
        border.width: 1
        border.color: win.theme.colors.border

        Behavior on color { ColorAnimation { duration: 240 } }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ── Sidebar ──────────────────────────────────────
            Rectangle {
                Layout.preferredWidth: 196
                Layout.fillHeight: true
                color: Qt.alpha(win.theme.colors.backgroundSecondary, 0.5)
                radius: 20

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 4

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        Layout.minimumHeight: 38
                        Layout.maximumHeight: 38
                        DragHandler {
                            target: null
                            onActiveChanged: if (active) win.startSystemMove()
                        }

                        RowLayout {
                            anchors.fill: parent
                            spacing: 8
                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "settings"
                                color: win.theme.colors.accent
                                font.family: win.theme.popup.iconFont.family
                                font.pixelSize: 18
                            }
                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: qsTr("Settings")
                                color: win.theme.colors.text
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    Repeater {
                        model: win.navPages

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: win.currentPage === modelData.id
                            Layout.fillWidth: true
                            height: 36
                            radius: 10
                            color: active ? win.theme.colors.selected : (navMouse.containsMouse ? win.theme.colors.hover : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Text {
                                    text: modelData.icon
                                    color: active ? win.theme.colors.accent : win.theme.colors.textSecondary
                                    font.family: win.theme.popup.iconFont.family
                                    font.pixelSize: 17
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    color: active ? win.theme.colors.text : win.theme.colors.textSecondary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 13
                                    font.weight: active ? Font.DemiBold : Font.Normal
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.currentPage = modelData.id
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.leftMargin: 8
                        text: `v${ControlBus.projectVersion}`
                        color: win.theme.colors.textTertiary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 11
                    }
                }
            }

            // ── Content Area ─────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Top bar
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    Layout.minimumHeight: 52
                    Layout.maximumHeight: 52
                    DragHandler {
                        target: null
                        onActiveChanged: if (active) win.startSystemMove()
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 14
                        spacing: 10

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: {
                                for (let i = 0; i < win.navPages.length; i++) {
                                    if (win.navPages[i].id === win.currentPage)
                                        return win.navPages[i].label
                                }
                                return ""
                            }
                            color: win.theme.colors.text
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            visible: win.statusBanner !== ""
                            text: win.statusBanner
                            color: win.theme.colors.accent
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 11
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 14
                            color: closeSBtn.containsMouse ? win.theme.colors.hover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "close"
                                color: win.theme.colors.textSecondary
                                font.family: win.theme.popup.iconFont.family
                                font.pixelSize: 16
                            }

                            MouseArea {
                                id: closeSBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.closeSettings()
                            }
                        }
                    }
                }

                // Scrollable page body
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: pageBody.implicitHeight + 24
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    ColumnLayout {
                        id: pageBody
                        width: parent.width - 40
                        x: 20
                        spacing: 12

                        // ── GENERAL ──────────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "general"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: genCol1.implicitHeight + 24

                                ColumnLayout {
                                    id: genCol1
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ToggleRow {
                                        title: qsTr("Start with Windows")
                                        subtitle: qsTr("Automatically launch YASB when you sign in.")
                                        checked: win.autostartEnabled
                                        onToggled: val => win.toggleAutostart(val)
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: qsTr("Welcome & Setup Wizard")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                            }
                                            Text {
                                                text: qsTr("Reopen the first-launch tour and initial setup.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                        PillButton {
                                            text: qsTr("Open Wizard")
                                            onClicked: {
                                                win.closeSettings()
                                                ControlBus.openOnboarding()
                                            }
                                        }
                                    }
                                }
                            }

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: genCol2.implicitHeight + 24

                                ColumnLayout {
                                    id: genCol2
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Version")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: `${ControlBus.projectName} v${ControlBus.projectVersion}`
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Settings File")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: ControlBus.settingsLoaded ? qsTr("Active (%LOCALAPPDATA%\\YASB\\data\\byvineet.simplybar\\user-settings.json)") : qsTr("Using defaults")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 11
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: qsTr("Restore Default Settings")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                            }
                                            Text {
                                                text: qsTr("Resets theme, widgets, weather and behavior to defaults.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                        PillButton {
                                            text: qsTr("Reset Defaults")
                                            onClicked: {
                                                ControlBus.resetToDefaults(true)
                                                folderField.text = ""
                                                win.statusBanner = qsTr("Defaults restored")
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── APPEARANCE ───────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "appearance"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: appCol.implicitHeight + 24

                                ColumnLayout {
                                    id: appCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text {
                                        text: qsTr("Theme Mode")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "wallpaper", label: qsTr("Wallpaper Accent") },
                                                { id: "dark", label: qsTr("Dark") },
                                                { id: "light", label: qsTr("Light") }
                                            ]
                                            delegate: PillButton {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                text: modelData.label
                                                primary: ControlBus.themeMode === modelData.id
                                                onClicked: ControlBus.setSetting("themeMode", modelData.id)
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    Text {
                                        text: qsTr("Accent Color")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        PillButton {
                                            text: qsTr("Auto")
                                            primary: ControlBus.customAccent === ""
                                            onClicked: ControlBus.setSetting("customAccent", "")
                                        }

                                        Repeater {
                                            model: ["#60A5FA", "#A78BFA", "#F472B6", "#34D399", "#FBBF24", "#FB7185"]
                                            delegate: Rectangle {
                                                required property string modelData
                                                width: 26; height: 26; radius: 13
                                                color: modelData
                                                border.width: ControlBus.customAccent === modelData ? 2.5 : 1
                                                border.color: ControlBus.customAccent === modelData ? win.theme.colors.text : win.theme.colors.border

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ControlBus.setSetting("customAccent", modelData)
                                                }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Surface Opacity")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 13
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: `${Math.round(ControlBus.surfaceOpacity * 100)}%`
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                    }

                                    Slider {
                                        Layout.fillWidth: true
                                        from: 0.45
                                        to: 0.95
                                        stepSize: 0.05
                                        value: ControlBus.surfaceOpacity
                                        onMoved: ControlBus.setSetting("surfaceOpacity", value)
                                    }
                                }
                            }
                        }

                        // ── WIDGETS ──────────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "widgets"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: widCol.implicitHeight + 24

                                ColumnLayout {
                                    id: widCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    ToggleRow {
                                        title: qsTr("Clock")
                                        subtitle: qsTr("Time, date and calendar drawer.")
                                        checked: ControlBus.clockEnabled
                                        onToggled: v => ControlBus.setSetting("clockEnabled", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("Clock: Show Date in Bar")
                                        checked: ControlBus.clockShowDate
                                        onToggled: v => ControlBus.setSetting("clockShowDate", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("Clock: 24-Hour Format")
                                        checked: ControlBus.clock24Hour
                                        onToggled: v => ControlBus.setSetting("clock24Hour", v)
                                    }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                    ToggleRow {
                                        title: qsTr("Battery")
                                        subtitle: qsTr("Battery level and charging indicator (laptops).")
                                        checked: ControlBus.batteryEnabled
                                        onToggled: v => ControlBus.setSetting("batteryEnabled", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("System Tray")
                                        subtitle: qsTr("Pinned and overflow tray icons.")
                                        checked: ControlBus.systrayEnabled
                                        onToggled: v => ControlBus.setSetting("systrayEnabled", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("Connectivity Pill")
                                        subtitle: qsTr("Wi-Fi, Bluetooth and volume indicator.")
                                        checked: ControlBus.controlCenterPillEnabled
                                        onToggled: v => ControlBus.setSetting("controlCenterPillEnabled", v)
                                    }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                    ToggleRow {
                                        title: qsTr("Wallpapers: Show Icon in Bar")
                                        subtitle: qsTr("Gallery is always accessible via Alt+E.")
                                        checked: ControlBus.wallpapersShowInBar
                                        onToggled: v => ControlBus.setSetting("wallpapersShowInBar", v)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: 9
                                            color: win.theme.colors.control
                                            border.width: 1
                                            border.color: win.theme.colors.controlBorder

                                            TextField {
                                                id: folderField
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                background: null
                                                placeholderText: qsTr("Default: %USERPROFILE%\\Pictures\\Wallpapers")
                                                placeholderTextColor: win.theme.colors.textTertiary
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                onEditingFinished: ControlBus.setSetting("wallpaperFolder", text.trim())
                                            }
                                        }

                                        PillButton {
                                            text: qsTr("Browse")
                                            onClicked: folderPicker.run()
                                        }
                                    }
                                }
                            }
                        }

                        // ── MEDIA ────────────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "media"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: medCol.implicitHeight + 24

                                ColumnLayout {
                                    id: medCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ToggleRow {
                                        title: qsTr("Enable Media Widget")
                                        subtitle: qsTr("Shows the now-playing island when media is active.")
                                        checked: ControlBus.mediaEnabled
                                        onToggled: v => ControlBus.setSetting("mediaEnabled", v)
                                    }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                    ToggleRow {
                                        title: qsTr("Dynamic Artwork Accent")
                                        subtitle: qsTr("Extract accent color from album art; falls back to theme accent when off.")
                                        checked: ControlBus.mediaDynamicAccent
                                        onToggled: v => ControlBus.setSetting("mediaDynamicAccent", v)
                                    }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                    ToggleRow {
                                        title: qsTr("Audio Visualizer")
                                        subtitle: qsTr("Show spectrum bars in the media popout.")
                                        checked: ControlBus.mediaShowVisualizer
                                        onToggled: v => ControlBus.setSetting("mediaShowVisualizer", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("Synced Lyrics")
                                        subtitle: qsTr("Show lyrics toggle in the media player.")
                                        checked: ControlBus.mediaShowLyrics
                                        onToggled: v => ControlBus.setSetting("mediaShowLyrics", v)
                                    }
                                }
                            }
                        }

                        // ── WEATHER ──────────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "weather"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: weaCol.implicitHeight + 24

                                ColumnLayout {
                                    id: weaCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    ToggleRow {
                                        title: qsTr("Enable Weather Widget")
                                        checked: ControlBus.weatherEnabled
                                        onToggled: v => ControlBus.setSetting("weatherEnabled", v)
                                    }

                                    ToggleRow {
                                        title: qsTr("Show City Name in Bar")
                                        checked: ControlBus.weatherShowLocation
                                        onToggled: v => ControlBus.setSetting("weatherShowLocation", v)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Temperature Units")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 13
                                        }
                                        Item { Layout.fillWidth: true }
                                        PillButton {
                                            text: qsTr("°C Metric")
                                            primary: ControlBus.weatherUnits === "metric"
                                            onClicked: {
                                                ControlBus.setSetting("weatherUnits", "metric")
                                                ControlBus.weatherRefreshRequested()
                                            }
                                        }
                                        PillButton {
                                            text: qsTr("°F Imperial")
                                            primary: ControlBus.weatherUnits === "imperial"
                                            onClicked: {
                                                ControlBus.setSetting("weatherUnits", "imperial")
                                                ControlBus.weatherRefreshRequested()
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: ControlBus.weatherCity !== ""
                                                ? qsTr("Current City: %1").arg(ControlBus.weatherCity)
                                                : qsTr("Current City: Not set")
                                            color: win.theme.colors.accent
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                        Item { Layout.fillWidth: true }
                                        PillButton {
                                            text: qsTr("Refresh")
                                            onClicked: ControlBus.weatherRefreshRequested()
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: 9
                                            color: win.theme.colors.control
                                            border.width: 1
                                            border.color: sCityInput.activeFocus ? win.theme.colors.accent : win.theme.colors.controlBorder

                                            TextField {
                                                id: sCityInput
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                background: null
                                                placeholderText: qsTr("Search new city…")
                                                placeholderTextColor: win.theme.colors.textTertiary
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                onAccepted: win.searchCity(text)
                                            }
                                        }

                                        PillButton {
                                            text: win.searchingCity ? qsTr("Searching…") : qsTr("Search")
                                            primary: true
                                            onClicked: win.searchCity(sCityInput.text)
                                        }
                                    }

                                    Text {
                                        visible: win.searchError !== ""
                                        text: win.searchError
                                        color: win.theme.colors.warning
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                    }

                                    Repeater {
                                        model: win.searchResults
                                        delegate: Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: 8
                                            color: srMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.backgroundSecondary
                                            border.width: 1
                                            border.color: win.theme.colors.cardBorder

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.left: parent.left
                                                anchors.leftMargin: 10
                                                text: modelData.label
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                            }

                                            MouseArea {
                                                id: srMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    ControlBus.setWeatherLocation(modelData.label, modelData.lat, modelData.lon)
                                                    win.searchResults = []
                                                    win.statusBanner = qsTr("City updated")
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── BEHAVIOR ─────────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "behavior"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: behCol.implicitHeight + 24

                                ColumnLayout {
                                    id: behCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ToggleRow {
                                        title: qsTr("Hot Corners")
                                        subtitle: qsTr("Top-left corner scroll adjusts brightness; top-right adjusts volume.")
                                        checked: ControlBus.hotCornersEnabled
                                        onToggled: v => ControlBus.setSetting("hotCornersEnabled", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("Show Hot Corner OSD Pill")
                                        checked: ControlBus.hotCornersShowOsd
                                        onToggled: v => ControlBus.setSetting("hotCornersShowOsd", v)
                                    }
                                    ToggleRow {
                                        title: qsTr("Invert Scroll Direction")
                                        checked: ControlBus.hotCornersInvertWheel
                                        onToggled: v => ControlBus.setSetting("hotCornersInvertWheel", v)
                                    }
                                }
                            }
                        }

                        // ── ABOUT ────────────────────────────
                        ColumnLayout {
                            visible: win.currentPage === "about"
                            Layout.fillWidth: true
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: abtCol.implicitHeight + 24

                                ColumnLayout {
                                    id: abtCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    Text {
                                        text: `${ControlBus.projectName} v${ControlBus.projectVersion}`
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: qsTr("A modular desktop bar configuration for YASB with adaptive wallpaper theming, synced media lyrics, and quick settings.")
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: qsTr("Licensed under the MIT License — Vineet.")
                                        color: win.theme.colors.textTertiary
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
}
