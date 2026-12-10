pragma ComponentBehavior: Bound

// Agenda: a clock for the bar with a calendar behind it
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "agenda.js" as Cal

Item {
    id: root

    component Icons: QtObject {
        property string calendar
        property string previous
        property string next
        property string expand
        property string add
        property string more
        property string back
        property string location
        property string repeat
        property string reminder
        property string sync
        property string remove
        property string time
        property string notes
        property string check
        property string color
        property string link
        property string file
        property string importFile
        property string empty
        property string caretUp
        property string caretDown
        property string exportFile
        property string folder
    }

    component Settings: QtObject {
        required property Theme theme

        // Qt date and time formats; a right click on the bar switches to alternateFormat
        property string format: "HH:mm"
        property string alternateFormat: "ddd d MMM  HH:mm"
        // "en_GB" and so on; "" for Windows' language
        property string locale: ""
        property bool showIcon: false
        // The next event on the bar, and how many minutes before it (also set on the calendars page)
        property bool showNext: true
        property int soonMinutes: 15
        property bool showMoreCount: true
        property int nextMaxWidth: 120
        property bool tooltip: true
        // Such as "alt+shift+c"
        property string hotkey: ""
        // Tooltip clocks, such as [{ label: "Tokyo", zone: "Asia/Tokyo" }]
        property var worldClocks: []
        property string timeFormat: "HH:mm"
        property string chipDateFormat: "ddd d MMM"
        property int agendaDays: 7
        property bool reminders: true
        // Minutes before; -1 for none
        property int defaultReminder: 10
        property int allDayReminderHour: 9
        property int syncMinutes: 30
        // 0 turns the animations off
        property int animationDuration: 240
        // Saved events and calendars keep a colour by its place in this list
        readonly property bool dark: theme.dark
        property list<color> eventColors: [theme.colors.accent,
            dark ? Qt.hsla(0.347, 0.6, 0.48, 1) : Qt.hsla(0.361, 0.75, 0.28, 1),
            dark ? Qt.hsla(0.139, 0.95, 0.55, 1) : Qt.hsla(0.125, 1.0, 0.45, 1),
            dark ? Qt.hsla(0.006, 0.85, 0.56, 1) : Qt.hsla(0.0, 0.78, 0.44, 1),
            theme.colors.textSecondary,
            dark ? Qt.hsla(0.744, 0.8, 0.66, 1) : Qt.hsla(0.744, 0.65, 0.45, 1),
            dark ? Qt.hsla(0.894, 0.95, 0.78, 1) : Qt.hsla(0.894, 0.8, 0.66, 1)]
        property color textColor: theme.colors.text
        property color accentColor: theme.colors.accent
        property color accentTextColor: theme.colors.textOnAccent
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            calendar: "\ue787"
            previous: "\ue76b"
            next: "\ue76c"
            expand: "\ue70d"
            add: "\ue710"
            more: "\ue712"
            back: "\ue72b"
            location: "\ue707"
            repeat: "\ue8ee"
            reminder: "\uea8f"
            sync: "\ue72c"
            remove: "\ue74d"
            time: "\ue823"
            notes: "\ue70b"
            check: "\ue73e"
            color: "\ue790"
            link: "\ue71b"
            file: "\ue8e5"
            importFile: "\ue8b5"
            empty: "\uf763"
            caretUp: "\ueddb"
            caretDown: "\ueddc"
            exportFile: "\uede1"
            folder: "\ue838"
        }
        property int dayWidth: 47
        property int agendaWidth: 360
        property int popupHeight: 480
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupPressedColor: theme.colors.pressed
        property color popupSelectedColor: theme.colors.selected
        property color popupSecondaryBackgroundColor: theme.colors.backgroundSecondary
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property color chipColor: theme.colors.control
        property color chipHoverColor: theme.colors.controlHover
        property color chipPressedColor: theme.colors.controlPressed
        property color chipBorderColor: theme.colors.controlBorder
        property color errorColor: theme.colors.critical
        property color successColor: theme.colors.success
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font strongFont
        strongFont.family: theme.popup.font.family
        strongFont.pixelSize: 14
        strongFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 12
        property font captionStrongFont
        captionStrongFont.family: theme.popup.font.family
        captionStrongFont.pixelSize: 12
        captionStrongFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int emptyIconSize: 28
        property int footerIconSize: 10
        property int menuWidth: 200
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color menuTextColor: theme.colors.text
        property real menuRadius: theme.menu.radius
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool popupShown: popup.visible
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property var calLocale: settings.locale ? Qt.locale(settings.locale) : Qt.locale()
    property bool showAlternate: false
    property bool eventsOpen: false
    readonly property bool eventsShown: eventsOpen || view !== "agenda"
    property real eventsReveal: eventsShown ? 1 : 0
    Behavior on eventsReveal {
        // Off while hidden, or the pane is seen folding when the popup opens again
        enabled: popup.visible
        NumberAnimation { duration: root.settings.animationDuration; easing.type: Easing.OutCubic }
    }
    property string barTime: ""
    property real now: Date.now()
    property int popupTick: 0
    property string view: "agenda"
    property string selectedDay: AgendaStore.today
    property bool agendaLeft: false
    readonly property int calendarWidth: 7 * settings.dayWidth + 8
    readonly property var nextEvent: AgendaStore.next
    property var comingEvents: []
    readonly property var todayLeft: comingEvents.filter(o => o.start < Cal.addDays(Cal.startOfDay(now), 1))
    readonly property int barLead: AgendaStore.barLead >= 0 ? AgendaStore.barLead : settings.soonMinutes
    onBarLeadChanged: updateEvents()
    readonly property var barPicked: Cal.barPick(comingEvents, now, barLead * 60000, settings.soonMinutes * 60000)
    readonly property var barEvent: barPicked?.event ?? null
    readonly property int sameTime: barPicked?.others ?? 0
    readonly property bool showingNext: settings.showNext && barEvent !== null
    readonly property bool barSoon: barEvent !== null && !barEvent.allDay
        && barEvent.start - now <= settings.soonMinutes * 60000

    function eventColor(index: int): color {
        const list = settings.eventColors
        return list.length > 0 ? list[((index % list.length) + list.length) % list.length] : settings.accentColor
    }

    function clockText(time: real): string {
        return calLocale.toString(new Date(time), settings.timeFormat)
    }

    function dateText(key: string): string {
        return key !== "" ? calLocale.toString(Cal.fromKey(key), settings.chipDateFormat) : ""
    }

    function durationText(minutes: int): string {
        if (minutes < 60)
            return qsTr("%1 min").arg(minutes)
        const rest = minutes % 60
        return rest === 0 ? qsTr("%1 h").arg(Math.floor(minutes / 60))
            : qsTr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(rest)
    }

    function untilText(start: real): string {
        const minutes = Math.ceil((start - now) / 60000)
        return minutes <= 0 ? qsTr("now") : durationText(minutes)
    }

    function agoText(time: real, tick: int): string {
        const minutes = Math.floor((Date.now() - time) / 60000)
        if (minutes < 1)
            return qsTr("just now")
        if (minutes < 60)
            return qsTr("%1 min ago").arg(minutes)
        if (minutes < 1440)
            return qsTr("%1 h ago").arg(Math.floor(minutes / 60))
        return calLocale.toString(new Date(time), "d MMM")
    }

    function zoneTime(zone: string, tick: int): string {
        return zones.format(zone, settings.timeFormat, settings.locale)
    }

    function zoneDifference(zone: string, tick: int): string {
        const read = z => {
            const m = /^(\d+)-(\d+)-(\d+) (\d+):(\d+)$/.exec(zones.format(z, "yyyy-MM-dd HH:mm", "C"))
            return m ? Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5]) : 0
        }
        const minutes = Math.round((read(zone) - read("")) / 60000)
        if (minutes === 0)
            return qsTr("same time")
        const sign = minutes > 0 ? "+" : "−"
        const h = Math.floor(Math.abs(minutes) / 60)
        const m = Math.abs(minutes) % 60
        return m === 0 ? `${sign}${h} h` : `${sign}${h}:${m < 10 ? "0" : ""}${m}`
    }

    function barWhen(o: var): string {
        if (o.allDay)
            return o.start <= now ? qsTr("all day") : qsTr("tomorrow")
        if (o.start <= now)
            return qsTr("until %1").arg(clockText(o.end))
        if (o.start - now <= 3600000)
            return qsTr("in %1").arg(untilText(o.start))
        return o.start < Cal.addDays(Cal.startOfDay(now), 1) ? clockText(o.start)
            : qsTr("tomorrow %1").arg(clockText(o.start))
    }

    function updateEvents() {
        const t = Date.now()
        const from = Cal.startOfDay(t)
        const to = Math.max(Cal.addDays(from, 1), t + barLead * 60000 + 60000)
        comingEvents = AgendaStore.occurrences(from, to).filter(o => o.end > t)
    }

    function refresh() {
        now = Date.now()
        updateEvents()
        const format = showAlternate ? settings.alternateFormat : settings.format
        barTime = zones.format("", format, settings.locale)
        const t = new Date()
        tick.interval = format.includes("s") ? 1000 - t.getMilliseconds()
            : 60000 - t.getSeconds() * 1000 - t.getMilliseconds()
        tick.restart()
    }

    function selectDay(key: string) {
        selectedDay = key
        calendar.showMonthOf(key)
    }

    function clickDay(key: string) {
        selectDay(key)
        if (calendar.busyDays[key])
            eventsOpen = true
    }

    function goToday() {
        selectDay(AgendaStore.today)
    }

    function rebuild() {
        if (!popup.visible)
            return
        eventList.rebuild()
        calendar.markBusyDays()
    }

    function openEditor(uid: string) {
        closeMenus()
        editor.load(uid)
        calendar.showMonthOf(editor.editDay)
        view = "edit"
        editor.focusTitle()
    }

    function deleteEvent(uid: string) {
        closeMenus()
        AgendaStore.removeEvent(uid)
        if (view === "edit")
            view = "agenda"
    }

    function chooseFile(purpose: string) {
        closeMenus()
        fileDialog.purpose = purpose
        fileDialog.open()
    }

    function closeMenus() {
        fieldMenu.close()
        eventList.closeMenus()
        editor.closeMenus()
        calendarsPage.closeMenus()
    }

    function popupInPanel(menu: Menu, anchor: Item, x: real, y: real, aboveY: real) {
        const corner = anchor.mapToItem(surface, x, y)
        const left = x - Math.max(0, corner.x + menu.implicitWidth - surface.width + 8) - Math.min(0, corner.x - 8)
        const fits = corner.y + menu.implicitHeight <= surface.height - 8
        menu.popup(anchor, left, fits ? y : Math.max(aboveY - menu.implicitHeight, -corner.y + y + 8))
    }

    function toggleMenu(menu: Menu, button: Item) {
        if (menu.visible) {
            menu.close()
            return
        }
        closeMenus()
        popupInPanel(menu, button, button.width - menu.implicitWidth, button.height + 2, -2)
    }

    function openFieldMenu(target: Item, at: point) {
        closeMenus()
        fieldMenu.target = target
        popupInPanel(fieldMenu, target, at.x, at.y, at.y)
    }

    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        const screen = root.Screen
        // The window never moves or resizes; only the surface inside it grows
        if (!popup.visible)
            agendaLeft = edge === "right"
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - popup.width - gap : start.x + (width - popup.width) / 2
        let py = edge === "top" ? start.y + height + gap
            : edge === "bottom" ? start.y - popup.height - gap : start.y + (height - popup.height) / 2
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function toggleEvents() {
        if (eventsShown) {
            eventsOpen = false
            view = "agenda"
        } else {
            eventsOpen = true
        }
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        view = "agenda"
        eventsOpen = false
        calendarsPage.reset()
        popupTick++
        now = Date.now()
        selectDay(AgendaStore.today)
        placePopup()
        popup.open()
        rebuild()
        eventList.scrollToTop()
    }

    implicitWidth: barRow.implicitWidth
    implicitHeight: barRow.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: barTime
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onCompleted: {
        AgendaStore.reminders = settings.reminders
        AgendaStore.allDayReminderHour = settings.allDayReminderHour
        AgendaStore.syncMinutes = settings.syncMinutes
        AgendaStore.timeFormat = settings.timeFormat
        AgendaStore.start()
        refresh()
    }
    onShowAlternateChanged: refresh()
    onSelectedDayChanged: {
        rebuild()
        eventList.scrollToTop()
    }
    onViewChanged: {
        closeMenus()
        if (view === "agenda")
            calendar.showMonthOf(selectedDay)
    }
    Component.onDestruction: popup.hide()

    Connections {
        target: root.settings
        function onFormatChanged() { root.refresh() }
        function onAlternateFormatChanged() { root.refresh() }
        function onLocaleChanged() { root.refresh() }
        function onAgendaDaysChanged() { root.rebuild() }
        function onRemindersChanged() { AgendaStore.reminders = root.settings.reminders }
        function onAllDayReminderHourChanged() { AgendaStore.allDayReminderHour = root.settings.allDayReminderHour }
        function onSyncMinutesChanged() { AgendaStore.syncMinutes = root.settings.syncMinutes }
        function onTimeFormatChanged() { AgendaStore.timeFormat = root.settings.timeFormat }
    }

    Connections {
        target: AgendaStore
        function onRevisionChanged() {
            root.updateEvents()
            root.rebuild()
        }
    }

    TimeZones {
        id: zones
    }

    Timer {
        id: tick

        onTriggered: root.refresh()
    }

    Timer {
        interval: 1000
        running: popup.visible
        repeat: true
        onTriggered: {
            root.popupTick++
            root.now = Date.now()
        }
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    FileDialog {
        id: fileDialog

        property string purpose: "subscribe"

        title: purpose === "import" ? qsTr("Import events from a calendar file") : qsTr("Add a calendar file")
        nameFilters: [qsTr("Calendar files (*.ics)"), qsTr("All files (*)")]
        onAccepted: calendarsPage.fileChosen(purpose, selectedFile.toString())
    }

    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
        function onWidthChanged() { if (popup.visible) root.placePopup() }
    }

    Row {
        id: barRow

        height: parent.height
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.settings.showIcon
            text: root.settings.icons.calendar
            textFormat: Text.PlainText
            color: root.settings.textColor
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.barTime
            textFormat: Text.PlainText
            color: root.settings.textColor
            font: root.settings.font
        }

        Row {
            height: parent.height
            visible: root.showingNext
            spacing: 6

            // Level with the digits, not with the middle of the line
            TextMetrics {
                id: barDigit

                font: root.settings.font
                text: "0"
            }

            Rectangle {
                y: Math.round(barTitle.y + barTitle.baselineOffset + barDigit.tightBoundingRect.y
                    + (barDigit.tightBoundingRect.height - height) / 2)
                width: 7
                height: 7
                radius: 3.5
                color: root.eventColor(root.barEvent?.color ?? 0)
            }

            Label {
                id: barTitle

                anchors.verticalCenter: parent.verticalCenter
                visible: AgendaStore.barStyle !== "dot"
                width: Math.min(implicitWidth, root.settings.nextMaxWidth)
                elide: Text.ElideRight
                text: root.barEvent?.title ?? ""
                textFormat: Text.PlainText
                color: root.settings.textColor
                font: root.settings.font
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: AgendaStore.barStyle !== "dot" && root.settings.showMoreCount && root.sameTime > 0
                text: `+${root.sameTime}`
                textFormat: Text.PlainText
                color: root.settings.textColor
                opacity: 0.7
                font: root.settings.font
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: AgendaStore.barStyle === "time"
                text: root.barEvent === null ? "" : root.barWhen(root.barEvent)
                textFormat: Text.PlainText
                color: root.barSoon ? root.settings.accentColor : root.settings.textColor
                opacity: root.barSoon ? 1 : 0.7
                font: root.settings.font
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.showAlternate = !root.showAlternate
            else
                root.togglePopup()
        }
    }

    ToolTip {
        popupType: Popup.Window
        visible: root.settings.tooltip && area.containsMouse && !popup.visible
        delay: 400
        text: {
            const lines = [root.calLocale.toString(new Date(root.now), "dddd d MMMM yyyy")]
            for (const z of root.settings.worldClocks)
                lines.push(`${z.label ?? z.zone}   ${root.zoneTime(z.zone, root.now)}   ${root.zoneDifference(z.zone, root.now)}`)
            lines.push("")
            const left = root.todayLeft
            if (left.length === 0)
                lines.push(qsTr("Nothing else today"))
            for (const o of left.slice(0, 8)) {
                const when = o.allDay ? qsTr("All day") : `${root.clockText(o.start)}–${root.clockText(o.end)}`
                lines.push(`${when}   ${o.title}`)
            }
            if (left.length > 8)
                lines.push(qsTr("and %1 more").arg(left.length - 8))
            return lines.join("\n")
        }
        y: root.edge === "bottom" ? -implicitHeight - root.settings.popupGap : root.height + root.settings.popupGap
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: qsTr("Agenda")
        width: root.calendarWidth + 2 + root.settings.agendaWidth
        height: root.settings.popupHeight
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        pinned: fileDialog.visible
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (visible)
                return
            reveal = 0
            root.closeMenus()
            root.view = "agenda"
        }

        MouseArea {
            width: surface.x
            height: parent.height
            visible: width > 0
            onPressed: popup.close()
        }

        MouseArea {
            x: surface.x + surface.width
            width: parent.width - x
            height: parent.height
            visible: width > 0
            onPressed: popup.close()
        }

        Rectangle {
            id: surface

            x: root.edge === "left" ? 0 : root.edge === "right" ? parent.width - width : (parent.width - width) / 2
            width: root.calendarWidth + 2 + root.settings.agendaWidth * root.eventsReveal
            height: parent.height
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            CalendarPane {
                id: calendar

                agenda: root
                eventEditor: editor
                x: root.agendaLeft ? parent.width - 1 - width : 1
                y: 1
                width: root.calendarWidth
                height: parent.height - 2
            }

            Rectangle {
                x: root.agendaLeft ? calendar.x - 1 : calendar.x + calendar.width
                y: 1
                width: 1
                height: parent.height - 2
                opacity: root.eventsReveal
                color: root.settings.popupDividerColor
            }

            Item {
                x: root.agendaLeft ? 1 : calendar.x + calendar.width + 1
                y: 1
                width: Math.max(0, parent.width - 2 - calendar.width - 1)
                height: parent.height - 2
                visible: root.eventsReveal > 0
                clip: true

                Item {
                    id: rightPane

                    x: root.agendaLeft ? parent.width - width : 0
                    width: root.settings.agendaWidth
                    height: parent.height
                    opacity: root.eventsReveal

                    EventList {
                        id: eventList

                        agenda: root
                    }

                    EventEditor {
                        id: editor

                        agenda: root
                        popupSurface: surface
                    }

                    CalendarsPage {
                        id: calendarsPage

                        agenda: root
                    }
                }
            }

            Controls.PopupMenu {
                id: fieldMenu

                agenda: root
                property var target
                readonly property bool selected: (target?.selectedText.length ?? 0) > 0

                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                onClosed: target?.forceActiveFocus()

                MenuItem {
                    text: qsTr("Undo")
                    enabled: fieldMenu.target?.canUndo ?? false
                    onTriggered: fieldMenu.target.undo()
                }
                MenuSeparator {}
                MenuItem {
                    text: qsTr("Cut")
                    enabled: fieldMenu.selected
                    onTriggered: fieldMenu.target.cut()
                }
                MenuItem {
                    text: qsTr("Copy")
                    enabled: fieldMenu.selected
                    onTriggered: fieldMenu.target.copy()
                }
                MenuItem {
                    text: qsTr("Paste")
                    enabled: fieldMenu.target?.canPaste ?? false
                    onTriggered: fieldMenu.target.paste()
                }
                MenuSeparator {}
                MenuItem {
                    text: qsTr("Select all")
                    enabled: (fieldMenu.target?.length ?? 0) > 0
                    onTriggered: fieldMenu.target.selectAll()
                }
            }
        }
    }
}
