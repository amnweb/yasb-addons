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
    property string expandedWidget: ""
    property string timeZoneInput: ""
    property string timeZoneLabelInput: ""
    property string countryCodeInput: ""
    property bool closing: false
    property real animProgress: 0

    // Weather city search state
    property bool searchingCity: false
    property string searchError: ""
    property var searchResults: []

    readonly property var navPages: [
        { id: "general", icon: "tune", label: qsTr("General") },
        { id: "appearance", icon: "palette", label: qsTr("Appearance") },
        { id: "barlayout", icon: "view_quilt", label: qsTr("Bar Layout") },
        { id: "widgets", icon: "widgets", label: qsTr("Widgets") },
        { id: "about", icon: "info", label: qsTr("About") }
    ]

    // Bar widget switches and panel assignments. defaultSlot mirrors
    // config.yaml, so an empty position map matches the shipped bar.
    readonly property var barWidgetDefs: [
        { id: "weather", icon: "partly_cloudy_day", label: qsTr("Weather"), subtitle: qsTr("Current conditions and the forecast."), enabledKey: "weatherEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "clock", icon: "schedule", label: qsTr("Clock"), subtitle: qsTr("Time, date, world clocks and calendar."), enabledKey: "clockEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "media", icon: "music_note", label: qsTr("Media"), subtitle: qsTr("Playback controls, visualizers, and synced lyrics."), enabledKey: "mediaEnabled", defaultSlot: "center", defaultEnabled: true },
        { id: "systray", icon: "apps", label: qsTr("System Tray"), subtitle: qsTr("Pinned and overflow tray icons."), enabledKey: "systrayEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "battery", icon: "battery_charging_full", label: qsTr("Battery"), subtitle: qsTr("Battery level, charging status, and low-battery alerts."), enabledKey: "batteryEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "statuspill", icon: "wifi", label: qsTr("Connectivity Pill"), subtitle: qsTr("Wi-Fi, Bluetooth and volume indicator."), enabledKey: "controlCenterPillEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "wallpapers", icon: "wallpaper", label: qsTr("Wallpapers"), subtitle: qsTr("Wallpaper picker, transitions, and automatic colors."), enabledKey: "wallpapersEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "activewindow", icon: "web_asset", label: qsTr("Active Window"), subtitle: qsTr("Optional focused-window pill with hover preview and controls."), enabledKey: "activeWindowEnabled", defaultSlot: "left", defaultEnabled: false }
    ]

    readonly property var controlCenterWidgetDef: ({
        id: "controlcenter",
        icon: "tune",
        label: qsTr("Control Center"),
        subtitle: qsTr("Right-edge quick settings, focus timers and notifications."),
        enabledKey: "controlCenterEnabled"
    })

    readonly property var notesTodoWidgetDef: ({
        id: "notestodo",
        icon: "sticky_note_2",
        label: qsTr("Notes & Todo"),
        subtitle: qsTr("Left-edge notes, tasks, priorities and calendar sync."),
        enabledKey: "notesTodoEnabled"
    })

    readonly property var performanceWidgetDef: ({
        id: "performance",
        icon: "monitoring",
        label: qsTr("Performance Monitor"),
        subtitle: qsTr("Left-edge CPU, GPU, memory and network monitor."),
        enabledKey: "performanceEnabled"
    })

    readonly property var hotCornersWidgetDef: ({
        id: "hotcorners",
        icon: "ads_click",
        label: qsTr("Hot Corners"),
        subtitle: qsTr("Adjust volume or brightness by scrolling in a top corner."),
        enabledKey: "hotCornersEnabled"
    })

    function widgetDefinition(widgetName: string): var {
        return barWidgetDefs.find(widget => widget.id === widgetName) || null
    }

    function widgetIsEnabled(widget: var): bool {
        return widget !== null && ControlBus[widget.enabledKey] === true
    }

    function widgetSlot(widgetName: string): string {
        const widget = widgetDefinition(widgetName)
        if (!widget)
            return "left"
        const positions = ControlBus.barWidgetPositions || ({})
        const saved = positions[widgetName]
        return ["left", "center", "right"].includes(saved) ? saved : widget.defaultSlot
    }

    function setWidgetPosition(widgetName: string, slotName: string): void {
        if (!widgetDefinition(widgetName) || !["left", "center", "right"].includes(slotName))
            return
        const next = Object.assign({}, ControlBus.barWidgetPositions || ({}))
        next[widgetName] = slotName
        ControlBus.setSetting("barWidgetPositions", next)
    }

    function openPage(page: string) {
        if (page && page.length > 0)
            currentPage = page
        statusBanner = ""
        searchError = ""
        searchResults = []
        folderField.text = ControlBus.wallpaperFolder
        countryCodeInput = ControlBus.calendarCountryCode
        expandedWidget = ""
        checkAutostart()
        if (visible && !closing) {
            raise()
            requestActivate()
            return
        }
        closing = false
        closeAnim.stop()
        ControlBus.settingsOpen = true
        show()
        raise()
        requestActivate()
        openAnim.restart()
    }

    function closeSettings() {
        if (!visible || closing)
            return
        closing = true
        openAnim.stop()
        closeAnim.restart()
    }

    onCurrentPageChanged: {
        if (settingsFlickable)
            settingsFlickable.contentY = 0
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
                win.hide()
                ControlBus.settingsOpen = false
            }
        }
    }

    function checkAutostart() {
        autostartChecker.run()
    }

    function toggleAutostart(enable: bool) {
        if (autostartBusy)
            return
        autostartBusy = true
        const action = enable ? "enable-autostart" : "disable-autostart"
        autostartToggler.command = [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$y = (Get-Command yasbc.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1); if (-not $y) { $y = 'C:\\Program Files\\YASB\\yasbc.exe' }; if (Test-Path -LiteralPath $y) { & $y ${action} }`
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
        if (!ControlBus.isOnline) {
            searchError = qsTr("You're offline. Check your connection and try again.")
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

    function addTimeZone() {
        const zone = timeZoneInput.trim()
        const label = timeZoneLabelInput.trim()
        if (!zone || !(zone === "UTC" || /^[A-Za-z_+-]+(?:\/[A-Za-z0-9_+-]+)+$/.test(zone))) {
            statusBanner = qsTr("Enter a valid IANA time zone, such as Asia/Tokyo.")
            return
        }
        ControlBus.addClockTimeZone(zone, label)
        timeZoneInput = ""
        timeZoneLabelInput = ""
        statusBanner = qsTr("Time zone added")
    }
    function saveCalendarCountry() {
        const code = countryCodeInput.trim().toUpperCase()
        if (!/^[A-Z]{2}$/.test(code)) {
            statusBanner = qsTr("Enter a two-letter country code, such as IN or US.")
            return
        }
        ControlBus.setSetting("calendarCountryCode", code)
        statusBanner = qsTr("Holiday region updated")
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
        onFailed: win.autostartBusy = false
    }

    Process {
        id: folderPicker
        format: "text"
        timeout: 600000
        command: [
            "powershell", "-NoProfile", "-STA", "-WindowStyle", "Hidden", "-Command",
            "Add-Type -AssemblyName System.Windows.Forms;" +
            "$d = New-Object System.Windows.Forms.FolderBrowserDialog;" +
            "$d.Description = 'Select Wallpaper Folder';" +
            "if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $d.SelectedPath }"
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
    readonly property var targetRect: ControlBus.resolveScreenRect(Screen)
    x: Math.round(targetRect.virtualX + (targetRect.width - width) / 2)
    y: Math.round(targetRect.virtualY + (targetRect.height - height) / 2)
    title: qsTr("SimplyBar Settings")

    component HotkeyPicker: RowLayout {
        id: hk
        property string label: ""
        property string value: ""
        property string defaultValue: ""
        property bool recording: false
        signal hotkeyPicked(string keys)

        Layout.fillWidth: true
        spacing: 8

        function formatKeys(raw: string): string {
            if (!raw) return qsTr("None")
            return String(raw).split("+").map(s => {
                const p = s.trim()
                return p.length > 0 ? (p[0].toUpperCase() + p.slice(1)) : ""
            }).filter(Boolean).join(" + ")
        }

        function keyNameForEvent(event): string {
            const k = event.key
            if (k >= Qt.Key_A && k <= Qt.Key_Z)
                return String.fromCharCode(k).toLowerCase()
            if (k >= Qt.Key_0 && k <= Qt.Key_9)
                return String.fromCharCode(k)
            if (k >= Qt.Key_F1 && k <= Qt.Key_F12)
                return "f" + String(k - Qt.Key_F1 + 1)
            if (k === Qt.Key_Space) return "space"
            if (k === Qt.Key_Tab) return "tab"
            if (k === Qt.Key_Return || k === Qt.Key_Enter) return "enter"
            return ""
        }

        Text {
            Layout.fillWidth: true
            text: hk.label
            color: win.theme.colors.text
            font.family: win.theme.popup.font.family
            font.pixelSize: 12
        }

        Rectangle {
            id: hkBtn
            implicitWidth: Math.max(130, hkBtnText.implicitWidth + 24)
            height: 30
            radius: 9
            focus: hk.recording
            color: hk.recording
                ? Qt.alpha(win.theme.colors.accent, win.theme.dark ? 0.22 : 0.14)
                : (hkMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.control)
            border.width: 1
            border.color: hk.recording ? win.theme.colors.accent : win.theme.colors.controlBorder

            Keys.onPressed: event => {
                if (!hk.recording)
                    return
                if (event.key === Qt.Key_Escape) {
                    hk.recording = false
                    event.accepted = true
                    return
                }
                const keyPart = hk.keyNameForEvent(event)
                if (!keyPart) {
                    event.accepted = true
                    return
                }
                const mods = []
                if (event.modifiers & Qt.ControlModifier) mods.push("ctrl")
                if (event.modifiers & Qt.AltModifier) mods.push("alt")
                if (event.modifiers & Qt.ShiftModifier) mods.push("shift")
                if (event.modifiers & Qt.MetaModifier) mods.push("win")
                if (mods.length === 0) {
                    event.accepted = true
                    return
                }
                mods.push(keyPart)
                const combo = mods.join("+")
                hk.recording = false
                hk.hotkeyPicked(combo)
                event.accepted = true
            }

            onActiveFocusChanged: if (!activeFocus) hk.recording = false

            Text {
                id: hkBtnText
                anchors.centerIn: parent
                text: hk.recording ? qsTr("Press shortcut…") : hk.formatKeys(hk.value)
                textFormat: Text.PlainText
                color: hk.recording ? win.theme.colors.accent : win.theme.colors.text
                font.family: win.theme.popup.font.family
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: hkMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    hk.recording = !hk.recording
                    if (hk.recording)
                        hkBtn.forceActiveFocus()
                }
            }
        }

        PillButton {
            visible: hk.defaultValue !== "" && hk.value !== hk.defaultValue
            text: qsTr("Reset")
            onClicked: hk.hotkeyPicked(hk.defaultValue)
        }
    }

    component SbSlider: Item {
        id: sbSlider
        property real from: 0
        property real to: 100
        property real stepSize: 1
        property real value: 0
        signal moved(real newValue)

        Layout.fillWidth: true
        implicitHeight: 28

        readonly property real span: Math.max(0.0001, to - from)
        readonly property real norm: Math.max(0, Math.min(1, (value - from) / span))

        function applyRatio(ratio) {
            const clamped = Math.max(0, Math.min(1, ratio))
            let next = from + clamped * span
            if (stepSize > 0)
                next = Math.round((next - from) / stepSize) * stepSize + from
            next = Math.max(from, Math.min(to, next))
            if (Math.abs(next - sbSlider.value) > 1e-6)
                sbSlider.moved(next)
        }

        Rectangle {
            id: trackBg
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 6
            radius: 3
            color: win.theme.colors.control
            border.width: 1
            border.color: win.theme.colors.controlBorder

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(6, parent.width * sbSlider.norm)
                radius: 3
                color: win.theme.colors.accent
                Behavior on width { enabled: !sliderMouse.pressed; NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            }
        }

        Rectangle {
            width: sliderMouse.pressed ? 28 : (sliderMouse.containsMouse ? 22 : 0)
            height: width
            radius: width / 2
            anchors.centerIn: thumb
            color: Qt.alpha(win.theme.colors.accent, 0.18)
            Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            id: thumb
            width: sliderMouse.pressed ? 18 : 16
            height: width
            radius: width / 2
            x: Math.max(0, Math.min(sbSlider.width - width, sbSlider.norm * (sbSlider.width - width)))
            anchors.verticalCenter: parent.verticalCenter
            color: win.theme.colors.accent
            border.width: 2
            border.color: win.theme.colors.card
            Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            Behavior on x { enabled: !sliderMouse.pressed; NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            id: sliderMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            onPressed: mouse => sbSlider.applyRatio((mouse.x - thumb.width / 2) / Math.max(1, width - thumb.width))
            onPositionChanged: mouse => {
                if (pressed)
                    sbSlider.applyRatio((mouse.x - thumb.width / 2) / Math.max(1, width - thumb.width))
            }
        }
    }

    component Card: Rectangle {
        radius: 14
        color: win.theme.colors.card
        border.width: 1
        border.color: win.theme.colors.cardBorder
    }

    // The compact on/off switch used inside rows that also carry other
    // controls — the same knob, colors and tempo as ToggleRow
    component MiniToggle: Rectangle {
        id: mtoggle
        property bool checked: false
        signal toggled(bool value)

        Layout.preferredWidth: 42
        Layout.preferredHeight: 24
        radius: 12
        color: mtoggle.checked ? win.theme.colors.accent : win.theme.colors.control
        border.width: 1
        border.color: mtoggle.checked ? win.theme.colors.accent : win.theme.colors.controlBorder
        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

        Rectangle {
            x: mtoggle.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 9
            color: mtoggle.checked ? win.theme.colors.textOnAccent : win.theme.colors.text
            Behavior on x { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: mtoggle.toggled(!mtoggle.checked)
        }
    }

    // One of a widget's three possible slots on the bar
    component SlotPill: Rectangle {
        id: slotPill
        property string slotName: ""
        property bool active: false
        signal clicked()

        implicitWidth: Math.max(34, slotPillLabel.implicitWidth + 16)
        implicitHeight: 24
        radius: 8
        color: active ? Qt.alpha(win.theme.colors.accent, 0.16)
            : (slotPillMouse.containsMouse ? win.theme.colors.control : "transparent")
        border.width: 1
        border.color: active ? win.theme.colors.accent : win.theme.colors.controlBorder
        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

        Text {
            id: slotPillLabel
            anchors.centerIn: parent
            text: slotPill.slotName === "left" ? qsTr("Left")
                : slotPill.slotName === "center" ? qsTr("Center") : qsTr("Right")
            color: slotPill.active ? win.theme.colors.accent : win.theme.colors.textSecondary
            font.family: win.theme.popup.font.family
            font.pixelSize: 10
            font.weight: slotPill.active ? Font.DemiBold : Font.Normal
        }

        MouseArea {
            id: slotPillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: slotPill.clicked()
        }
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
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

            Rectangle {
                x: trow.checked ? parent.width - width - 3 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                radius: 9
                color: trow.checked ? win.theme.colors.textOnAccent : win.theme.colors.text
                Behavior on x { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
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

    // A single, consistent header for every widget: icon, name, short description, toggle.
    // Clicking the descriptive area expands the widget's own options below it.
    component WidgetSummaryRow: RowLayout {
        id: widgetSummary
        required property var widget
        property bool expanded: false
        signal activated()

        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            radius: 10
            color: wsrMouse.containsMouse ? win.theme.colors.hover : "transparent"
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 4
                anchors.rightMargin: 6
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 10
                    color: Qt.alpha(win.theme.colors.accent, 0.12)
                    Text {
                        anchors.centerIn: parent
                        text: widgetSummary.widget.icon
                        color: win.theme.colors.accent
                        font.family: win.theme.popup.iconFont.family
                        font.pixelSize: 18
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: widgetSummary.widget.label
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: widgetSummary.widget.subtitle
                        color: win.theme.colors.textSecondary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                }

                Text {
                    text: "expand_more"
                    color: wsrMouse.containsMouse || widgetSummary.expanded ? win.theme.colors.textSecondary : win.theme.colors.textTertiary
                    font.family: win.theme.popup.iconFont.family
                    font.pixelSize: 18
                    rotation: widgetSummary.expanded ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
                }
            }

            MouseArea {
                id: wsrMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: widgetSummary.activated()
            }
        }

        MiniToggle {
            checked: win.widgetIsEnabled(widgetSummary.widget)
            onToggled: value => ControlBus.setSetting(widgetSummary.widget.enabledKey, value)
        }
    }

    // Bar placement is kept inside the expanded settings for its widget.
    component EdgeTriggerRow: RowLayout {
        id: edgeRow
        property string settingKey: ""
        property string currentValue: "all"

        Layout.fillWidth: true
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: qsTr("Edge trigger screens")
                color: win.theme.colors.text
                font.family: win.theme.popup.font.family
                font.pixelSize: 12
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: qsTr("Choose which monitors respond when hovering this screen edge.")
                color: win.theme.colors.textSecondary
                font.family: win.theme.popup.font.family
                font.pixelSize: 10
            }
        }

        RowLayout {
            spacing: 6
            Repeater {
                model: [
                    { value: "all", label: qsTr("All") },
                    { value: "primary", label: qsTr("Primary") },
                    { value: "none", label: qsTr("Off") }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool active: edgeRow.currentValue === modelData.value
                    implicitWidth: Math.max(46, edgePillLbl.implicitWidth + 14)
                    implicitHeight: 24
                    radius: 8
                    color: active ? Qt.alpha(win.theme.colors.accent, 0.16)
                        : (edgePillMouse.containsMouse ? win.theme.colors.control : "transparent")
                    border.width: 1
                    border.color: active ? win.theme.colors.accent : win.theme.colors.controlBorder
                    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                    Text {
                        id: edgePillLbl
                        anchors.centerIn: parent
                        text: parent.modelData.label
                        color: parent.active ? win.theme.colors.accent : win.theme.colors.textSecondary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 10
                        font.weight: parent.active ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: edgePillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlBus.setSetting(edgeRow.settingKey, parent.modelData.value)
                    }
                }
            }
        }
    }

    component WidgetPositionRow: RowLayout {
        id: widgetPositionRow
        required property string widgetId
        Layout.fillWidth: true
        spacing: 6

        Text {
            text: qsTr("Bar position")
            color: win.theme.colors.textSecondary
            font.family: win.theme.popup.font.family
            font.pixelSize: 11
        }
        Item { Layout.fillWidth: true }
        SlotPill { slotName: "left"; active: win.widgetSlot(widgetPositionRow.widgetId) === "left"; onClicked: win.setWidgetPosition(widgetPositionRow.widgetId, "left") }
        SlotPill { slotName: "center"; active: win.widgetSlot(widgetPositionRow.widgetId) === "center"; onClicked: win.setWidgetPosition(widgetPositionRow.widgetId, "center") }
        SlotPill { slotName: "right"; active: win.widgetSlot(widgetPositionRow.widgetId) === "right"; onClicked: win.setWidgetPosition(widgetPositionRow.widgetId, "right") }
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Qt.alpha(win.theme.colors.background, ControlBus.surfaceOpacity)
        border.width: 1
        border.color: win.theme.colors.border
        opacity: win.animProgress
        scale: 0.95 + 0.05 * win.animProgress
        transformOrigin: Item.Center

        Behavior on color { ColorAnimation { duration: 240 } }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Sidebar
            Rectangle {
                Layout.preferredWidth: 196
                Layout.fillHeight: true
                color: win.theme.colors.backgroundSecondary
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

            // Content Area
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
                    id: settingsFlickable
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: pageBody.implicitHeight + 24
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    Item {
                        id: pageBody
                        width: parent.width - 40
                        x: 20
                        height: implicitHeight
                        implicitHeight: win.currentPage === "general" ? generalPage.implicitHeight
                            : win.currentPage === "appearance" ? appearancePage.implicitHeight
                            : win.currentPage === "barlayout" ? barLayoutPage.implicitHeight
                            : win.currentPage === "widgets" ? widgetsPage.implicitHeight
                            : aboutPage.implicitHeight

                        // GENERAL
                        ColumnLayout {
                            id: generalPage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "general" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "general" ? 1 : 0
                            transform: Translate { y: generalPage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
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
                                                ControlBus.openOnboardingOn(win.screen)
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
                                            text: ControlBus.settingsLoaded && ControlBus.settingsFilePath !== "" ? qsTr("Active (YASB DataFolder)") : qsTr("Using defaults")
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

                        // APPEARANCE
                        ColumnLayout {
                            id: appearancePage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "appearance" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "appearance" ? 1 : 0
                            transform: Translate { y: appearancePage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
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
                                            text: qsTr("Bar & Popup Surface Opacity")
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

                                    SbSlider {
                                        Layout.fillWidth: true
                                        from: 0.45
                                        to: 0.95
                                        stepSize: 0.05
                                        value: ControlBus.surfaceOpacity
                                        onMoved: v => ControlBus.setSetting("surfaceOpacity", v)
                                    }

                                }
                            }
                        }

                        // BAR LAYOUT & VISUAL STYLE
                        ColumnLayout {
                            id: barLayoutPage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "barlayout" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "barlayout" ? 1 : 0
                            transform: Translate { y: barLayoutPage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                            spacing: 10

                            Text {
                                Layout.fillWidth: true
                                Layout.leftMargin: 2
                                text: qsTr("Adjust how the bar and its popups are shaped, spaced, and sized.")
                                color: win.theme.colors.textSecondary
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: barShapeCol.implicitHeight + 28
                                ColumnLayout {
                                    id: barShapeCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: qsTr("Bar Shape")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: qsTr("Control the floating style, spacing, and outer outline.")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 11
                                        }
                                    }

                                    ToggleRow {
                                        title: qsTr("Outline border")
                                        subtitle: qsTr("Draw a thin border around the bar.")
                                        checked: ControlBus.barShowBorder
                                        onToggled: v => ControlBus.setSetting("barShowBorder", v)
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Top edge gap"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: ControlBus.barRailHeight === 0 ? qsTr("Floating") : `${ControlBus.barRailHeight}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 0; to: 8; stepSize: 1; value: ControlBus.barRailHeight; onMoved: v => ControlBus.setSetting("barRailHeight", Math.round(v)) }
                                        Text { Layout.fillWidth: true; text: qsTr("Set to 0 for a clean floating bar, or raise to attach a thin strip along the top edge."); color: win.theme.colors.textTertiary; font.family: win.theme.popup.font.family; font.pixelSize: 10; wrapMode: Text.WordWrap }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Gap between widgets"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barSpacing}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 2; to: 16; stepSize: 1; value: ControlBus.barSpacing; onMoved: v => ControlBus.setSetting("barSpacing", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Side padding"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barPadding}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 4; to: 24; stepSize: 1; value: ControlBus.barPadding; onMoved: v => ControlBus.setSetting("barPadding", Math.round(v)) }
                                        Text { Layout.fillWidth: true; text: qsTr("Space inside the left and right ends of the bar."); color: win.theme.colors.textTertiary; font.family: win.theme.popup.font.family; font.pixelSize: 10 }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Corner roundness"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barRadius}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 8; to: 24; stepSize: 1; value: ControlBus.barRadius; onMoved: v => ControlBus.setSetting("barRadius", Math.round(v)) }
                                    }
                                }
                            }

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: barTextCol.implicitHeight + 28
                                ColumnLayout {
                                    id: barTextCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: qsTr("Popups & Text Size")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: qsTr("Tune hover popup corners along with text and icon readability.")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 11
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Popup corner roundness"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.popupRadius}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 10; to: 24; stepSize: 1; value: ControlBus.popupRadius; onMoved: v => ControlBus.setSetting("popupRadius", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Bar text size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barFontSize}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 11; to: 16; stepSize: 1; value: ControlBus.barFontSize; onMoved: v => ControlBus.setSetting("barFontSize", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Popup text size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.popupFontSize}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 11; to: 16; stepSize: 1; value: ControlBus.popupFontSize; onMoved: v => ControlBus.setSetting("popupFontSize", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Bar icon size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barIconSize}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { Layout.fillWidth: true; from: 13; to: 20; stepSize: 1; value: ControlBus.barIconSize; onMoved: v => ControlBus.setSetting("barIconSize", Math.round(v)) }
                                    }
                                }
                            }
                        }

                        // WIDGETS
                        ColumnLayout {
                            id: widgetsPage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "widgets" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "widgets" ? 1 : 0
                            transform: Translate { y: widgetsPage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: qsTr("Widgets")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("Click any widget to move it, toggle it, or adjust its options.")
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                PillButton {
                                    text: qsTr("Reset")
                                    onClicked: {
                                        ControlBus.setSetting("barWidgetPositions", ({}))
                                        for (const widget of win.barWidgetDefs)
                                            ControlBus.setSetting(widget.enabledKey, widget.defaultEnabled)
                                        ControlBus.setSetting("hotCornersEnabled", true)
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.leftMargin: 2
                                Layout.topMargin: 4
                                text: qsTr("Bar Widgets")
                                color: win.theme.colors.textSecondary
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            // Weather widget preferences — expandable without leaving Widgets.
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: weatherWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: weatherWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("weather")
                                        expanded: win.expandedWidget === "weather"
                                        onActivated: win.expandedWidget = expanded ? "" : "weather"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "weather" ? weatherPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: weatherPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "weather" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "weather" }
                                            HotkeyPicker {
                                                label: qsTr("Toggle hotkey")
                                                value: ControlBus.weatherHotkey
                                                defaultValue: ""
                                                onHotkeyPicked: keys => ControlBus.setSetting("weatherHotkey", keys)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                wrapMode: Text.WordWrap
                                                text: qsTr("Choose the forecast units, city and bar label.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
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
                                                    font.pixelSize: 12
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
                                                Layout.fillWidth: true
                                                visible: win.searchError !== ""
                                                text: win.searchError
                                                color: win.theme.colors.warning
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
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
                            }
                            // Clock widget and its own preferences
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: clockWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: clockWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("clock")
                                        expanded: win.expandedWidget === "clock"
                                        onActivated: win.expandedWidget = expanded ? "" : "clock"
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "clock" ? clockPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: clockPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "clock" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10

                                            WidgetPositionRow { widgetId: "clock" }
                                            HotkeyPicker {
                                                label: qsTr("Toggle hotkey")
                                                value: ControlBus.clockHotkey
                                                defaultValue: ""
                                                onHotkeyPicked: keys => ControlBus.setSetting("clockHotkey", keys)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Show Date in Bar")
                                                checked: ControlBus.clockShowDate
                                                onToggled: v => ControlBus.setSetting("clockShowDate", v)
                                            }
                                            ToggleRow {
                                                title: qsTr("24-Hour Format")
                                                checked: ControlBus.clock24Hour
                                                onToggled: v => ControlBus.setSetting("clock24Hour", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                text: qsTr("World clocks")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Add up to eight time zones using IANA names.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
                                            }
                                            Repeater {
                                                model: ControlBus.clockTimeZones
                                                delegate: RowLayout {
                                                    required property var modelData
                                                    required property int index
                                                    Layout.fillWidth: true
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: typeof modelData === "string" ? modelData : (modelData.label || modelData.zone) + "  ·  " + modelData.zone
                                                        color: win.theme.colors.textSecondary
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                        elide: Text.ElideRight
                                                    }
                                                    PillButton {
                                                        text: qsTr("Remove")
                                                        onClicked: ControlBus.removeClockTimeZone(index)
                                                    }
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
                                                    border.color: win.theme.colors.controlBorder
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 10
                                                        background: null
                                                        placeholderText: qsTr("Asia/Tokyo")
                                                        placeholderTextColor: win.theme.colors.textTertiary
                                                        color: win.theme.colors.text
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                        text: win.timeZoneInput
                                                        onTextEdited: win.timeZoneInput = text
                                                        onAccepted: win.addTimeZone()
                                                    }
                                                }
                                                Rectangle {
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: 9
                                                    color: win.theme.colors.control
                                                    border.width: 1
                                                    border.color: win.theme.colors.controlBorder
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 10
                                                        background: null
                                                        placeholderText: qsTr("Label (optional)")
                                                        placeholderTextColor: win.theme.colors.textTertiary
                                                        color: win.theme.colors.text
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                        text: win.timeZoneLabelInput
                                                        onTextEdited: win.timeZoneLabelInput = text
                                                        onAccepted: win.addTimeZone()
                                                    }
                                                }
                                                PillButton {
                                                    text: qsTr("Add")
                                                    primary: true
                                                    onClicked: win.addTimeZone()
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                text: qsTr("Calendar preferences")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                            }
                                            ToggleRow {
                                                title: qsTr("Show Week Numbers")
                                                checked: ControlBus.calendarShowWeekNumbers
                                                onToggled: v => ControlBus.setSetting("calendarShowWeekNumbers", v)
                                            }
                                            ToggleRow {
                                                title: qsTr("Show Upcoming Events")
                                                subtitle: qsTr("Show the next few events below the calendar.")
                                                checked: ControlBus.calendarShowUpcomingEvents
                                                onToggled: v => ControlBus.setSetting("calendarShowUpcomingEvents", v)
                                            }
                                            ToggleRow {
                                                title: qsTr("Highlight Public Holidays")
                                                subtitle: qsTr("Uses the selected country's public-holiday calendar.")
                                                checked: ControlBus.calendarShowPublicHolidays
                                                onToggled: v => {
                                                    ControlBus.setSetting("calendarShowPublicHolidays", v)
                                                                                            }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text {
                                                    text: qsTr("Week starts")
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                }
                                                Item { Layout.fillWidth: true }
                                                PillButton {
                                                    text: qsTr("Auto")
                                                    primary: ControlBus.calendarFirstDayOfWeek === -1
                                                    onClicked: ControlBus.setSetting("calendarFirstDayOfWeek", -1)
                                                }
                                                PillButton {
                                                    text: qsTr("Sun")
                                                    primary: ControlBus.calendarFirstDayOfWeek === 0
                                                    onClicked: ControlBus.setSetting("calendarFirstDayOfWeek", 0)
                                                }
                                                PillButton {
                                                    text: qsTr("Mon")
                                                    primary: ControlBus.calendarFirstDayOfWeek === 1
                                                    onClicked: ControlBus.setSetting("calendarFirstDayOfWeek", 1)
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text {
                                                    text: qsTr("Holiday country")
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                }
                                                Item { Layout.fillWidth: true }
                                                Rectangle {
                                                    Layout.preferredWidth: 70
                                                    Layout.preferredHeight: 34
                                                    radius: 9
                                                    color: win.theme.colors.control
                                                    border.width: 1
                                                    border.color: win.theme.colors.controlBorder
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 8
                                                        anchors.rightMargin: 8
                                                        background: null
                                                        maximumLength: 2
                                                        text: win.countryCodeInput
                                                        onTextEdited: win.countryCodeInput = text
                                                        color: win.theme.colors.text
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                        horizontalAlignment: TextInput.AlignHCenter
                                                    }
                                                }
                                                PillButton {
                                                    text: qsTr("Apply")
                                                    onClicked: win.saveCalendarCountry()
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Media widget preferences — kept alongside the bar layout.
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: mediaWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: mediaWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("media")
                                        expanded: win.expandedWidget === "media"
                                        onActivated: win.expandedWidget = expanded ? "" : "media"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "media" ? mediaPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: mediaPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "media" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "media" }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                wrapMode: Text.WordWrap
                                                text: qsTr("Control album colors, audio visualizers, and synced lyrics.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                            ToggleRow {
                                                title: qsTr("Dynamic Artwork Accent")
                                                subtitle: qsTr("Extract the accent color from album artwork.")
                                                checked: ControlBus.mediaDynamicAccent
                                                onToggled: v => ControlBus.setSetting("mediaDynamicAccent", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Depth Color Backdrop")
                                                subtitle: qsTr("Tint the media popup with a soft album-colored gradient.")
                                                checked: ControlBus.mediaShowDepthColor
                                                onToggled: v => ControlBus.setSetting("mediaShowDepthColor", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Audio Visualizer")
                                                subtitle: qsTr("Show an audio visualizer in the media popout.")
                                                checked: ControlBus.mediaShowVisualizer && ControlBus.mediaVisualizerPreset !== "none"
                                                onToggled: v => {
                                                    ControlBus.setSetting("mediaShowVisualizer", v)
                                                    if (v && ControlBus.mediaVisualizerPreset === "none")
                                                        ControlBus.setSetting("mediaVisualizerPreset", "bars")
                                                }
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                visible: ControlBus.mediaShowVisualizer
                                                spacing: 8
                                                Text {
                                                    text: qsTr("Visualizer style")
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                }
                                                Flow {
                                                    Layout.fillWidth: true
                                                    spacing: 6
                                                    Repeater {
                                                        model: [
                                                            { value: "bars", label: qsTr("Bars") },
                                                            { value: "mirror", label: qsTr("Mirror") },
                                                            { value: "waves", label: qsTr("Waves") },
                                                            { value: "dots", label: qsTr("Dots") },
                                                            { value: "none", label: qsTr("None") }
                                                        ]
                                                        delegate: Rectangle {
                                                            required property var modelData
                                                            readonly property bool active: ControlBus.mediaVisualizerPreset === modelData.value
                                                            implicitWidth: Math.max(54, visPillLbl.implicitWidth + 16)
                                                            implicitHeight: 24
                                                            radius: 8
                                                            color: active ? Qt.alpha(win.theme.colors.accent, 0.16)
                                                                : (visPillMouse.containsMouse ? win.theme.colors.control : "transparent")
                                                            border.width: 1
                                                            border.color: active ? win.theme.colors.accent : win.theme.colors.controlBorder
                                                            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                                            Text {
                                                                id: visPillLbl
                                                                anchors.centerIn: parent
                                                                text: parent.modelData.label
                                                                color: parent.active ? win.theme.colors.accent : win.theme.colors.textSecondary
                                                                font.family: win.theme.popup.font.family
                                                                font.pixelSize: 10
                                                                font.weight: parent.active ? Font.DemiBold : Font.Normal
                                                            }
                                                            MouseArea {
                                                                id: visPillMouse
                                                                anchors.fill: parent
                                                                hoverEnabled: true
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: {
                                                                    ControlBus.setSetting("mediaVisualizerPreset", parent.modelData.value)
                                                                    ControlBus.setSetting("mediaShowVisualizer", parent.modelData.value !== "none")
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    visible: ControlBus.mediaVisualizerPreset !== "none"
                                                    Text {
                                                        text: qsTr("Sensitivity")
                                                        color: win.theme.colors.text
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                    }
                                                    Item { Layout.fillWidth: true }
                                                    Text {
                                                        text: `${ControlBus.mediaVisualizerSensitivity}%`
                                                        color: win.theme.colors.accent
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 11
                                                    }
                                                }
                                                SbSlider {
                                                    Layout.fillWidth: true
                                                    visible: ControlBus.mediaVisualizerPreset !== "none"
                                                    from: 20
                                                    to: 150
                                                    stepSize: 2
                                                    value: ControlBus.mediaVisualizerSensitivity
                                                    onMoved: v => ControlBus.setSetting("mediaVisualizerSensitivity", Math.round(v / 2) * 2)
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Synced Lyrics")
                                                subtitle: qsTr("Show the lyrics controls in the media player.")
                                                checked: ControlBus.mediaShowLyrics
                                                onToggled: v => ControlBus.setSetting("mediaShowLyrics", v)
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                visible: ControlBus.mediaShowLyrics
                                                spacing: 4
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    Text {
                                                        text: qsTr("Lyrics timing")
                                                        color: win.theme.colors.text
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                    }
                                                    Item { Layout.fillWidth: true }
                                                    Text {
                                                        text: `${ControlBus.mediaLyricsOffsetMs > 0 ? "+" : ""}${ControlBus.mediaLyricsOffsetMs} ms`
                                                        color: win.theme.colors.accent
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 11
                                                    }
                                                }
                                                SbSlider {
                                                    Layout.fillWidth: true
                                                    from: -1000
                                                    to: 1000
                                                    stepSize: 50
                                                    value: ControlBus.mediaLyricsOffsetMs
                                                    onMoved: v => ControlBus.setSetting("mediaLyricsOffsetMs", Math.round(v / 50) * 50)
                                                }
                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("Positive values delay the highlighted line; negative values bring it forward.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 10
                                                }
                                                Rectangle { Layout.fillWidth: true; Layout.topMargin: 6; Layout.bottomMargin: 4; height: 1; color: win.theme.colors.divider }
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 2
                                                        Text {
                                                            text: qsTr("Lyrics expansion")
                                                            color: win.theme.colors.text
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 12
                                                        }
                                                        Text {
                                                            Layout.fillWidth: true
                                                            wrapMode: Text.WordWrap
                                                            text: qsTr("Expand the media popup sideways or downward when showing lyrics.")
                                                            color: win.theme.colors.textSecondary
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 10
                                                        }
                                                    }
                                                    RowLayout {
                                                        spacing: 6
                                                        Repeater {
                                                            model: [
                                                                { value: "horizontal", label: qsTr("Horizontal") },
                                                                { value: "vertical", label: qsTr("Vertical") }
                                                            ]
                                                            delegate: Rectangle {
                                                                required property var modelData
                                                                readonly property bool active: ControlBus.mediaLyricsLayout === modelData.value
                                                                implicitWidth: Math.max(68, layoutPillLbl.implicitWidth + 18)
                                                                implicitHeight: 24
                                                                radius: 8
                                                                color: active ? Qt.alpha(win.theme.colors.accent, 0.16)
                                                                    : (layoutPillMouse.containsMouse ? win.theme.colors.control : "transparent")
                                                                border.width: 1
                                                                border.color: active ? win.theme.colors.accent : win.theme.colors.controlBorder
                                                                Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                                                Text {
                                                                    id: layoutPillLbl
                                                                    anchors.centerIn: parent
                                                                    text: parent.modelData.label
                                                                    color: parent.active ? win.theme.colors.accent : win.theme.colors.textSecondary
                                                                    font.family: win.theme.popup.font.family
                                                                    font.pixelSize: 10
                                                                    font.weight: parent.active ? Font.DemiBold : Font.Normal
                                                                }
                                                                MouseArea {
                                                                    id: layoutPillMouse
                                                                    anchors.fill: parent
                                                                    hoverEnabled: true
                                                                    cursorShape: Qt.PointingHandCursor
                                                                    onClicked: ControlBus.setSetting("mediaLyricsLayout", parent.modelData.value)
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

                            // Active Window widget settings (optional bar pill).
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: activeWinWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: activeWinWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("activewindow")
                                        expanded: win.expandedWidget === "activewindow"
                                        onActivated: win.expandedWidget = expanded ? "" : "activewindow"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "activewindow" ? activeWinPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: activeWinPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "activewindow" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "activewindow" }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Show app icon")
                                                subtitle: qsTr("Display a matching icon next to the active window title.")
                                                checked: ControlBus.activeWindowShowIcon
                                                onToggled: v => ControlBus.setSetting("activeWindowShowIcon", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text {
                                                    text: qsTr("Maximum pill width")
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                }
                                                Item { Layout.fillWidth: true }
                                                Text {
                                                    text: `${ControlBus.activeWindowMaxWidth}px`
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 11
                                                    font.weight: Font.DemiBold
                                                }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 120
                                                to: 340
                                                stepSize: 10
                                                value: ControlBus.activeWindowMaxWidth
                                                onMoved: v => ControlBus.setSetting("activeWindowMaxWidth", Math.round(v / 10) * 10)
                                            }
                                        }
                                    }
                                }
                            }

                            // System Tray widget settings.
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: systrayWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: systrayWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("systray")
                                        expanded: win.expandedWidget === "systray"
                                        onActivated: win.expandedWidget = expanded ? "" : "systray"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "systray" ? systrayPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: systrayPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "systray" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "systray" }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                wrapMode: Text.WordWrap
                                                text: qsTr("Tray icons, overflow and icon pinning use the existing YASB tray behavior.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                }
                            }

                            // Battery widget and its own alert preferences
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: batteryWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: batteryWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("battery")
                                        expanded: win.expandedWidget === "battery"
                                        onActivated: win.expandedWidget = expanded ? "" : "battery"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "battery" ? batteryPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: batteryPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "battery" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "battery" }
                                            HotkeyPicker {
                                                label: qsTr("Toggle hotkey")
                                                value: ControlBus.batteryHotkey
                                                defaultValue: ""
                                                onHotkeyPicked: keys => ControlBus.setSetting("batteryHotkey", keys)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Battery Alerts")
                                                subtitle: qsTr("Show Windows notifications while discharging.")
                                                checked: ControlBus.batteryAlertsEnabled
                                                onToggled: v => ControlBus.setSetting("batteryAlertsEnabled", v)
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Low battery threshold"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Rectangle {
                                                    Layout.preferredWidth: 76
                                                    Layout.preferredHeight: 34
                                                    radius: 9
                                                    color: win.theme.colors.control
                                                    border.width: 1
                                                    border.color: win.theme.colors.controlBorder
                                                    Row {
                                                        anchors.centerIn: parent
                                                        spacing: 2
                                                        TextField {
                                                            id: batteryLowThresholdInput
                                                            width: 45
                                                            height: 32
                                                            background: null
                                                            text: String(ControlBus.batteryLowThreshold)
                                                            color: win.theme.colors.accent
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 13
                                                            horizontalAlignment: TextInput.AlignRight
                                                            inputMethodHints: Qt.ImhDigitsOnly
                                                            validator: IntValidator { bottom: 2; top: 100 }
                                                            onEditingFinished: {
                                                                if (acceptableInput && text.trim().length > 0)
                                                                    ControlBus.setBatteryLowThreshold(Number(text))
                                                                text = String(ControlBus.batteryLowThreshold)
                                                            }
                                                            onAccepted: {
                                                                if (acceptableInput && text.trim().length > 0)
                                                                    ControlBus.setBatteryLowThreshold(Number(text))
                                                                text = String(ControlBus.batteryLowThreshold)
                                                            }
                                                        }
                                                        Connections {
                                                            target: ControlBus
                                                            function onBatteryLowThresholdChanged() {
                                                                if (!batteryLowThresholdInput.activeFocus)
                                                                    batteryLowThresholdInput.text = String(ControlBus.batteryLowThreshold)
                                                            }
                                                        }
                                                        Text {
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            text: "%"
                                                            color: win.theme.colors.textSecondary
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 12
                                                        }
                                                    }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Critical battery threshold"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Rectangle {
                                                    Layout.preferredWidth: 76
                                                    Layout.preferredHeight: 34
                                                    radius: 9
                                                    color: win.theme.colors.control
                                                    border.width: 1
                                                    border.color: win.theme.colors.controlBorder
                                                    Row {
                                                        anchors.centerIn: parent
                                                        spacing: 2
                                                        TextField {
                                                            id: batteryCriticalThresholdInput
                                                            width: 45
                                                            height: 32
                                                            background: null
                                                            text: String(ControlBus.batteryCriticalThreshold)
                                                            color: win.theme.colors.critical
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 13
                                                            horizontalAlignment: TextInput.AlignRight
                                                            inputMethodHints: Qt.ImhDigitsOnly
                                                            validator: IntValidator { bottom: 1; top: 99 }
                                                            onEditingFinished: {
                                                                if (acceptableInput && text.trim().length > 0)
                                                                    ControlBus.setBatteryCriticalThreshold(Number(text))
                                                                text = String(ControlBus.batteryCriticalThreshold)
                                                            }
                                                            onAccepted: {
                                                                if (acceptableInput && text.trim().length > 0)
                                                                    ControlBus.setBatteryCriticalThreshold(Number(text))
                                                                text = String(ControlBus.batteryCriticalThreshold)
                                                            }
                                                        }
                                                        Connections {
                                                            target: ControlBus
                                                            function onBatteryCriticalThresholdChanged() {
                                                                if (!batteryCriticalThresholdInput.activeFocus)
                                                                    batteryCriticalThresholdInput.text = String(ControlBus.batteryCriticalThreshold)
                                                            }
                                                        }
                                                        Text {
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            text: "%"
                                                            color: win.theme.colors.textSecondary
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 12
                                                        }
                                                    }
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Enter a whole percentage. Low: 2–100%; critical: 1% up to one point below the low threshold.")
                                                color: win.theme.colors.textTertiary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                text: qsTr("Low battery alert text")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 36
                                                radius: 9
                                                color: win.theme.colors.control
                                                border.width: 1
                                                border.color: win.theme.colors.controlBorder
                                                TextField {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    background: null
                                                    maximumLength: 120
                                                    placeholderText: qsTr("Notification title")
                                                    placeholderTextColor: win.theme.colors.textTertiary
                                                    text: ControlBus.batteryLowAlertTitle
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    onEditingFinished: ControlBus.setSetting("batteryLowAlertTitle", text.trim())
                                                }
                                            }
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 36
                                                radius: 9
                                                color: win.theme.colors.control
                                                border.width: 1
                                                border.color: win.theme.colors.controlBorder
                                                TextField {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    background: null
                                                    maximumLength: 240
                                                    placeholderText: qsTr("Message — use %1 for battery percentage")
                                                    placeholderTextColor: win.theme.colors.textTertiary
                                                    text: ControlBus.batteryLowAlertMessage
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    onEditingFinished: ControlBus.setSetting("batteryLowAlertMessage", text.trim())
                                                }
                                            }
                                            Text {
                                                text: qsTr("Critical battery alert text")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 36
                                                radius: 9
                                                color: win.theme.colors.control
                                                border.width: 1
                                                border.color: win.theme.colors.controlBorder
                                                TextField {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    background: null
                                                    maximumLength: 120
                                                    placeholderText: qsTr("Notification title")
                                                    placeholderTextColor: win.theme.colors.textTertiary
                                                    text: ControlBus.batteryCriticalAlertTitle
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    onEditingFinished: ControlBus.setSetting("batteryCriticalAlertTitle", text.trim())
                                                }
                                            }
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 36
                                                radius: 9
                                                color: win.theme.colors.control
                                                border.width: 1
                                                border.color: win.theme.colors.controlBorder
                                                TextField {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    background: null
                                                    maximumLength: 240
                                                    placeholderText: qsTr("Message — use %1 for battery percentage")
                                                    placeholderTextColor: win.theme.colors.textTertiary
                                                    text: ControlBus.batteryCriticalAlertMessage
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    onEditingFinished: ControlBus.setSetting("batteryCriticalAlertMessage", text.trim())
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("The %1 placeholder is replaced with the current battery percentage.")
                                                color: win.theme.colors.textTertiary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }
                                }
                            }

                            // Connectivity Pill widget settings.
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: statusPillWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: statusPillWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("statuspill")
                                        expanded: win.expandedWidget === "statuspill"
                                        onActivated: win.expandedWidget = expanded ? "" : "statuspill"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "statuspill" ? statusPillPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: statusPillPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "statuspill" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "statuspill" }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                wrapMode: Text.WordWrap
                                                text: qsTr("Shows network, Bluetooth and volume status and opens the existing Control Center.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                }
                            }

                            // Wallpapers gallery preferences — compact accordion like the other widgets.
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: wallpaperWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: wallpaperWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.widgetDefinition("wallpapers")
                                        expanded: win.expandedWidget === "wallpapers"
                                        onActivated: win.expandedWidget = expanded ? "" : "wallpapers"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "wallpapers" ? wallpaperPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: wallpaperPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "wallpapers" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            ToggleRow {
                                                title: qsTr("Show wallpaper icon in bar")
                                                subtitle: qsTr("Keep the gallery available via hotkey even when hidden from the bar")
                                                checked: ControlBus.wallpapersShowInBar
                                                onToggled: val => ControlBus.setSetting("wallpapersShowInBar", val)
                                            }
                                            WidgetPositionRow { widgetId: "wallpapers" }
                                            HotkeyPicker {
                                                label: qsTr("Gallery hotkey")
                                                value: ControlBus.wallpapersHotkey
                                                defaultValue: "alt+e"
                                                onHotkeyPicked: keys => ControlBus.setSetting("wallpapersHotkey", keys)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Transition style")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                            }
                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Repeater {
                                                    model: [
                                                        { id: "random", label: qsTr("Random") },
                                                        { id: "circle", label: qsTr("Circle") },
                                                        { id: "circle_top", label: qsTr("Circle Top") },
                                                        { id: "diamond", label: qsTr("Diamond") },
                                                        { id: "split", label: qsTr("Split") },
                                                        { id: "sweep", label: qsTr("Sweep") },
                                                        { id: "zoom", label: qsTr("Zoom") },
                                                        { id: "hyperspeed", label: qsTr("Hyperspeed") }
                                                    ]
                                                    delegate: Rectangle {
                                                        required property var modelData
                                                        readonly property bool active: ControlBus.wallpaperTransition === modelData.id
                                                        implicitWidth: tLabel.implicitWidth + 18
                                                        implicitHeight: 28
                                                        radius: 8
                                                        color: active ? Qt.alpha(win.theme.colors.accent, 0.20)
                                                            : (tMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.control)
                                                        border.width: 1
                                                        border.color: active ? win.theme.colors.accent : win.theme.colors.controlBorder
                                                        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                                        Behavior on border.color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                                        Text {
                                                            id: tLabel
                                                            anchors.centerIn: parent
                                                            text: modelData.label
                                                            color: active ? win.theme.colors.accent : win.theme.colors.text
                                                            font.family: win.theme.popup.font.family
                                                            font.pixelSize: 11
                                                            font.weight: active ? Font.Medium : Font.Normal
                                                        }
                                                        MouseArea {
                                                            id: tMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: ControlBus.setSetting("wallpaperTransition", modelData.id)
                                                        }
                                                    }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10
                                                Text {
                                                    text: qsTr("Transition duration")
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                }
                                                SbSlider {
                                                    id: wpDurationSlider
                                                    Layout.fillWidth: true
                                                    from: 200
                                                    to: 2000
                                                    stepSize: 100
                                                    value: ControlBus.wallpaperTransitionDuration
                                                    onMoved: v => ControlBus.setSetting("wallpaperTransitionDuration", Math.round(v))
                                                }
                                                Text {
                                                    text: ControlBus.wallpaperTransitionDuration + " ms"
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 11
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Choose the folder used by the wallpaper gallery.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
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
                                                        placeholderText: qsTr("Default: %USERPROFILE%\Pictures\Wallpapers")
                                                        placeholderTextColor: win.theme.colors.textTertiary
                                                        color: win.theme.colors.text
                                                        font.family: win.theme.popup.font.family
                                                        font.pixelSize: 12
                                                        onEditingFinished: ControlBus.setSetting("wallpaperFolder", text.trim())
                                                    }
                                                }
                                                PillButton { text: qsTr("Browse"); onClicked: folderPicker.run() }
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.leftMargin: 2
                                Layout.topMargin: 6
                                text: qsTr("Edge Drawers & Launchers")
                                color: win.theme.colors.textSecondary
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            // Control Center right-edge panel preferences
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: ccWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: ccWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.controlCenterWidgetDef
                                        expanded: win.expandedWidget === "controlcenter"
                                        onActivated: win.expandedWidget = expanded ? "" : "controlcenter"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "controlcenter" ? ccPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: ccPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "controlcenter" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10

                                            HotkeyPicker {
                                                label: qsTr("Toggle hotkey")
                                                value: ControlBus.controlCenterHotkey
                                                defaultValue: "alt+shift+c"
                                                onHotkeyPicked: keys => ControlBus.setSetting("controlCenterHotkey", keys)
                                            }
                                            ToggleRow {
                                                title: qsTr("Open on right-edge hover")
                                                checked: ControlBus.controlCenterOpenOnHover
                                                onToggled: v => ControlBus.setSetting("controlCenterOpenOnHover", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            EdgeTriggerRow {
                                                settingKey: "controlCenterEdgeScreen"
                                                currentValue: ControlBus.controlCenterEdgeScreen
                                            }
                                            ToggleRow {
                                                title: qsTr("Show audio & display source selector")
                                                checked: ControlBus.controlCenterSourceSelector
                                                onToggled: v => ControlBus.setSetting("controlCenterSourceSelector", v)
                                            }
                                            ToggleRow {
                                                title: qsTr("Keep open when clicking outside")
                                                checked: ControlBus.controlCenterStayOpen
                                                onToggled: v => ControlBus.setSetting("controlCenterStayOpen", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            ToggleRow {
                                                title: qsTr("Show user profile header")
                                                subtitle: qsTr("Display your Windows account info at the top of Control Center")
                                                checked: ControlBus.controlCenterShowUserCard
                                                onToggled: v => ControlBus.setSetting("controlCenterShowUserCard", v)
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                Layout.leftMargin: 12
                                                visible: ControlBus.controlCenterShowUserCard
                                                spacing: 8
                                                ToggleRow {
                                                    title: qsTr("Profile picture")
                                                    checked: ControlBus.controlCenterShowUserAvatar
                                                    onToggled: v => ControlBus.setSetting("controlCenterShowUserAvatar", v)
                                                }
                                                ToggleRow {
                                                    title: qsTr("Account name")
                                                    checked: ControlBus.controlCenterShowUserName
                                                    onToggled: v => ControlBus.setSetting("controlCenterShowUserName", v)
                                                }
                                                ToggleRow {
                                                    title: qsTr("Email / account type")
                                                    checked: ControlBus.controlCenterShowUserEmail
                                                    onToggled: v => ControlBus.setSetting("controlCenterShowUserEmail", v)
                                                }
                                            }
                                            Text { text: qsTr("Do Not Disturb mode"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                PillButton { text: qsTr("Priority only"); primary: ControlBus.controlCenterDndMode === "priority"; onClicked: ControlBus.setSetting("controlCenterDndMode", "priority") }
                                                PillButton { text: qsTr("Alarms only"); primary: ControlBus.controlCenterDndMode === "alarms"; onClicked: ControlBus.setSetting("controlCenterDndMode", "alarms") }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Panel width"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.controlCenterWidth}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 320; to: 440; stepSize: 10
                                                value: ControlBus.controlCenterWidth
                                                onMoved: v => ControlBus.setSetting("controlCenterWidth", Math.round(v))
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Panel height"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: ControlBus.controlCenterHeight <= 0 ? qsTr("Auto") : `${ControlBus.controlCenterHeight}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                PillButton {
                                                    visible: ControlBus.controlCenterHeight > 0
                                                    text: qsTr("Auto")
                                                    onClicked: ControlBus.setSetting("controlCenterHeight", 0)
                                                }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 360; to: 1080; stepSize: 20
                                                value: ControlBus.controlCenterHeight <= 0 ? 720 : ControlBus.controlCenterHeight
                                                onMoved: v => ControlBus.setSetting("controlCenterHeight", Math.round(v))
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text { text: qsTr("Quick Tiles (Order & Visibility)"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Repeater {
                                                    model: {
                                                        const active = ControlBus.controlCenterQuickTiles || []
                                                        const meta = {
                                                            nightLight: { label: qsTr("Night Light"), glyph: "nightlight" },
                                                            theme: { label: qsTr("Dark / Light Theme"), glyph: "palette" },
                                                            microphone: { label: qsTr("Microphone Mute"), glyph: "mic" },
                                                            dnd: { label: qsTr("Do Not Disturb"), glyph: "do_not_disturb_on" },
                                                            snip: { label: qsTr("Screen Snip"), glyph: "screenshot_region" }
                                                        }
                                                        const rows = []
                                                        for (let i = 0; i < active.length; i++) {
                                                            const id = active[i]
                                                            if (meta[id]) rows.push({ id: id, label: meta[id].label, glyph: meta[id].glyph, enabled: true, index: i, count: active.length })
                                                        }
                                                        const allIds = ["nightLight", "theme", "microphone", "dnd", "snip"]
                                                        for (let j = 0; j < allIds.length; j++) {
                                                            const id = allIds[j]
                                                            if (active.indexOf(id) === -1)
                                                                rows.push({ id: id, label: meta[id].label, glyph: meta[id].glyph, enabled: false, index: -1, count: active.length })
                                                        }
                                                        return rows
                                                    }
                                                    delegate: Rectangle {
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        implicitHeight: 36
                                                        radius: 9
                                                        color: win.theme.colors.backgroundSecondary
                                                        border.width: 1
                                                        border.color: win.theme.colors.cardBorder
                                                        RowLayout {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 10
                                                            anchors.rightMargin: 8
                                                            spacing: 8
                                                            SbGlyph { theme: win.theme; text: modelData.glyph; font.pixelSize: 15; color: modelData.enabled ? win.theme.colors.accent : win.theme.colors.textTertiary }
                                                            Text { Layout.fillWidth: true; text: modelData.label; color: modelData.enabled ? win.theme.colors.text : win.theme.colors.textSecondary; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                            PillButton {
                                                                visible: modelData.enabled && modelData.index > 0
                                                                text: "↑"
                                                                onClicked: ControlBus.moveQuickTile(modelData.id, -1)
                                                            }
                                                            PillButton {
                                                                visible: modelData.enabled && modelData.index < modelData.count - 1
                                                                text: "↓"
                                                                onClicked: ControlBus.moveQuickTile(modelData.id, 1)
                                                            }
                                                            MiniToggle {
                                                                checked: modelData.enabled
                                                                onToggled: ControlBus.toggleQuickTile(modelData.id)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Max visible notifications"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: ControlBus.controlCenterMaxNotifs <= 0 ? qsTr("All") : `${ControlBus.controlCenterMaxNotifs}`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                PillButton { visible: ControlBus.controlCenterMaxNotifs > 0; text: qsTr("All"); onClicked: ControlBus.setSetting("controlCenterMaxNotifs", 0) }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 5; to: 50; stepSize: 5
                                                value: ControlBus.controlCenterMaxNotifs <= 0 ? 50 : ControlBus.controlCenterMaxNotifs
                                                onMoved: v => ControlBus.setSetting("controlCenterMaxNotifs", Math.round(v))
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: ControlBus.controlCenterMutedApps.length > 0
                                                    ? qsTr("Muted notification apps (click to unmute):")
                                                    : qsTr("No muted apps. Mute any app from its header in Control Center.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
                                            }
                                            Flow {
                                                Layout.fillWidth: true
                                                visible: ControlBus.controlCenterMutedApps.length > 0
                                                spacing: 6
                                                Repeater {
                                                    model: ControlBus.controlCenterMutedApps
                                                    delegate: PillButton {
                                                        required property string modelData
                                                        text: `${modelData} ×`
                                                        onClicked: ControlBus.unmuteNotifApp(modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Notes & Todo left-edge panel preferences
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: ntWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: ntWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.notesTodoWidgetDef
                                        expanded: win.expandedWidget === "notestodo"
                                        onActivated: win.expandedWidget = expanded ? "" : "notestodo"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "notestodo" ? ntPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: ntPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "notestodo" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10

                                            HotkeyPicker {
                                                label: qsTr("Toggle hotkey")
                                                value: ControlBus.notesTodoHotkey
                                                defaultValue: "alt+shift+n"
                                                onHotkeyPicked: keys => ControlBus.setSetting("notesTodoHotkey", keys)
                                            }
                                            ToggleRow {
                                                title: qsTr("Open on left-edge hover")
                                                checked: ControlBus.notesTodoOpenOnHover
                                                onToggled: v => ControlBus.setSetting("notesTodoOpenOnHover", v)
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            EdgeTriggerRow {
                                                settingKey: "notesTodoEdgeScreen"
                                                currentValue: ControlBus.notesTodoEdgeScreen
                                            }
                                            ToggleRow {
                                                title: qsTr("Sync dated tasks with Clock calendar")
                                                checked: ControlBus.notesTodoSyncCalendar
                                                onToggled: v => ControlBus.setSetting("notesTodoSyncCalendar", v)
                                            }
                                            Text { text: qsTr("Default tab on open"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                PillButton { text: qsTr("Remember"); primary: ControlBus.notesTodoDefaultTab === "remember"; onClicked: ControlBus.setSetting("notesTodoDefaultTab", "remember") }
                                                PillButton { text: qsTr("Notes"); primary: ControlBus.notesTodoDefaultTab === "notes"; onClicked: ControlBus.setSetting("notesTodoDefaultTab", "notes") }
                                                PillButton { text: qsTr("Todo"); primary: ControlBus.notesTodoDefaultTab === "todo"; onClicked: ControlBus.setSetting("notesTodoDefaultTab", "todo") }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Panel width"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.notesTodoWidth}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 320; to: 440; stepSize: 10
                                                value: ControlBus.notesTodoWidth
                                                onMoved: v => ControlBus.setSetting("notesTodoWidth", Math.round(v))
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Panel height"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: ControlBus.notesTodoHeight <= 0 ? qsTr("Auto") : `${ControlBus.notesTodoHeight}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                PillButton {
                                                    visible: ControlBus.notesTodoHeight > 0
                                                    text: qsTr("Auto")
                                                    onClicked: ControlBus.setSetting("notesTodoHeight", 0)
                                                }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 360; to: 1080; stepSize: 20
                                                value: ControlBus.notesTodoHeight <= 0 ? 720 : ControlBus.notesTodoHeight
                                                onMoved: v => ControlBus.setSetting("notesTodoHeight", Math.round(v))
                                            }
                                        }
                                    }
                                }
                            }

                            // Performance Monitor edge drawer (left edge, bottom half) with dropdown settings.
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: perfWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: perfWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.performanceWidgetDef
                                        expanded: win.expandedWidget === "performance"
                                        onActivated: win.expandedWidget = expanded ? "" : "performance"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "performance" ? perfPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: perfPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "performance" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            EdgeTriggerRow {
                                                settingKey: "performanceEdgeScreen"
                                                currentValue: ControlBus.performanceEdgeScreen
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text {
                                                    text: qsTr("Refresh interval")
                                                    color: win.theme.colors.text
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                }
                                                Item { Layout.fillWidth: true }
                                                Text {
                                                    text: `${(ControlBus.performanceIntervalMs / 1000).toFixed(1)}s`
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 11
                                                    font.weight: Font.DemiBold
                                                }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 1000
                                                to: 4000
                                                stepSize: 250
                                                value: ControlBus.performanceIntervalMs
                                                onMoved: v => ControlBus.setSetting("performanceIntervalMs", Math.round(v / 250) * 250)
                                            }
                                        }
                                    }
                                }
                            }

                            // Hot Corners widget and its own interaction preferences
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: hotWidgetCol.implicitHeight + 24
                                ColumnLayout {
                                    id: hotWidgetCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.hotCornersWidgetDef
                                        expanded: win.expandedWidget === "hotcorners"
                                        onActivated: win.expandedWidget = expanded ? "" : "hotcorners"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "hotcorners" ? hotPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                                        ColumnLayout {
                                            id: hotPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "hotcorners" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            Text { text: qsTr("Left corner action"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                PillButton { text: qsTr("Brightness"); primary: ControlBus.hotCornersLeftAction === "brightness"; onClicked: ControlBus.setSetting("hotCornersLeftAction", "brightness") }
                                                PillButton { text: qsTr("Volume"); primary: ControlBus.hotCornersLeftAction === "volume"; onClicked: ControlBus.setSetting("hotCornersLeftAction", "volume") }
                                                PillButton { text: qsTr("Off"); primary: ControlBus.hotCornersLeftAction === "off"; onClicked: ControlBus.setSetting("hotCornersLeftAction", "off") }
                                            }
                                            Text { text: qsTr("Right corner action"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                PillButton { text: qsTr("Brightness"); primary: ControlBus.hotCornersRightAction === "brightness"; onClicked: ControlBus.setSetting("hotCornersRightAction", "brightness") }
                                                PillButton { text: qsTr("Volume"); primary: ControlBus.hotCornersRightAction === "volume"; onClicked: ControlBus.setSetting("hotCornersRightAction", "volume") }
                                                PillButton { text: qsTr("Off"); primary: ControlBus.hotCornersRightAction === "off"; onClicked: ControlBus.setSetting("hotCornersRightAction", "off") }
                                            }
                                            ToggleRow {
                                                title: qsTr("Show confirmation pill")
                                                checked: ControlBus.hotCornersShowOsd
                                                onToggled: v => ControlBus.setSetting("hotCornersShowOsd", v)
                                            }
                                            ToggleRow {
                                                title: qsTr("Invert scroll direction")
                                                checked: ControlBus.hotCornersInvertWheel
                                                onToggled: v => ControlBus.setSetting("hotCornersInvertWheel", v)
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Volume step"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.hotCornersVolumeStep}%`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 1; to: 15; stepSize: 1
                                                value: ControlBus.hotCornersVolumeStep
                                                onMoved: v => ControlBus.setSetting("hotCornersVolumeStep", Math.round(v))
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Brightness step"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.hotCornersBrightnessStep}%`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 1; to: 20; stepSize: 1
                                                value: ControlBus.hotCornersBrightnessStep
                                                onMoved: v => ControlBus.setSetting("hotCornersBrightnessStep", Math.round(v))
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Corner zone size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.hotCornersWidth} × ${ControlBus.hotCornersHeight}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            Text { text: qsTr("Width"); color: win.theme.colors.textSecondary; font.family: win.theme.popup.font.family; font.pixelSize: 11 }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 8; to: 32; stepSize: 1
                                                value: ControlBus.hotCornersWidth
                                                onMoved: v => ControlBus.setSetting("hotCornersWidth", Math.round(v))
                                            }
                                            Text { text: qsTr("Height"); color: win.theme.colors.textSecondary; font.family: win.theme.popup.font.family; font.pixelSize: 11 }
                                            SbSlider {
                                                Layout.fillWidth: true
                                                from: 8; to: 32; stepSize: 1
                                                value: ControlBus.hotCornersHeight
                                                onMoved: v => ControlBus.setSetting("hotCornersHeight", Math.round(v))
                                            }
                                        }
                                    }
                                }
                            }

                        }

                        // ABOUT
                        ColumnLayout {
                            id: aboutPage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "about" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "about" ? 1 : 0
                            transform: Translate { y: aboutPage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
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
                                        text: qsTr("A customizable Windows desktop bar with widgets, quick settings, a calendar, media controls, weather, and flexible appearance options.")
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
                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: qsTr("Weather data by Open-Meteo.com (CC BY 4.0)")
                                        color: win.theme.colors.textTertiary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 11
                                    }
                                }
                            }

                            Card {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 390

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 9

                                    Text {
                                        text: qsTr("Release history")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    ScrollView {
                                        id: aboutChangelogScroll
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        clip: true
                                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                        ColumnLayout {
                                            width: aboutChangelogScroll.availableWidth
                                            spacing: 12

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v4.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• New Active Window pill and Performance Monitor drawer.\n• Word-synced lyrics, new visualizer options and smoother media controls.\n• User profile header, reorderable quick tiles and per-app notification muting.\n• Bar and popup style controls, wallpaper transitions and per-monitor edge panels.\n• Fixes for Clear all notifications and widget positions after restart.\n• Removed the SimplyEnter command palette.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    lineHeight: 1.35
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v3.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• Left-edge Notes & Todo and Performance Monitor drawers, right-edge Control Center, Hot Corners, and wallpaper adaptive accent theming.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    lineHeight: 1.35
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v2.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• Arrange supported widgets in the left, center, or right section of the bar, and show or hide them from Settings.
• Expand the calendar with personal events, public holidays, configurable week layout, world clocks, and separate scrollable Upcoming and Holidays lists.
• Set low and critical battery warning levels and customize alert messages.
• Configure each Hot Corner for brightness, volume, or Off, with adjustable size and scroll steps.
• Countdown and stopwatch state is retained across bar reloads and restarts.
• Use a compact five-bar media visualizer and a separate detailed visualizer in the player; lyrics include improved matching, cached results, and retry handling.
• Long system-tray icon lists scroll inside a height-limited popup.
• Shared connection status and clearer offline states help widgets keep useful saved information visible.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 11
                                                }
                                            }

                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v1.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 12
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• Floating desktop bar with popouts and a first-launch setup wizard.
• Integrated settings and Wallpaper Accent, Dark, and Light appearance modes.
• Control Center with network, Bluetooth, volume, brightness, quick toggles, notifications, and Focus & Time tools.
• Clock with date, month navigation, and world clocks.
• Media playback controls, artwork, audio visualizers, lyrics, and optional artwork-based accent colors.
• Weather with city search, current conditions, hourly details, and a five-day forecast.
• Wallpaper gallery with grid and carousel views.
• Hot Corners, system tray, and battery status widget.")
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
            }
        }
    }
}
