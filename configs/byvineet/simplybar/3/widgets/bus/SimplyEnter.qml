pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Common
import Yasb.Themes

Window {
    id: win

    required property Theme theme

    readonly property int panelWidth: ControlBus.simplyEnterWidth
    readonly property int maxVisibleRows: 6
    readonly property int rowHeight: 46

    property string query: ""
    property int selectedIndex: 0
    property bool closing: false
    property bool busy: false
    property string copiedBadge: ""

    property real animProgress: 0
    property real yOffset: 12

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    width: panelWidth + 24
    height: Math.min(460, Math.max(120, card.implicitHeight + 24))
    x: {
        const sx = win.screen ? win.screen.virtualX : 0
        const sw = win.screen ? win.screen.width : Screen.width
        return Math.round(sx + (sw - width) / 2)
    }
    y: {
        const sy = win.screen ? win.screen.virtualY : 0
        const sh = win.screen ? win.screen.height : Screen.height
        return Math.round(sy + (sh - height) / 2)
    }

    WindowsTheme { id: winTheme }
    DoNotDisturb { id: dnd }
    PowerSession { id: session }
    AudioOutput { id: speakers }

    Process {
        id: launcherProc
        onFinished: win.busy = false
        onFailed: win.busy = false
    }

    TextEdit {
        id: clipboardHelper
        visible: false
    }

    Timer {
        id: copiedTimer
        interval: 1200
        onTriggered: win.copiedBadge = ""
    }

    function openPalette(): void {
        if (!ControlBus.simplyEnterEnabled)
            return
        closing = false
        closeAnim.stop()
        query = ""
        selectedIndex = 0
        copiedBadge = ""
        busy = false
        ControlBus.simplyEnterOpen = true
        show()
        raise()
        requestActivate()
        openAnim.restart()
        Qt.callLater(() => {
            searchInput.forceActiveFocus()
            searchInput.selectAll()
        })
    }

    function closePalette(): void {
        if (!visible || closing)
            return
        closing = true
        openAnim.stop()
        closeAnim.restart()
    }

    function togglePalette(): void {
        if (visible && !closing)
            closePalette()
        else
            openPalette()
    }

    onActiveChanged: {
        if (!active && visible && !closing)
            closePalette()
    }

    ParallelAnimation {
        id: openAnim
        NumberAnimation {
            target: win
            property: "animProgress"
            from: 0
            to: 1
            duration: ControlBus.motionSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ControlBus.motionSpatialCurve
        }
        NumberAnimation {
            target: win
            property: "yOffset"
            from: 12
            to: 0
            duration: ControlBus.motionSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ControlBus.motionSpatialCurve
        }
    }

    SequentialAnimation {
        id: closeAnim
        ParallelAnimation {
            NumberAnimation {
                target: win
                property: "animProgress"
                to: 0
                duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ControlBus.motionFadeOutCurve
            }
            NumberAnimation {
                target: win
                property: "yOffset"
                to: 8
                duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: ControlBus.motionFadeOutCurve
            }
        }
        ScriptAction {
            script: {
                win.closing = false
                win.hide()
                ControlBus.simplyEnterOpen = false
            }
        }
    }

    function copyText(value: string): void {
        clipboardHelper.text = String(value)
        clipboardHelper.selectAll()
        clipboardHelper.copy()
        copiedBadge = qsTr("Copied")
        copiedTimer.restart()
    }

    function evaluateMath(rawInput: string): string {
        let expr = String(rawInput || "").trim()
        if (expr.startsWith("="))
            expr = expr.slice(1).trim()
        if (!expr)
            return ""
        // Support "18% of 2400"
        expr = expr.replace(/(\d+(?:\.\d+)?)\s*%\s*of\s*(\d+(?:\.\d+)?)/gi, "(($1/100)*$2)")
        // Support trailing percent like "50% * 200"
        expr = expr.replace(/(\d+(?:\.\d+)?)\s*%/g, "($1/100)")
        // Allow only safe math tokens and Math.* helpers
        const safe = expr
            .replace(/\bsqrt\s*\(/gi, "Math.sqrt(")
            .replace(/\babs\s*\(/gi, "Math.abs(")
            .replace(/\bround\s*\(/gi, "Math.round(")
            .replace(/\bfloor\s*\(/gi, "Math.floor(")
            .replace(/\bceil\s*\(/gi, "Math.ceil(")
            .replace(/\bpow\s*\(/gi, "Math.pow(")
            .replace(/\bpi\b/gi, "Math.PI")
        const stripped = safe.replace(/Math\.(sqrt|abs|round|floor|ceil|pow|PI)/g, "")
        if (!/^[0-9+\-*/().,\s]+$/.test(stripped) || !/[0-9]/.test(stripped))
            return ""
        if (!/[+\-*/%]/.test(expr) && !/Math\./.test(safe))
            return ""
        try {
            const fn = new Function(`"use strict"; return (${safe});`)
            const res = fn()
            if (typeof res === "number" && isFinite(res))
                return Number.isInteger(res) ? String(res) : String(Number(res.toFixed(6)))
        } catch (e) { }
        return ""
    }

    readonly property var builtInCommands: [
        { id: "cc", title: qsTr("Toggle Control Center"), subtitle: qsTr("Quick settings & app mixer"), glyph: "tune", keywords: "control center wifi bluetooth volume brightness mixer" },
        { id: "notes", title: qsTr("Open Notes & Todo"), subtitle: qsTr("Capture notes and tasks"), glyph: "checklist", keywords: "notes todo tasks checklist" },
        { id: "settings", title: qsTr("SimplyBar Settings"), subtitle: qsTr("Configure bar, widgets & hotkeys"), glyph: "settings", keywords: "simplybar settings preferences config" },
        { id: "appearance", title: qsTr("Appearance & Accent"), subtitle: qsTr("Theme, opacity & corner radius"), glyph: "palette", keywords: "appearance theme accent color opacity radius" },
        { id: "theme", title: qsTr("Toggle Dark / Light Mode"), subtitle: qsTr("Switch Windows color scheme"), glyph: "dark_mode", keywords: "dark light mode theme windows" },
        { id: "dnd", title: qsTr("Toggle Do Not Disturb"), subtitle: qsTr("Silence or allow notifications"), glyph: "do_not_disturb_on", keywords: "dnd do not disturb focus notifications mute" },
        { id: "mute", title: qsTr("Mute / Unmute Audio"), subtitle: qsTr("Toggle master output mute"), glyph: speakers.muted ? "volume_up" : "volume_off", keywords: "mute unmute sound audio speaker volume" },
        { id: "taskmgr", title: qsTr("Task Manager"), subtitle: qsTr("Inspect CPU, memory & processes"), glyph: "monitoring", keywords: "task manager cpu ram processes performance" },
        { id: "power", title: qsTr("Power & Battery Settings"), subtitle: qsTr("Windows power plans & sleep"), glyph: "battery_charging_full", keywords: "battery power sleep mode efficiency" },
        { id: "sound", title: qsTr("Sound Settings"), subtitle: qsTr("Output, input & spatial audio"), glyph: "speaker", keywords: "sound audio output headphones microphone" },
        { id: "display", title: qsTr("Display Settings"), subtitle: qsTr("Resolution, scale & night light"), glyph: "display_settings", keywords: "display monitor screen resolution night light" },
        { id: "lock", title: qsTr("Lock Screen"), subtitle: qsTr("Lock this Windows session"), glyph: "lock", keywords: "lock screen security" },
        { id: "sleep", title: qsTr("Sleep PC"), subtitle: qsTr("Put device to sleep"), glyph: "bedtime", keywords: "sleep suspend pc" }
    ]

    readonly property var results: {
        const raw = query.trim()
        const list = []

        const mathAns = ControlBus.simplyEnterMathEnabled ? evaluateMath(raw) : ""
        if (mathAns !== "") {
            list.push({
                kind: "math",
                id: "math",
                title: mathAns,
                subtitle: qsTr("Press Enter to copy result"),
                glyph: "calculate",
                payload: mathAns
            })
        }

        const cmdQuery = raw.startsWith(">") ? raw.slice(1).trim().toLowerCase() : raw.toLowerCase()
        const isWebPrefix = raw.startsWith("?")
        const isMathPrefix = raw.startsWith("=")

        if (ControlBus.simplyEnterCommandsEnabled && !isWebPrefix && !isMathPrefix) {
            for (let i = 0; i < builtInCommands.length; ++i) {
                const c = builtInCommands[i]
                if (!cmdQuery || c.title.toLowerCase().includes(cmdQuery)
                    || c.subtitle.toLowerCase().includes(cmdQuery)
                    || c.keywords.includes(cmdQuery)) {
                    list.push({
                        kind: "builtin",
                        id: c.id,
                        title: c.title,
                        subtitle: c.subtitle,
                        glyph: c.glyph,
                        payload: c.id
                    })
                }
            }
        }

        if (raw.startsWith("http://") || raw.startsWith("https://") || raw.startsWith("ms-settings:")) {
            list.push({
                kind: "url",
                id: "url",
                title: qsTr("Open %1").arg(raw),
                subtitle: qsTr("Launch in default handler"),
                glyph: "open_in_new",
                payload: raw
            })
        } else if (raw.startsWith(">") && raw.slice(1).trim().length > 0) {
            const cmd = raw.slice(1).trim()
            list.push({
                kind: "exec",
                id: "exec",
                title: qsTr("Run \"%1\"").arg(cmd),
                subtitle: qsTr("Execute Windows command or app"),
                glyph: "terminal",
                payload: cmd
            })
        } else if (raw.length > 0 && !isMathPrefix) {
            const webQ = isWebPrefix ? raw.slice(1).trim() : raw
            if (webQ.length > 0) {
                list.push({
                    kind: "web",
                    id: "web",
                    title: qsTr("Search web for \"%1\"").arg(webQ),
                    subtitle: ControlBus.simplyEnterSearchEngine === "duckduckgo"
                        ? qsTr("Open DuckDuckGo search in browser")
                        : ControlBus.simplyEnterSearchEngine === "bing"
                            ? qsTr("Open Bing search in browser")
                            : qsTr("Open Google search in browser"),
                    glyph: "travel_explore",
                    payload: webQ
                })
                if (!isWebPrefix && list.length < 4) {
                    list.push({
                        kind: "exec",
                        id: "exec_fallback",
                        title: qsTr("Run \"%1\"").arg(raw),
                        subtitle: qsTr("Launch app or command"),
                        glyph: "terminal",
                        payload: raw
                    })
                }
            }
        }

        return list.slice(0, 12)
    }

    onResultsChanged: {
        if (selectedIndex >= results.length)
            selectedIndex = Math.max(0, results.length - 1)
    }

    function executeItem(item): void {
        if (!item)
            return
        switch (item.kind) {
        case "math":
            copyText(item.payload)
            return
        case "builtin":
            switch (item.payload) {
            case "cc": ControlBus.toggle(""); break
            case "notes": ControlBus.toggleNotesTodo(""); break
            case "settings": ControlBus.openSettings("general"); break
            case "appearance": ControlBus.openSettings("appearance"); break
            case "theme": winTheme.toggle(); break
            case "dnd": dnd.toggle(ControlBus.controlCenterDndMode); break
            case "mute": speakers.toggleMute(); break
            case "taskmgr":
                busy = true
                launcherProc.command = ["taskmgr"]
                launcherProc.run()
                break
            case "power": Qt.openUrlExternally("ms-settings:powersleep"); break
            case "sound": Qt.openUrlExternally("ms-settings:sound"); break
            case "display": Qt.openUrlExternally("ms-settings:display"); break
            case "lock": session.run("lock"); break
            case "sleep": session.run("sleep"); break
            }
            closePalette()
            return
        case "url":
            Qt.openUrlExternally(item.payload)
            closePalette()
            return
        case "web":
            const base = ControlBus.simplyEnterSearchEngine === "duckduckgo"
                ? "https://duckduckgo.com/?q="
                : ControlBus.simplyEnterSearchEngine === "bing"
                    ? "https://www.bing.com/search?q="
                    : "https://www.google.com/search?q="
            Qt.openUrlExternally(base + encodeURIComponent(item.payload))
            closePalette()
            return
        case "exec":
            busy = true
            launcherProc.command = [
                "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
                `Start-Process -FilePath '${String(item.payload).replace(/'/g, "''")}'`
            ]
            launcherProc.run()
            closePalette()
            return
        }
    }

    Item {
        anchors.fill: parent

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 12 + win.yOffset
            width: win.panelWidth
            implicitHeight: contentCol.implicitHeight + 24
            radius: win.theme.popup.radius
            color: win.theme.popup.background
            border.width: 1
            border.color: win.theme.colors.border
            opacity: win.animProgress
            scale: 0.94 + 0.06 * win.animProgress
            transformOrigin: Item.Center

            Behavior on implicitHeight {
                enabled: win.visible && !win.closing
                NumberAnimation {
                    duration: ControlBus.motionSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: ControlBus.motionSpatialCurve
                }
            }

            ColumnLayout {
                id: contentCol
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Search & Command Input Bar
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: Math.max(10, win.theme.popup.radius - 6)
                    color: Qt.alpha(win.theme.colors.text, win.theme.dark ? 0.06 : 0.04)
                    border.width: 1
                    border.color: searchInput.activeFocus
                        ? Qt.alpha(win.theme.colors.accent, 0.55)
                        : Qt.alpha(win.theme.colors.text, 0.10)

                    Behavior on border.color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 10

                        SbGlyph {
                            id: seLeadGlyph
                            theme: win.theme
                            text: win.busy ? "progress_activity"
                                : win.query.trim().startsWith("=") ? "calculate"
                                : win.query.trim().startsWith("?") ? "travel_explore"
                                : win.query.trim().startsWith(">") ? "terminal"
                                : "bolt"
                            color: win.theme.colors.accent
                            font.pixelSize: 18

                            RotationAnimation on rotation {
                                running: win.busy
                                from: 0
                                to: 360
                                duration: 850
                                loops: Animation.Infinite
                                onStopped: seLeadGlyph.rotation = 0
                            }
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            text: win.query
                            onTextChanged: {
                                if (win.query !== text) {
                                    win.query = text
                                    win.selectedIndex = 0
                                }
                            }
                            color: win.theme.colors.text
                            selectionColor: Qt.alpha(win.theme.colors.accent, 0.35)
                            selectedTextColor: win.theme.colors.text
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            clip: true

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: searchInput.text.length === 0
                                text: qsTr("SimplyEnter — type a command, =math, >app, or ?search")
                                color: win.theme.colors.textTertiary
                                font: searchInput.font
                                elide: Text.ElideRight
                            }

                            Keys.onEscapePressed: win.closePalette()
                            Keys.onUpPressed: {
                                if (win.results.length > 0)
                                    win.selectedIndex = (win.selectedIndex - 1 + win.results.length) % win.results.length
                            }
                            Keys.onDownPressed: {
                                if (win.results.length > 0)
                                    win.selectedIndex = (win.selectedIndex + 1) % win.results.length
                            }
                            Keys.onReturnPressed: {
                                if (win.results.length > 0)
                                    win.executeItem(win.results[win.selectedIndex])
                            }
                            Keys.onEnterPressed: {
                                if (win.results.length > 0)
                                    win.executeItem(win.results[win.selectedIndex])
                            }
                        }

                        Rectangle {
                            visible: win.copiedBadge !== ""
                            implicitWidth: copiedLbl.implicitWidth + 12
                            implicitHeight: 22
                            radius: 11
                            color: Qt.alpha(win.theme.colors.success, 0.18)

                            Text {
                                id: copiedLbl
                                anchors.centerIn: parent
                                text: win.copiedBadge
                                color: win.theme.colors.success
                                font.family: win.theme.popup.font.family
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                        }

                        SbIconButton {
                            theme: win.theme
                            visible: win.query.length > 0
                            glyph: "close"
                            iconSize: 14
                            boxSize: 24
                            cornerRadius: 12
                            tip: qsTr("Clear")
                            iconColor: win.theme.colors.textSecondary
                            onClicked: {
                                win.query = ""
                                searchInput.forceActiveFocus()
                            }
                        }
                    }
                }

                // Results List
                ListView {
                    id: resultsList
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(win.maxVisibleRows, win.results.length) * win.rowHeight
                    visible: win.results.length > 0
                    clip: true
                    interactive: win.results.length > win.maxVisibleRows
                    currentIndex: win.selectedIndex
                    model: win.results
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        policy: resultsList.contentHeight > resultsList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    }

                    delegate: Item {
                        id: rowItem
                        required property var modelData
                        required property int index
                        readonly property bool selected: win.selectedIndex === index

                        width: resultsList.width
                        height: win.rowHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.topMargin: 2
                            anchors.bottomMargin: 2
                            radius: Math.max(8, win.theme.popup.radius - 8)
                            color: rowItem.selected
                                ? Qt.alpha(win.theme.colors.accent, win.theme.dark ? 0.22 : 0.14)
                                : (rowArea.containsMouse ? win.theme.colors.hover : "transparent")
                            border.width: rowItem.selected ? 1 : 0
                            border.color: Qt.alpha(win.theme.colors.accent, 0.42)

                            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    radius: 9
                                    color: rowItem.selected
                                        ? Qt.alpha(win.theme.colors.accent, 0.22)
                                        : Qt.alpha(win.theme.colors.text, win.theme.dark ? 0.06 : 0.05)

                                    SbGlyph {
                                        theme: win.theme
                                        anchors.centerIn: parent
                                        text: rowItem.modelData.glyph
                                        color: rowItem.selected ? win.theme.colors.accent : win.theme.colors.textSecondary
                                        font.pixelSize: 16
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: rowItem.modelData.title
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                        font.weight: rowItem.selected ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: rowItem.modelData.subtitle
                                        color: win.theme.colors.textTertiary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    visible: rowItem.selected
                                    text: rowItem.modelData.kind === "math" ? qsTr("Copy") : qsTr("Run")
                                    color: win.theme.colors.accent
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                            }

                            MouseArea {
                                id: rowArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: win.selectedIndex = rowItem.index
                                onClicked: win.executeItem(rowItem.modelData)
                            }
                        }
                    }
                }

                // Footer Hints
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("↑↓ Navigate  ·  Enter Run  ·  Esc Close")
                        color: win.theme.colors.textTertiary
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 10
                    }

                    Text {
                        text: qsTr("SimplyEnter")
                        color: win.theme.colors.accent
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        opacity: 0.85
                    }
                }
            }
        }
    }
}
