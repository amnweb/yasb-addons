pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: claude

    component Icons: QtObject {
        // After the label while Claude Code's sign-in has run out
        property string expired
        property string refresh
        property string website
        property string info
        property string warning
    }

    component Settings: QtObject {
        required property Theme theme

        // How often the usage is fetched, in milliseconds, from 30000 to 3600000. Anthropic refuses requests that come too
        // often; the widget then waits up to 4 times as long and keeps the last limits
        property int updateInterval: 300000
        // Whether Claude Code's session logs are scanned for the tokens it used, shown in the popup; the scan runs in the
        // background, and the section shows once it ends
        property bool tokenHistory: true
        // How often the logs are scanned, in milliseconds, from 30000 to 3600000
        property int scanInterval: 120000
        // Whether tokens read back from the prompt cache count in the totals; they are nearly all of a long session's
        // tokens, so the popup shows them on their own
        property bool countCacheRead: false
        // "monday" or "sunday"
        property string weekStartsOn: "monday"
        // Whether Claude's status is checked and shown in the popup
        property bool checkStatus: true
        // How often the status is checked, in milliseconds, from 60000 to 3600000
        property int statusInterval: 300000
        // "24h" or "12h"
        property string timeFormat: "24h"
        // Label placeholders: {limit} and {limit_reset} are the limit that applies now, as Anthropic picks it.
        // {five_hour}, {seven_day}, {five_hour_reset} and {seven_day_reset} are -- on a plan without that limit.
        // {session_tokens}, {today_tokens}, {week_tokens}, {month_tokens}, {year_tokens} and {status_text}
        property string label: "Claude {limit}%"
        property string alternateLabel: "Claude {seven_day}%"
        // The label while Claude Code is not signed in, so there are no limits but there is the token history
        property string signedOutLabel: "Claude {today_tokens}"
        // The period the token history opens on: today, week, month or year
        property string defaultPeriod: "today"
        // The warning glyph after the label while Claude Code's sign-in has run out
        property bool showExpired: true
        property bool tooltip: true
        // Hotkey that opens the popup, such as "alt+shift+c"
        property string hotkey: ""
        // A limit takes cautionColor and criticalColor when Anthropic marks it so
        property color accentColor: theme.colors.accent
        property color cautionColor: theme.colors.warning
        property color criticalColor: theme.colors.critical
        // Claude's status: all good, and the dot while it is not known
        property color successColor: theme.colors.success
        property color unknownColor: theme.colors.textDisabled
        // Text on the bar takes the theme's colour, and the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        readonly property Icons icons: Icons {
            expired: "\ue7ba"
            refresh: "\ue72c"
            website: "\ue8a7"
            info: "\ue946"
            warning: "\ue7ba"
        }
        property int popupWidth: 344
        // Popup alignment relative to the widget on a horizontal bar: "left", "right" or "center"
        property string popupAlignment: "center"
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        // Supporting text, and labels, times and other text to read last
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupMutedTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        // The models in the token chart, from the most used this year, and what is left over
        property list<color> modelColors: theme.dark
            ? ["#338ced", "#e76624", "#00a888", "#d28e05", "#e24d8b", "#0aac23", "#9887ef", "#eb6263"]
            : ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647"]
        property color otherModelsColor: theme.colors.textDisabled
        // The box around a message
        property color popupBoxColor: theme.colors.card
        property color popupBoxBorderColor: theme.colors.cardBorder
        // Behind the chosen period, and the bar under the pointer
        property color popupSelectedColor: theme.colors.selected
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        // How much of each limit is used
        property font limitFont
        limitFont.family: theme.popup.font.family
        limitFont.pixelSize: 20
        limitFont.weight: 600
        // The tokens of each period
        property font tokensFont
        tokensFont.family: theme.popup.font.family
        tokensFont.pixelSize: 13
        tokensFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: claude.settings.popupIconFont.family
        font.weight: claude.settings.popupIconFont.weight
        font.variableAxes: claude.settings.popupIconFont.variableAxes
    }

    // Text in the popup: plain, cut short with an ellipsis rather than widening a row
    component PopupText: Text {
        Layout.minimumWidth: 0
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: claude.settings.popupTextColor
        font: claude.settings.popupFont
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: claude.settings.popupDividerColor
    }

    // The tokens in each hour, day or month of a period, split by model
    component TokenChart: Item {
        id: chart

        property var bars: []
        property var models: []
        // The bar under the pointer, -1 for none
        readonly property int hovered: chartArea.containsMouse
            ? Math.max(0, Math.min(bars.length - 1, Math.floor(chartArea.mouseX / slotWidth))) : -1
        readonly property real highest: usage.roundUp(Math.max(1, ...bars.map(bar => bar.total)))
        readonly property real slotWidth: (width - 40) / Math.max(1, bars.length)
        // Room over the plot for half of the top number, and under it for the labels
        readonly property int plotTop: 8
        readonly property int plotHeight: height - plotTop - 22
        // From the bottom of each bar, in the same order in all of them
        readonly property var stack: [...models].sort((left, right) => left.rank - right.rank)

        function tokensOf(bar: var, entry: var): real {
            return entry.models.reduce((sum, model) => sum + (bar.tokens[model] ?? 0), 0)
        }

        implicitHeight: 118

        Repeater {
            model: [1, 0.5, 0]

            delegate: Item {
                id: gridLine

                required property real modelData

                y: chart.plotTop + Math.round(chart.plotHeight * (1 - modelData))
                width: chart.width
                height: 1

                Rectangle {
                    width: parent.width - 40
                    height: 1
                    color: claude.settings.popupDividerColor
                }

                PopupText {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: gridLine.modelData > 0
                    text: claude.compact(chart.highest * gridLine.modelData)
                    color: claude.settings.popupMutedTextColor
                    font: claude.settings.popupSmallFont
                }
            }
        }

        Rectangle {
            x: chart.hovered * chart.slotWidth
            y: chart.plotTop
            width: chart.slotWidth
            height: chart.plotHeight
            visible: chart.hovered >= 0
            radius: Math.min(4, width / 4)
            color: claude.settings.popupSelectedColor
        }

        // Made once for each bar and model, so new numbers only change their sizes
        Repeater {
            model: chart.bars.length

            delegate: Item {
                id: slot

                required property int index
                readonly property var bar: chart.bars[index] ?? ({ label: "", total: 0, tokens: {} })

                x: index * chart.slotWidth
                width: chart.slotWidth
                height: chart.height

                Repeater {
                    model: chart.stack.length

                    delegate: Rectangle {
                        required property int index
                        readonly property var entry: chart.stack[index] ?? ({ models: [], color: "transparent" })
                        readonly property real below: chart.stack.slice(0, index)
                            .reduce((sum, other) => sum + chart.tokensOf(slot.bar, other), 0)
                        readonly property real own: chart.tokensOf(slot.bar, entry)
                        // The top one that can be seen
                        readonly property bool last: chart.plotHeight * (slot.bar.total - below - own) / chart.highest < 1
                        readonly property real size: chart.plotHeight * own / chart.highest

                        anchors.horizontalCenter: parent?.horizontalCenter
                        width: Math.min(16, Math.max(3, Math.floor(slot.width) - 3))
                        // A gap over every part but the last
                        height: Math.max(1, size - (last ? 0 : 1))
                        y: chart.plotTop + chart.plotHeight - chart.plotHeight * below / chart.highest - height
                        visible: size >= 1
                        topLeftRadius: last ? Math.min(3, height) : 0
                        topRightRadius: topLeftRadius
                        color: chart.hovered === slot.index ? Qt.lighter(entry.color, 1.25) : entry.color
                    }
                }

                PopupText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    text: slot.bar.label
                    color: claude.settings.popupMutedTextColor
                    font: claude.settings.popupSmallFont
                }
            }
        }

        MouseArea {
            id: chartArea

            width: chart.slotWidth * chart.bars.length
            height: parent.height
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }
    }

    // A message in a box: an icon, a title and a line under it
    component InfoBox: Rectangle {
        id: infoBox

        property var message: null

        Layout.fillWidth: true
        implicitHeight: infoText.implicitHeight + 20
        visible: message !== null
        radius: 4
        color: claude.settings.popupBoxColor
        border.width: 1
        border.color: claude.settings.popupBoxBorderColor
        Accessible.role: Accessible.AlertMessage
        Accessible.name: [message?.title, message?.detail].filter(part => part).join(". ")

        Glyph {
            x: 12
            // In the middle of the letters, which sit low in their lines
            y: 1
            width: 16
            height: parent.height
            text: infoBox.message?.warning ? claude.settings.icons.warning : claude.settings.icons.info
            color: infoBox.message?.warning ? claude.settings.cautionColor : claude.settings.accentColor
            font.pixelSize: 16
        }

        Column {
            id: infoText

            x: 40
            y: 10
            width: parent.width - 52
            spacing: 2

            PopupText {
                width: parent.width
                text: infoBox.message?.title ?? ""
                wrapMode: Text.WordWrap
            }

            PopupText {
                width: parent.width
                visible: text !== ""
                text: infoBox.message?.detail ?? ""
                wrapMode: Text.WordWrap
                color: claude.settings.popupSecondaryTextColor
                font: claude.settings.popupSmallFont
            }
        }
    }

    component IconButton: Item {
        id: iconButton

        property string glyph
        property string name

        signal clicked

        implicitWidth: 28
        implicitHeight: 28
        opacity: enabled ? 1 : 0.4
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: clicked()
        ToolTip.visible: iconArea.containsMouse
        ToolTip.delay: 500
        ToolTip.text: name

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: iconArea.containsMouse ? claude.settings.popupHoverColor : "transparent"
        }

        Glyph {
            anchors.fill: parent
            text: iconButton.glyph
            color: iconArea.containsMouse ? claude.settings.popupTextColor : claude.settings.popupSecondaryTextColor
            font.pixelSize: 14
        }

        MouseArea {
            id: iconArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: iconButton.clicked()
        }
    }

    // A name over a number, to choose what the part under it shows
    component Choice: Rectangle {
        id: choice

        property string name
        property string value
        property font valueFont
        property color valueColor: claude.settings.popupTextColor
        property bool chosen

        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: choiceText.implicitHeight + 14
        radius: 4
        color: chosen ? claude.settings.popupSelectedColor : choiceArea.containsMouse ? claude.settings.popupHoverColor : "transparent"
        Accessible.role: Accessible.RadioButton
        Accessible.name: `${name}, ${value}`
        Accessible.checked: chosen
        Accessible.onPressAction: clicked()

        Column {
            id: choiceText

            x: 10
            y: 7
            width: parent.width - 20
            spacing: 1

            PopupText {
                width: parent.width
                text: choice.name
                color: choice.chosen ? claude.settings.popupTextColor : claude.settings.popupSecondaryTextColor
                font: claude.settings.popupSmallFont
            }

            PopupText {
                width: parent.width
                text: choice.value
                color: choice.valueColor
                font: choice.valueFont
            }
        }

        MouseArea {
            id: choiceArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: choice.clicked()
        }
    }

    // A limit: how much of it is used, as a number and a bar, and when it resets
    component LimitColumn: ColumnLayout {
        id: limitColumn

        required property int index
        readonly property var limit: usage.limits[index] ?? ({})
        readonly property bool near: ["warning", "critical"].includes(limit.severity)

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        spacing: 0
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTr("%1: %2% used, resets in %3").arg(limit.name).arg(limit.value).arg(limit.resetIn)

        PopupText {
            Layout.fillWidth: true
            text: limitColumn.limit.name
            color: claude.settings.popupSecondaryTextColor
            font: claude.settings.popupSmallFont
        }

        PopupText {
            Layout.fillWidth: true
            text: limitColumn.limit.over ? "–" : qsTr("%1%").arg(limitColumn.limit.value)
            color: limitColumn.near ? claude.severityColor(limitColumn.limit.severity) : claude.settings.popupTextColor
            font: claude.settings.limitFont
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.bottomMargin: 8
            implicitHeight: 6
            radius: 3
            color: claude.settings.popupDividerColor

            Rectangle {
                width: Math.max(height, parent.width * Math.min(1, limitColumn.limit.percent / 100))
                height: parent.height
                radius: parent.radius
                visible: limitColumn.limit.percent > 0
                color: claude.severityColor(limitColumn.limit.severity)
            }
        }

        PopupText {
            Layout.fillWidth: true
            visible: text !== ""
            text: limitColumn.limit.over ? qsTr("Was reset") : limitColumn.limit.resetIn ? qsTr("Resets in %1").arg(limitColumn.limit.resetIn) : ""
            color: claude.settings.popupSecondaryTextColor
            font: claude.settings.popupSmallFont
        }

        PopupText {
            Layout.fillWidth: true
            Layout.topMargin: 1
            visible: text !== ""
            text: limitColumn.limit.over ? qsTr("Checking soon") : limitColumn.limit.resetOn ?? ""
            color: claude.settings.popupMutedTextColor
            font: claude.settings.popupSmallFont
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: claude.theme
    }

    property bool showAlternate: false

    readonly property string edge: bar.edge
    readonly property string text: format(!usage.signedIn ? settings.signedOutLabel
        : showAlternate ? settings.alternateLabel : settings.label)
    // When the usage was fetched: the time today, the day and time before
    readonly property string updated: {
        const at = usage.updated
        if (!(at instanceof Date) || isNaN(at))
            return ""
        const time = Qt.formatTime(at, settings.timeFormat === "12h" ? "h:mm AP" : "HH:mm")
        return at.toDateString() === new Date().toDateString() ? time
            : `${Qt.locale().dayName(at.getDay(), Locale.ShortFormat)} ${time}`
    }

    readonly property string powershell: (Environment.value("SystemRoot") || "C:/Windows")
        + "/System32/WindowsPowerShell/v1.0/powershell.exe"
    readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("claude_usage.ps1").toString()
        .replace(/^file:\/\/\/(?=[A-Za-z]:)/, "").replace(/^file:/, ""))
    // Where the script keeps the limits it fetched and the token counts it read
    readonly property string cacheHome: dataFolder.file("cache")
    readonly property int usageInterval: Math.max(30000, Math.min(3600000, settings.updateInterval))

    function format(template: string): string {
        return template.replace(/\{(\w+)\}/g, (match, key) => usage.values[key] ?? match)
    }

    function severityColor(severity: string): color {
        return severity === "critical" ? settings.criticalColor : severity === "warning" ? settings.cautionColor
            : settings.accentColor
    }

    // A token count in a few characters: 950, 12.3K, 4.5M, 1.2B
    function compact(tokens: var): string {
        const value = Number(tokens ?? 0)
        for (const [size, suffix] of [[1e9, "B"], [1e6, "M"], [1e3, "K"]]) {
            if (value >= size)
                return `${(value / size).toFixed(1).replace(/\.0$/, "")}${suffix}`
        }
        return String(value)
    }

    function statusColor(indicator: string): color {
        return indicator === "none" ? settings.successColor : indicator === "minor" ? settings.cautionColor
            : indicator === "major" || indicator === "critical" ? settings.criticalColor : settings.unknownColor
    }

    function placePopup() {
        popup.place(claude, edge, settings.popupGap, settings.popupAlignment)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        popup.period = settings.defaultPeriod
        placePopup()
        popup.open()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: [qsTr("Claude usage"), ...usage.limits.map(limit => `${limit.name} ${limit.value}%`)].join(", ")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // The popup is a window of its own, so it goes when the widget does
    Component.onDestruction: popup.hide()

    DataFolder {
        id: dataFolder
    }

    Process {
        id: limitsRequest

        property bool force: false

        command: [claude.powershell, "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned",
            "-File", claude.scriptPath, "usage", String(claude.usageInterval), force ? "force" : "cached",
            "-CacheHome", claude.cacheHome]
        format: "json"
        interval: claude.usageInterval
        timeout: 25000
        active: claude.visible
        onFinished: force = false
        onFailed: force = false
    }

    Process {
        id: historyRequest

        command: [claude.powershell, "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned",
            "-File", claude.scriptPath, "history", "-CacheHome", claude.cacheHome]
        format: "json"
        interval: Math.max(30000, Math.min(3600000, claude.settings.scanInterval))
        timeout: 120000
        active: claude.visible && claude.settings.tokenHistory
    }

    Process {
        id: statusRequest

        command: [claude.powershell, "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned",
            "-File", claude.scriptPath, "status"]
        format: "json"
        interval: Math.max(60000, Math.min(3600000, claude.settings.statusInterval))
        timeout: 25000
        active: claude.visible && claude.settings.checkStatus
    }

    // Moves the reset times on between fetches
    Timer {
        interval: 30000
        repeat: true
        running: claude.visible
        onTriggered: usage.now = Date.now()
    }

    QtObject {
        id: usage

        property double now: Date.now()
        readonly property string day: dayKey(new Date(now))
        readonly property var result: limitsRequest.data ?? ({})
        readonly property bool signedIn: result.signedIn ?? true
        readonly property bool tokenExpired: signedIn && (result.expired === true
            || (result.expiresAt > 0 && result.expiresAt <= now))
        // A check the user asked for, or the first one; the ones in the background don't show
        property bool asked: false
        readonly property bool busy: limitsRequest.running || historyRequest.running
        readonly property bool loading: limitsRequest.running && (asked || !limitsRequest.data)
            || historyRequest.running && (asked || !historyRequest.data)
        readonly property bool ready: (result.fetchedAt ?? 0) > 0
        // What the popup says in its box, as a title and a line under it; null while there is nothing to say
        readonly property var message: {
            const from = ready ? qsTr("These limits are from %1").arg(claude.updated) : qsTr("The limits show once it answers")
            // Not signed in, or Claude Code runs on an API key, which has no plan limits
            if (!signedIn)
                return { title: qsTr("No plan limits to show"), detail: qsTr("They need a sign-in with a Claude plan"), warning: false }
            if (tokenExpired)
                return { title: qsTr("Claude Code's sign-in has expired"), detail: qsTr("Run any Claude Code command to renew it"), warning: true }
            if (limitsRequest.error)
                return { title: qsTr("The limits could not be read"), detail: limitsRequest.error, warning: true }
            if (result.failure)
                return { title: result.failure === "refused" ? qsTr("Anthropic refused the last check")
                    : result.failure === "unreachable" ? qsTr("Anthropic could not be reached")
                    : qsTr("Anthropic had an error (%1)").arg(result.failure), detail: from, warning: false }
            if (ready && !limits.length)
                return { title: qsTr("No usage limits for this account right now"), detail: "", warning: false }
            return null
        }
        readonly property date updated: new Date(result.fetchedAt || NaN)
        readonly property var status: statusRequest.data ?? ({ indicator: "unknown", description: "" })
        readonly property var history: claude.settings.tokenHistory ? historyPeriods(historyRequest.data) : ({})
        readonly property var limits: (result.limits ?? []).map(limit => present(limit))
        // Usage credits, while they are on and have a limit
        readonly property var credits: result.credits ?? null
        readonly property var values: {
            const five = limits.find(limit => limit.kind === "session")
            const seven = limits.find(limit => limit.kind === "weekly_all")
            const current = limits.find(limit => limit.active) ?? five ?? seven
            const values = {
                limit: current?.value ?? "--", limit_reset: resetLabel(current),
                five_hour: five?.value ?? "--", seven_day: seven?.value ?? "--",
                five_hour_reset: resetLabel(five), seven_day_reset: resetLabel(seven),
                status_text: status.description
            }
            for (const period of ["session", "today", "week", "month", "year"]) {
                const total = history.periods?.[period]?.total
                values[period + "_tokens"] = total === undefined ? "--" : claude.compact(total)
            }
            return values
        }

        onBusyChanged: {
            if (!busy)
                asked = false
        }

        function present(limit: var): var {
            const remaining = limit.resetsAt > 0 ? Math.max(0, limit.resetsAt - now) : 0
            const minutes = Math.floor(remaining / 60000)
            const days = Math.floor(minutes / 1440)
            const hours = Math.floor(minutes / 60) % 24
            const rest = minutes % 60
            const time = claude.settings.timeFormat === "12h" ? "h:mm AP" : "HH:mm"
            const reset = new Date(limit.resetsAt)
            // Reset since the last fetch, so how much is used now is not known yet
            const over = limit.resetsAt > 0 && !remaining
            const today = reset.toDateString() === new Date(now).toDateString()
            return {
                kind: limit.kind, name: limitName(limit), percent: over ? 0 : limit.percent,
                value: over ? "--" : Math.round(limit.percent),
                over: over, severity: over ? "normal" : limit.severity, active: limit.active, resetsAt: limit.resetsAt,
                resetIn: !remaining ? "" : days ? days + "d " + hours + "h" : hours ? hours + "h " + rest + "m" : rest + "m",
                resetOn: remaining ? Qt.formatDateTime(reset, today ? time : "ddd " + time) : ""
            }
        }

        function limitName(limit: var): string {
            return limit.kind === "session" ? qsTr("5-hour") : limit.kind === "weekly_all" ? qsTr("Weekly")
                : limit.scope || limit.kind.replace(/_/g, " ")
        }

        function resetLabel(limit: var): string {
            if (!limit?.resetsAt)
                return "--"
            return limit.resetsAt - now < 86400000 ? limit.resetIn : limit.resetOn
        }

        function dayKey(date) {
            return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0")
                + "-" + String(date.getDate()).padStart(2, "0")
        }

        function total(counts) {
            return (counts[0] ?? 0) + (counts[1] ?? 0) + (counts[2] ?? 0)
                + (claude.settings.countCacheRead ? (counts[3] ?? 0) : 0)
        }

        function addCounts(target, counts) {
            for (let index = 0; index < 4; ++index)
                target[index] += counts[index]
        }

        // claude-opus-4-1-20250805[fast] reads as Opus 4.1 (fast)
        function modelName(model) {
            const fast = model.endsWith("[fast]")
            const base = model.replace(/\[[^\]]*\]/g, "").replace(/^claude-/, "")
            const parts = base.split("-").filter(part => !/^\d{8}$/.test(part))
            const family = parts.find(part => /^[a-z]+$/i.test(part))
            const version = parts.filter(part => /^\d+$/.test(part)).join(".")
            const name = family ? (family[0].toUpperCase() + family.slice(1) + " " + version).trim() : base
            return fast ? name + " (fast)" : name
        }

        // A count for each model, with the total and the kinds of tokens
        function summary(models) {
            const counts = [0, 0, 0, 0]
            const tokens = {}
            for (const [model, values] of models) {
                addCounts(counts, values)
                if (model !== "<synthetic>" && total(values) > 0)
                    tokens[model] = total(values)
            }
            return {
                total: total(counts), tokens,
                kinds: { input: counts[0], output: counts[1], cacheCreation: counts[2], cacheRead: counts[3] }
            }
        }

        function sum(parts) {
            const models = new Map()
            for (const part of parts) {
                for (const [model, counts] of Object.entries(part ?? {})) {
                    if (!models.has(model))
                        models.set(model, [0, 0, 0, 0])
                    addCounts(models.get(model), counts)
                }
            }
            return summary(models)
        }

        // A bar of the chart: its label under the axis, "" for none, its name when pointed at, and its tokens
        function bar(label, name, parts) {
            return Object.assign({ label, name }, sum(parts))
        }

        // Every bar of a period, also those still to come
        function period(bars, raw) {
            return Object.assign({ bars }, sum(raw))
        }

        function historyPeriods(raw) {
            if (!raw)
                return {}
            const at = new Date(day + "T00:00:00")
            const year = at.getFullYear()
            const month = at.getMonth()
            const date = at.getDate()
            const locale = Qt.locale()
            const hourFormat = claude.settings.timeFormat === "12h" ? "h AP" : "HH"
            const hourName = claude.settings.timeFormat === "12h" ? "h AP" : "HH:00"
            const dayOf = day => raw.days[dayKey(day)]
            const dayName = day => Qt.formatDate(day, "ddd d MMM")

            const hours = Array.from({ length: 24 }, (_, hour) => new Date(year, month, date, hour))
            const hourOf = hour => raw.hours[dayKey(hour) + "T" + String(hour.getHours()).padStart(2, "0")]
            const offset = claude.settings.weekStartsOn === "sunday" ? at.getDay() : (at.getDay() + 6) % 7
            const week = Array.from({ length: 7 }, (_, index) => new Date(year, month, date - offset + index))
            const days = Array.from({ length: new Date(year, month + 1, 0).getDate() }, (_, index) => new Date(year, month, index + 1))
            const months = Array.from({ length: 12 }, (_, index) => Object.keys(raw.days)
                .filter(key => key.startsWith(`${year}-${String(index + 1).padStart(2, "0")}-`)).map(key => raw.days[key]))
            return { periods: {
                session: sum([raw.session.models]),
                today: period(hours.map((hour, index) => bar(index % 6 ? "" : Qt.formatTime(hour, hourFormat),
                    Qt.formatTime(hour, hourName), [hourOf(hour)])), hours.map(hourOf)),
                week: period(week.map(day => bar(locale.standaloneDayName(day.getDay(), Locale.ShortFormat), dayName(day),
                    [dayOf(day)])), week.map(dayOf)),
                month: period(days.map((day, index) => bar(index % 7 ? "" : String(index + 1), dayName(day), [dayOf(day)])),
                    days.map(dayOf)),
                year: period(months.map((parts, index) => bar(locale.standaloneMonthName(index, Locale.NarrowFormat),
                    locale.standaloneMonthName(index, Locale.LongFormat), parts)), [].concat(...months))
            } }
        }

        // The models of a period with their colours, at most 5 and the rest as one
        function modelRows(tokens) {
            const order = Object.entries(history.periods.year.tokens).sort((left, right) => right[1] - left[1]).map(entry => entry[0])
            const used = Object.keys(tokens).sort((left, right) => tokens[right] - tokens[left])
            const shown = used.length > 6 ? used.slice(0, 5) : used
            const rows = shown.map(model => {
                const rank = order.indexOf(model)
                return { name: modelName(model), models: [model], rank: rank < 0 ? order.length : rank,
                    color: claude.settings.modelColors[rank] ?? claude.settings.otherModelsColor }
            })
            if (used.length > shown.length)
                rows.push({ name: qsTr("Other"), models: used.slice(5), rank: Infinity, color: claude.settings.otherModelsColor })
            return rows
        }

        // The top of the chart: the next round number over its highest bar
        function roundUp(value) {
            const unit = Math.pow(10, Math.floor(Math.log10(Math.max(1, value))))
            return [1, 2, 3, 4, 5, 6, 8, 10].find(step => step * unit >= value) * unit
        }

        function refresh() {
            now = Date.now()
            asked = true
            if (!limitsRequest.running) {
                limitsRequest.force = true
                limitsRequest.run()
            }
            if (claude.settings.tokenHistory && !historyRequest.running)
                historyRequest.run()
            if (claude.settings.checkStatus && !statusRequest.running)
                statusRequest.run()
        }
    }

    Hotkey {
        keys: claude.settings.hotkey
        onActivated: claude.togglePopup()
    }

    Connections {
        target: claude.Window.window

        function onVisibleChanged() {
            if (!claude.Window.window?.visible)
                popup.hide()
        }

        function onXChanged() {
            if (popup.visible)
                claude.placePopup()
        }

        function onYChanged() {
            if (popup.visible)
                claude.placePopup()
        }
    }

    // Keeps the popup in place when its height changes
    Connections {
        target: popup

        function onHeightChanged() {
            if (popup.visible)
                claude.placePopup()
        }
    }

    Row {
        id: row

        height: parent.height
        spacing: 4

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: claude.text
            textFormat: Text.PlainText
            color: claude.settings.textColor
            font: claude.settings.font
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: claude.settings.showExpired && usage.tokenExpired
            text: claude.settings.icons.expired
            textFormat: Text.PlainText
            color: claude.settings.cautionColor
            font.family: claude.settings.iconFont.family
            font.weight: claude.settings.iconFont.weight
            font.variableAxes: claude.settings.iconFont.variableAxes
            font.pixelSize: claude.theme.bar.font.pixelSize
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                claude.togglePopup()
            else
                claude.showAlternate = !claude.showAlternate
        }
    }

    ToolTip {
        popupType: Popup.Window
        visible: claude.settings.tooltip && area.containsMouse && !popup.visible
        delay: 400
        text: !usage.signedIn ? qsTr("%1 tokens today\n%2").arg(usage.values.today_tokens).arg(usage.message.title)
            : !usage.ready ? usage.message?.title ?? qsTr("Fetching the Claude usage...")
            : usage.limits.length === 0 ? qsTr("Anthropic reports no usage limits for this account right now.")
            : usage.limits.map(limit => qsTr("%1: %2% used, resets in %3").arg(limit.name).arg(limit.value).arg(limit.resetIn))
                .join("\n")
        // Away from the bar's edge
        y: claude.edge === "bottom" ? -implicitHeight - claude.settings.popupGap : claude.height + claude.settings.popupGap
    }

    BackdropPopup {
        id: popup

        property real reveal: 0
        // The token history's period: today, week, month or year
        property string period: "today"
        readonly property var tokens: usage.history.periods?.[period] ?? null

        objectName: "popup"
        title: qsTr("Claude usage")
        width: claude.settings.popupWidth
        // Never taller than the screen
        height: Math.min(popupContent.implicitHeight, claude.Screen.desktopAvailableHeight - 24)
        anchor: claude
        font: claude.settings.popupFont
        theme: claude.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: claude.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: claude.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: claude.settings.popupRadius
            color: claude.settings.popupColor
            border.width: 1
            border.color: claude.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: claude.edge === "bottom" ? Item.Bottom : Item.Top
            clip: true

            ColumnLayout {
                id: popupContent

                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 10
                    Layout.topMargin: 12
                    Layout.bottomMargin: 10
                    spacing: 2

                    Column {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2

                        PopupText {
                            width: parent.width
                            text: qsTr("Claude usage")
                            font: claude.settings.popupTitleFont
                        }

                        // Claude's status while something is wrong, and when the usage was fetched
                        Row {
                            id: subtitle

                            readonly property bool trouble: claude.settings.checkStatus
                                && !["none", "unknown"].includes(usage.status.indicator)

                            width: parent.width
                            visible: trouble || claude.updated !== ""
                            spacing: 6

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                // In the middle of the letters, which sit low in their line
                                anchors.verticalCenterOffset: 1
                                width: 7
                                height: 7
                                radius: 3.5
                                visible: subtitle.trouble
                                color: claude.statusColor(usage.status.indicator)
                            }

                            PopupText {
                                width: parent.width - 13
                                text: [subtitle.trouble ? usage.status.description : "",
                                    claude.updated ? qsTr("Updated %1").arg(claude.updated) : ""].filter(part => part).join(" · ")
                                color: claude.settings.popupMutedTextColor
                                font: claude.settings.popupSmallFont
                            }
                        }
                    }

                    IconButton {
                        glyph: claude.settings.icons.website
                        name: qsTr("Usage on claude.ai")
                        onClicked: {
                            Qt.openUrlExternally("https://claude.ai/settings/usage")
                            popup.close()
                        }
                    }

                    IconButton {
                        enabled: !usage.loading
                        glyph: claude.settings.icons.refresh
                        name: qsTr("Refresh")
                        onClicked: usage.refresh()
                    }
                }

                // The header's bottom line, which the loading bar runs along
                LoadingLine {
                    Layout.fillWidth: true
                    running: usage.loading
                    color: claude.settings.accentColor
                    trackColor: claude.settings.popupDividerColor
                }

                InfoBox {
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 14
                    Layout.bottomMargin: usage.limits.length > 0 ? 2 : 14
                    message: usage.message
                }

                PopupText {
                    Layout.fillWidth: true
                    Layout.topMargin: 24
                    Layout.bottomMargin: 24
                    visible: !usage.ready && !usage.message
                    text: qsTr("Fetching the Claude usage...")
                    horizontalAlignment: Text.AlignHCenter
                    color: claude.settings.popupMutedTextColor
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 14
                    Layout.bottomMargin: 14
                    visible: usage.limits.length > 0
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 20

                        Repeater {
                            model: usage.limits.length

                            delegate: LimitColumn {}
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 14
                        visible: usage.credits !== null

                        PopupText {
                            Layout.fillWidth: true
                            text: qsTr("Usage credits")
                        }

                        PopupText {
                            text: usage.credits ? qsTr("%1 of %2 %3").arg(usage.credits.used.toFixed(2))
                                .arg(usage.credits.limit.toFixed(2)).arg(usage.credits.currency) : ""
                            color: claude.settings.popupSecondaryTextColor
                        }
                    }
                }

                Divider {
                    visible: tokensPart.visible
                }

                // The tokens Claude Code used on this PC in every period; the chosen one is split by model under it
                ColumnLayout {
                    id: tokensPart

                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 6
                    Layout.topMargin: 6
                    Layout.bottomMargin: 14
                    visible: claude.settings.tokenHistory && popup.tokens !== null
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: [["today", qsTr("Today")], ["week", qsTr("Week")], ["month", qsTr("Month")], ["year", qsTr("Year")]]

                            delegate: Choice {
                                required property var modelData

                                name: modelData[1]
                                value: usage.values[modelData[0] + "_tokens"]
                                valueFont: claude.settings.tokensFont
                                chosen: popup.period === modelData[0]
                                onClicked: popup.period = modelData[0]
                            }
                        }
                    }

                    ColumnLayout {
                        id: details

                        readonly property var models: popup.tokens ? usage.modelRows(popup.tokens.tokens) : []
                        // The bar under the pointer, else null
                        readonly property var pointed: popup.tokens?.bars[chart.hovered] ?? null

                        Layout.fillWidth: true
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        Layout.topMargin: 14
                        spacing: 0

                        // What the chart shows, or the bar under the pointer and its tokens
                        RowLayout {
                            Layout.fillWidth: true

                            PopupText {
                                Layout.fillWidth: true
                                text: details.pointed?.name ?? (popup.period === "today" ? qsTr("Tokens by hour")
                                    : popup.period === "year" ? qsTr("Tokens by month") : qsTr("Tokens by day"))
                                color: claude.settings.popupSecondaryTextColor
                                font: claude.settings.popupSmallFont
                            }

                            PopupText {
                                text: details.pointed ? claude.compact(details.pointed.total) : ""
                                font: claude.settings.popupSmallFont
                            }
                        }

                        TokenChart {
                            id: chart

                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            bars: popup.tokens?.bars ?? []
                            models: details.models
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 14
                            visible: details.models.length > 0
                            spacing: 10

                            Repeater {
                                model: details.models.length

                                delegate: RowLayout {
                                    id: modelRow

                                    required property int index
                                    readonly property var entry: details.models[index] ?? ({ name: "", models: [], color: "transparent" })

                                    Layout.fillWidth: true
                                    spacing: 10

                                    Rectangle {
                                        implicitWidth: 10
                                        implicitHeight: 10
                                        radius: 3
                                        color: modelRow.entry.color
                                    }

                                    PopupText {
                                        Layout.fillWidth: true
                                        text: modelRow.entry.name
                                    }

                                    PopupText {
                                        text: claude.compact(modelRow.entry.models.reduce((sum, model) =>
                                            sum + (popup.tokens?.tokens[model] ?? 0), 0))
                                        color: claude.settings.popupSecondaryTextColor
                                    }
                                }
                            }
                        }

                        PopupText {
                            readonly property var kinds: popup.tokens?.kinds ?? ({})

                            Layout.fillWidth: true
                            Layout.topMargin: 12
                            text: qsTr("Output %1 · Cache write %2 · Cache read %3").arg(claude.compact(kinds.output))
                                .arg(claude.compact(kinds.cacheCreation)).arg(claude.compact(kinds.cacheRead))
                            color: claude.settings.popupMutedTextColor
                            font: claude.settings.popupSmallFont
                        }
                    }
                }
            }
        }
    }
}
