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
        { id: "widgets", icon: "widgets", label: qsTr("Widgets") },
        { id: "about", icon: "info", label: qsTr("About") }
    ]

    // Bar widget switches and panel assignments. defaultSlot mirrors
    // config.yaml, so an empty position map matches the shipped bar.
    readonly property var barWidgetDefs: [
        { id: "weather", icon: "partly_cloudy_day", label: qsTr("Weather"), subtitle: qsTr("Current conditions and the forecast."), enabledKey: "weatherEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "clock", icon: "schedule", label: qsTr("Clock"), subtitle: qsTr("Time, date, world clocks and calendar."), enabledKey: "clockEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "media", icon: "music_note", label: qsTr("Media"), subtitle: qsTr("Now-playing island with controls and lyrics."), enabledKey: "mediaEnabled", defaultSlot: "center", defaultEnabled: true },
        { id: "systray", icon: "apps", label: qsTr("System Tray"), subtitle: qsTr("Pinned and overflow tray icons."), enabledKey: "systrayEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "battery", icon: "battery_charging_full", label: qsTr("Battery"), subtitle: qsTr("Charge level, alerts and the ring card."), enabledKey: "batteryEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "statuspill", icon: "wifi", label: qsTr("Connectivity Pill"), subtitle: qsTr("Wi-Fi, Bluetooth and volume indicator."), enabledKey: "controlCenterPillEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "wallpapers", icon: "wallpaper", label: qsTr("Wallpapers"), subtitle: qsTr("Gallery icon in the bar and custom hotkey."), enabledKey: "wallpapersShowInBar", defaultSlot: "right", defaultEnabled: false }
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

    readonly property var hotCornersWidgetDef: ({
        id: "hotcorners",
        icon: "ads_click",
        label: qsTr("Hot Corners"),
        subtitle: qsTr("Adjust volume or brightness by scrolling in a top corner."),
        enabledKey: "hotCornersEnabled"
    })

    readonly property var simplyEnterWidgetDef: ({
        id: "simplyenter",
        icon: "bolt",
        label: qsTr("SimplyEnter"),
        subtitle: qsTr("Center-screen quick command, instant math and launcher."),
        enabledKey: "simplyEnterEnabled"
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
            `$y = (Get-Command yasbc.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1); if (-not $y) { $y = 'C:\\Program Files\\YASB\\yasbc.exe' }; & $y ${action}`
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
    x: Math.round(Screen.virtualX + (Screen.width - width) / 2)
    y: Math.round(Screen.virtualY + (Screen.height - height) / 2)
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
        Behavior on color { ColorAnimation { duration: 150 } }

        Rectangle {
            x: mtoggle.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 9
            color: mtoggle.checked ? win.theme.colors.textOnAccent : win.theme.colors.text
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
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
        Behavior on color { ColorAnimation { duration: 150 } }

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

    // A single, consistent header for every widget: icon, name, short description, toggle.
    // Clicking the descriptive area expands the widget's own options below it.
    component WidgetSummaryRow: RowLayout {
        id: widgetSummary
        required property var widget
        property bool expanded: false
        signal activated()

        Layout.fillWidth: true
        spacing: 10

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 42

            RowLayout {
                anchors.fill: parent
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
                    text: widgetSummary.expanded ? "expand_less" : "expand_more"
                    color: win.theme.colors.textTertiary
                    font.family: win.theme.popup.iconFont.family
                    font.pixelSize: 18
                }
            }

            MouseArea {
                anchors.fill: parent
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
                        implicitHeight: win.currentPage === "general" ? generalPage.implicitHeight
                            : win.currentPage === "appearance" ? appearancePage.implicitHeight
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

                                    Slider {
                                        Layout.fillWidth: true
                                        from: 0.45
                                        to: 0.95
                                        stepSize: 0.05
                                        value: ControlBus.surfaceOpacity
                                        onMoved: ControlBus.setSetting("surfaceOpacity", value)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Bar Corner Radius")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 13
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: `${ControlBus.barRadius}px`
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                    }

                                    Slider {
                                        Layout.fillWidth: true
                                        from: 8
                                        to: 24
                                        stepSize: 1
                                        value: ControlBus.barRadius
                                        onMoved: ControlBus.setSetting("barRadius", Math.round(value))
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
                                        text: qsTr("Open a widget to change its position and options. Each widget keeps its settings together.")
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: weatherPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "weather" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                        Behavior on height { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: clockPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "clock" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: mediaPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "media" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                                            spacing: 10
                                            WidgetPositionRow { widgetId: "media" }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                            Text {
                                                Layout.fillWidth: true
                                                wrapMode: Text.WordWrap
                                                text: qsTr("Customize the now-playing island, artwork accent, visualizer and lyrics.")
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
                                                title: qsTr("Audio Visualizer")
                                                subtitle: qsTr("Show spectrum bars in the media popout.")
                                                checked: ControlBus.mediaShowVisualizer
                                                onToggled: v => ControlBus.setSetting("mediaShowVisualizer", v)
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
                                                Slider {
                                                    Layout.fillWidth: true
                                                    from: -1000
                                                    to: 1000
                                                    stepSize: 50
                                                    value: ControlBus.mediaLyricsOffsetMs
                                                    onMoved: ControlBus.setSetting("mediaLyricsOffsetMs", Math.round(value / 50) * 50)
                                                }
                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("Positive values delay the highlighted line; negative values bring it forward.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: 10
                                                }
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: systrayPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "systray" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: batteryPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "battery" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: statusPillPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "statuspill" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: wallpaperPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "wallpapers" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                                            spacing: 10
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
                                                text: qsTr("Choose the folder used by the wallpaper gallery. Alt+E opens the gallery even when its bar icon is off.")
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: ccPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "controlcenter" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 320; to: 440; stepSize: 10
                                                value: ControlBus.controlCenterWidth
                                                onMoved: ControlBus.setSetting("controlCenterWidth", Math.round(value))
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
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 360; to: 1080; stepSize: 20
                                                value: ControlBus.controlCenterHeight <= 0 ? 720 : ControlBus.controlCenterHeight
                                                onMoved: ControlBus.setSetting("controlCenterHeight", Math.round(value))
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: ntPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "notestodo" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 320; to: 440; stepSize: 10
                                                value: ControlBus.notesTodoWidth
                                                onMoved: ControlBus.setSetting("notesTodoWidth", Math.round(value))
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
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 360; to: 1080; stepSize: 20
                                                value: ControlBus.notesTodoHeight <= 0 ? 720 : ControlBus.notesTodoHeight
                                                onMoved: ControlBus.setSetting("notesTodoHeight", Math.round(value))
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
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: hotPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "hotcorners" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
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
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 1; to: 15; stepSize: 1
                                                value: ControlBus.hotCornersVolumeStep
                                                onMoved: ControlBus.setSetting("hotCornersVolumeStep", Math.round(value))
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Brightness step"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.hotCornersBrightnessStep}%`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 1; to: 20; stepSize: 1
                                                value: ControlBus.hotCornersBrightnessStep
                                                onMoved: ControlBus.setSetting("hotCornersBrightnessStep", Math.round(value))
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Corner zone size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.hotCornersWidth} × ${ControlBus.hotCornersHeight}px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            Text { text: qsTr("Width"); color: win.theme.colors.textSecondary; font.family: win.theme.popup.font.family; font.pixelSize: 11 }
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 8; to: 32; stepSize: 1
                                                value: ControlBus.hotCornersWidth
                                                onMoved: ControlBus.setSetting("hotCornersWidth", Math.round(value))
                                            }
                                            Text { text: qsTr("Height"); color: win.theme.colors.textSecondary; font.family: win.theme.popup.font.family; font.pixelSize: 11 }
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 8; to: 32; stepSize: 1
                                                value: ControlBus.hotCornersHeight
                                                onMoved: ControlBus.setSetting("hotCornersHeight", Math.round(value))
                                            }
                                        }
                                    }
                                }
                            }

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: simplyEnterCol.implicitHeight + 24
                                ColumnLayout {
                                    id: simplyEnterCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    WidgetSummaryRow {
                                        widget: win.simplyEnterWidgetDef
                                        expanded: win.expandedWidget === "simplyenter"
                                        onActivated: win.expandedWidget = expanded ? "" : "simplyenter"
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: win.expandedWidget === "simplyenter" ? simplyEnterPrefs.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            id: simplyEnterPrefs
                                            width: parent.width
                                            anchors.top: parent.top
                                            opacity: win.expandedWidget === "simplyenter" ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                                            spacing: 10

                                            HotkeyPicker {
                                                label: qsTr("Toggle hotkey")
                                                value: ControlBus.simplyEnterHotkey
                                                defaultValue: "alt+space"
                                                onHotkeyPicked: keys => ControlBus.setSetting("simplyEnterHotkey", keys)
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: qsTr("Palette width"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: `${ControlBus.simplyEnterWidth} px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            }
                                            Slider {
                                                Layout.fillWidth: true
                                                from: 420; to: 680; stepSize: 10
                                                value: ControlBus.simplyEnterWidth
                                                onMoved: ControlBus.setSetting("simplyEnterWidth", Math.round(value))
                                            }
                                            Text { text: qsTr("Default web search engine"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                PillButton { text: qsTr("Google"); primary: ControlBus.simplyEnterSearchEngine === "google"; onClicked: ControlBus.setSetting("simplyEnterSearchEngine", "google") }
                                                PillButton { text: qsTr("DuckDuckGo"); primary: ControlBus.simplyEnterSearchEngine === "duckduckgo"; onClicked: ControlBus.setSetting("simplyEnterSearchEngine", "duckduckgo") }
                                                PillButton { text: qsTr("Bing"); primary: ControlBus.simplyEnterSearchEngine === "bing"; onClicked: ControlBus.setSetting("simplyEnterSearchEngine", "bing") }
                                            }
                                            ToggleRow {
                                                title: qsTr("Instant math evaluator (=)")
                                                checked: ControlBus.simplyEnterMathEnabled
                                                onToggled: v => ControlBus.setSetting("simplyEnterMathEnabled", v)
                                            }
                                            ToggleRow {
                                                title: qsTr("Show quick bar & Windows commands")
                                                checked: ControlBus.simplyEnterCommandsEnabled
                                                onToggled: v => ControlBus.setSetting("simplyEnterCommandsEnabled", v)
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
