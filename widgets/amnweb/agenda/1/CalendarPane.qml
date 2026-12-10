pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Common
import "agenda.js" as Cal

Item {
    id: calendar

    required property var agenda
    required property var eventEditor
    readonly property var settings: agenda.settings

    property int viewMonth: new Date().getMonth()
    property int viewYear: new Date().getFullYear()
    property var busyDays: ({})
    readonly property var monthWeeks: weeksOf(viewYear, viewMonth)
    readonly property int dayHeight: Math.floor((settings.popupHeight - 2 - 53 - 54 - 40 - 48 - 6) / 6)

    onViewMonthChanged: markBusyDays()
    onViewYearChanged: markBusyDays()

    function showMonthOf(key: string) {
        const d = Cal.fromKey(key)
        if (d.getMonth() === viewMonth && d.getFullYear() === viewYear)
            return
        const later = d.getFullYear() * 12 + d.getMonth() > viewYear * 12 + viewMonth
        viewMonth = d.getMonth()
        viewYear = d.getFullYear()
        slideMonth(later ? 24 : -24)
    }

    function slideMonth(from: real) {
        if (!agenda.popupShown)
            return
        monthSlide.from = from
        monthSlide.restart()
    }

    function shiftMonth(step: int) {
        const d = new Date(viewYear, viewMonth + step, 1)
        viewMonth = d.getMonth()
        viewYear = d.getFullYear()
        slideMonth(step * 24)
    }

    function weeksOf(year: int, month: int): var {
        const first = new Date(year, month, 1)
        const back = (first.getDay() - agenda.calLocale.firstDayOfWeek + 7) % 7
        const weeks = []
        for (let w = 0; w < 6; w++) {
            const days = []
            for (let d = 0; d < 7; d++)
                days.push(Cal.dayKey(Cal.addDays(first.getTime(), w * 7 + d - back)))
            weeks.push(days)
        }
        return weeks
    }

    function markBusyDays() {
        const first = new Date(viewYear, viewMonth, 1).getTime()
        const from = Cal.addDays(first, -7)
        const to = Cal.addDays(first, 45)
        const days = {}
        for (const o of AgendaStore.occurrences(from, to)) {
            const last = Math.max(o.end - 1, o.start)
            for (let d = Math.max(Cal.startOfDay(o.start), from); d <= last && d < to; d = Cal.addDays(d, 1))
                days[Cal.dayKey(d)] = true
        }
        busyDays = days
    }

    component DayCell: Item {
        id: cell

        property string key
        property bool dimmed
        readonly property bool picker: calendar.agenda.view === "edit"
        readonly property var day: Cal.fromKey(key)
        readonly property bool isToday: key === AgendaStore.today
        readonly property bool rangeStart: picker && key === calendar.eventEditor.editDay
        readonly property bool rangeEnd: picker && key === calendar.eventEditor.editEndDay
        readonly property bool inRange: picker && key >= calendar.eventEditor.editDay && key <= calendar.eventEditor.editEndDay
        readonly property bool strong: picker ? rangeStart || rangeEnd : isToday
        readonly property bool picked: !picker && !isToday && key === calendar.agenda.selectedDay
        readonly property bool busy: calendar.busyDays[key] === true

        height: calendar.dayHeight
        Accessible.role: Accessible.Button
        Accessible.name: calendar.agenda.calLocale.toString(day, Locale.LongFormat)
        Accessible.onPressAction: picker ? calendar.eventEditor.pickDay(key) : calendar.agenda.clickDay(key)

        Rectangle {
            visible: cell.inRange && calendar.eventEditor.editDay !== calendar.eventEditor.editEndDay
            x: cell.rangeStart ? parent.width / 2 : 0
            width: cell.rangeStart || cell.rangeEnd ? parent.width / 2 : parent.width
            y: circle.y
            height: circle.height
            color: Qt.alpha(calendar.settings.accentColor, 0.18)
        }

        Rectangle {
            id: circle

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((parent.height - height) / 2)
            width: 40
            height: 40
            radius: 20
            color: cell.strong ? (area.containsMouse ? Qt.lighter(calendar.settings.accentColor, 1.1) : calendar.settings.accentColor)
                : area.pressed ? calendar.settings.popupPressedColor
                : cell.picked ? Qt.alpha(calendar.settings.accentColor, 0.2)
                : area.containsMouse ? calendar.settings.popupHoverColor : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            anchors.centerIn: circle
            text: cell.day.getDate()
            textFormat: Text.PlainText
            color: cell.strong ? calendar.settings.accentTextColor
                : cell.picker && cell.isToday ? calendar.settings.accentColor
                : cell.dimmed ? calendar.settings.popupTertiaryTextColor : calendar.settings.popupTextColor
            font: cell.strong ? calendar.settings.strongFont : calendar.settings.popupFont
        }

        Rectangle {
            id: dayDot

            anchors.horizontalCenter: parent.horizontalCenter
            y: circle.y + 30
            width: 4
            height: 4
            radius: 2
            visible: !cell.picker && cell.busy
            color: cell.strong ? calendar.settings.accentTextColor : calendar.settings.accentColor
            opacity: cell.dimmed ? 0.5 : 1
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            onClicked: cell.picker ? calendar.eventEditor.pickDay(cell.key) : calendar.agenda.clickDay(cell.key)
            onDoubleClicked: {
                if (!cell.picker) {
                    calendar.agenda.selectDay(cell.key)
                    calendar.agenda.openEditor("")
                }
            }
        }
    }

    component HeaderButton: AbstractButton {
        id: headerButton

        property string glyph
        property string tip

        width: 26
        height: 26
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        Accessible.name: tip
        ToolTip.visible: hovered
        ToolTip.delay: 500
        ToolTip.text: tip

        background: Rectangle {
            radius: 4
            color: headerButton.down ? calendar.settings.popupPressedColor
                : headerButton.hovered || headerButton.visualFocus ? calendar.settings.popupHoverColor
                : Qt.alpha(calendar.settings.popupTextColor, 0.04)
            border.width: 1
            border.color: Qt.alpha(calendar.settings.popupTextColor, 0.12)
        }

        contentItem: Controls.Glyph {
            agenda: calendar.agenda
            text: headerButton.glyph
            size: 10
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: calendar.settings.popupTextColor
        }
    }

    Rectangle {
        id: calendarHeader

        width: parent.width
        height: 53
        topLeftRadius: calendar.agenda.agendaLeft && calendar.agenda.eventsReveal > 0.05 ? 0 : calendar.settings.popupRadius - 1
        topRightRadius: !calendar.agenda.agendaLeft && calendar.agenda.eventsReveal > 0.05 ? 0 : calendar.settings.popupRadius - 1
        color: calendar.settings.popupSecondaryBackgroundColor

        AbstractButton {
            id: dateButton

            x: 11
            y: 11
            height: 30
            width: Math.min(todayLabel.implicitWidth, addButton.x - x - 8)
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            Accessible.name: qsTr("Go to today")
            onClicked: calendar.agenda.goToday()

            background: Rectangle {
                radius: 4
                color: dateButton.down ? calendar.settings.popupPressedColor
                    : dateButton.hovered || dateButton.visualFocus ? calendar.settings.popupHoverColor : "transparent"
            }

            contentItem: Text {
                id: todayLabel

                leftPadding: 6
                rightPadding: 6
                verticalAlignment: Text.AlignVCenter
                text: calendar.agenda.calLocale.toString(Cal.fromKey(AgendaStore.today), "dddd, d MMMM")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: calendar.settings.popupTextColor
                font: calendar.settings.popupFont
            }
        }

        HeaderButton {
            id: addButton

            anchors.right: agendaButton.left
            anchors.rightMargin: 6
            y: 13
            glyph: calendar.settings.icons.add
            tip: qsTr("New event")
            onClicked: calendar.agenda.openEditor("")
        }

        HeaderButton {
            id: agendaButton

            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 13
            glyph: calendar.agenda.agendaLeft !== calendar.agenda.eventsShown ? calendar.settings.icons.previous : calendar.settings.icons.next
            tip: calendar.agenda.eventsShown ? qsTr("Hide the agenda") : qsTr("Show the agenda")
            onClicked: calendar.agenda.toggleEvents()
        }

        Controls.Divider {
            agenda: calendar.agenda
            anchors.bottom: parent.bottom
            width: parent.width
        }
    }

    Item {
        id: monthBlock

        readonly property real cellWidth: calendar.settings.dayWidth

        x: 4
        y: calendarHeader.height
        width: parent.width - 8
        height: 94 + 6 * calendar.dayHeight

        WheelHandler {
            onWheel: event => calendar.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
        }

        Text {
            x: 13
            width: parent.width - monthButtons.width - 24
            height: 54
            verticalAlignment: Text.AlignVCenter
            text: calendar.agenda.view === "edit"
                ? (calendar.eventEditor.pickTarget === "start" ? qsTr("Pick the first day") : qsTr("Pick the last day"))
                : `${calendar.agenda.calLocale.standaloneMonthName(calendar.viewMonth)} ${calendar.viewYear}`
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: calendar.settings.popupTextColor
            font: calendar.settings.strongFont
        }

        Row {
            id: monthButtons

            anchors.right: parent.right
            anchors.rightMargin: 8
            height: 54
            spacing: 6

            Controls.IconButton {
                agenda: calendar.agenda
                anchors.verticalCenter: parent.verticalCenter
                glyph: calendar.settings.icons.caretUp
                glyphSize: 8
                tip: qsTr("Previous month")
                Accessible.name: tip
                onClicked: calendar.shiftMonth(-1)
            }

            Controls.IconButton {
                agenda: calendar.agenda
                anchors.verticalCenter: parent.verticalCenter
                glyph: calendar.settings.icons.caretDown
                glyphSize: 8
                tip: qsTr("Next month")
                Accessible.name: tip
                onClicked: calendar.shiftMonth(1)
            }
        }

        Row {
            y: 54

            Repeater {
                model: 7

                delegate: Text {
                    required property int index

                    width: monthBlock.cellWidth
                    height: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: calendar.agenda.calLocale.dayName((calendar.agenda.calLocale.firstDayOfWeek + index) % 7, Locale.ShortFormat).slice(0, 2)
                    textFormat: Text.PlainText
                    color: calendar.settings.popupTextColor
                    font: calendar.settings.captionStrongFont
                }
            }
        }

        Item {
            y: 94
            width: parent.width
            height: 6 * calendar.dayHeight
            clip: true

            Column {
                id: weekColumn

                width: parent.width

                ParallelAnimation {
                    id: monthSlide

                    property real from: 0

                    NumberAnimation { target: weekColumn; property: "y"; from: monthSlide.from; to: 0; duration: calendar.settings.animationDuration; easing.type: Easing.OutCubic }
                    NumberAnimation { target: weekColumn; property: "opacity"; from: 0; to: 1; duration: calendar.settings.animationDuration; easing.type: Easing.OutCubic }
                }

                Repeater {
                    model: calendar.monthWeeks

                    delegate: Row {
                        id: week

                        required property var modelData

                        Repeater {
                            model: week.modelData

                            delegate: DayCell {
                                required property string modelData

                                width: monthBlock.cellWidth
                                key: modelData
                                dimmed: Cal.fromKey(modelData).getMonth() !== calendar.viewMonth
                            }
                        }
                    }
                }
            }
        }
    }
    Controls.PaneFooter {
        agenda: calendar.agenda
        y: parent.height - height
        height: 48
        bottomLeftRadius: calendar.agenda.agendaLeft && calendar.agenda.eventsReveal > 0.05 ? 0 : calendar.settings.popupRadius - 1
        bottomRightRadius: !calendar.agenda.agendaLeft && calendar.agenda.eventsReveal > 0.05 ? 0 : calendar.settings.popupRadius - 1
        color: calendarsLink.containsMouse
            ? Qt.tint(calendar.settings.popupSecondaryBackgroundColor, calendar.settings.popupHoverColor)
            : calendar.settings.popupSecondaryBackgroundColor
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Calendars")
        Accessible.onPressAction: calendar.agenda.view = "calendars"

        Controls.SmallText {
            agenda: calendar.agenda
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 60
            color: AgendaStore.error !== "" || AgendaStore.calendars.some(c => c.error) ? calendar.settings.errorColor
                : calendarsLink.containsMouse ? calendar.settings.popupTextColor : calendar.settings.popupSecondaryTextColor
            text: {
                const list = AgendaStore.calendars
                if (AgendaStore.readFailed)
                    return qsTr("Data file damaged: nothing is saved")
                if (AgendaStore.error !== "")
                    return qsTr("Your events couldn't be saved")
                if (AgendaStore.syncing)
                    return qsTr("Syncing…")
                const failed = list.filter(c => c.error).length
                if (failed > 0)
                    return failed === 1 ? qsTr("1 calendar couldn't be read") : qsTr("%1 calendars couldn't be read").arg(failed)
                if (list.length === 0)
                    return qsTr("Add a calendar")
                return qsTr("Synced %1").arg(calendar.agenda.agoText(Math.max(...list.map(c => c.lastSync || 0)), calendar.agenda.popupTick))
            }
        }

        LoadingLine {
            width: parent.width
            height: 1
            visible: AgendaStore.syncing
            running: AgendaStore.syncing
            trackColor: "transparent"
        }

        Controls.Glyph {
            agenda: calendar.agenda
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: calendar.settings.icons.next
            size: calendar.settings.footerIconSize
            color: calendar.settings.popupTextColor
            opacity: calendarsLink.containsMouse ? 1 : 0.75
        }

        MouseArea {
            id: calendarsLink

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: calendar.agenda.view = "calendars"
        }
    }
}
