pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Common
import "agenda.js" as Cal

Controls.PanePage {
    id: list

    readonly property var settings: agenda.settings
    property bool agendaEmpty: false

    name: "agenda"

    function closeMenus() {
        eventMenu.close()
    }

    function scrollToTop() {
        Qt.callLater(() => agendaList.positionViewAtBeginning())
    }

    function dayTitle(key: string): string {
        if (key === AgendaStore.today)
            return qsTr("Today")
        if (key === Cal.shiftKey(AgendaStore.today, 1))
            return qsTr("Tomorrow")
        if (key === Cal.shiftKey(AgendaStore.today, -1))
            return qsTr("Yesterday")
        return agenda.calLocale.toString(Cal.fromKey(key), "dddd, d MMMM")
    }

    function rebuild() {
        const from = Cal.fromKey(agenda.selectedDay).getTime()
        const days = Math.max(1, agenda.settings.agendaDays)
        const list = AgendaStore.occurrences(from, Cal.addDays(from, days))
        agendaEmpty = list.length === 0
        agendaModel.clear()
        for (let i = 0; i < days; i++) {
            const dayStart = Cal.addDays(from, i)
            const dayEnd = Cal.addDays(from, i + 1)
            const key = Cal.dayKey(dayStart)
            const items = list.filter(o => o.start < dayEnd && Math.max(o.end, o.start + 1) > dayStart).map(o => row(o, key))
            items.sort((a, b) => (b.allDay - a.allDay) || (a.start - b.start) || a.title.localeCompare(b.title))
            if (items.length === 0 && i === 0 && !agendaEmpty)
                agendaModel.append(row(null, key))
            for (const item of items)
                agendaModel.append(item)
        }
    }

    function row(o: var, key: string): var {
        if (o === null)
            return { day: key, empty: true, uid: "", title: "", place: "", notes: "", meeting: "",
                startText: "", endText: "", note: "", allDay: false, colorIndex: 0, recurring: false, editable: false,
                start: 0, finish: 0, link: "", past: false }
        const dayStart = Cal.fromKey(key).getTime()
        const dayEnd = Cal.addDays(dayStart, 1)
        const lastDay = Cal.dayKey(Math.max(o.start, o.end - 1))
        const wholeDay = o.allDay || (o.start <= dayStart && o.end >= dayEnd)
        let startText = agenda.clockText(o.start)
        let endText = o.end > o.start ? agenda.clockText(o.end) : ""
        if (wholeDay) {
            startText = qsTr("All day")
            endText = ""
        } else if (o.start < dayStart) {
            startText = qsTr("Until")
            endText = agenda.clockText(o.end)
        } else if (o.end > dayEnd) {
            endText = "\u2192 " + agenda.calLocale.toString(new Date(o.end), "ddd")
        }
        const link = meetingLink(`${o.location || ""} ${o.notes || ""}`)
        const service = meetingName(link)
        const place = (o.location || "").replace(link, "").trim()
        return { day: key, empty: false, uid: o.uid, title: o.title,
            place: place, notes: o.notes || "",
            meeting: service === "" ? "" : service === "Google Meet" ? service : qsTr("%1 meeting").arg(service),
            startText: startText, endText: endText,
            note: wholeDay && lastDay > key ? qsTr("until %1").arg(agenda.dateText(lastDay)) : "",
            allDay: wholeDay, colorIndex: o.color, recurring: o.recurring, editable: o.editable,
            start: o.start, finish: o.end, link: link,
            past: o.end <= Date.now() && !(wholeDay && key === AgendaStore.today) }
    }

    function meetingLink(text: string): string {
        const m = /https?:\/\/(?:meet\.google\.com|teams\.microsoft\.com|teams\.live\.com|(?:[\w-]+\.)*(?:zoom\.us|zoom\.com|webex\.com))\/[^\s<>"')\]]+/i.exec(text)
        return m ? m[0] : ""
    }

    function meetingName(link: string): string {
        if (link === "")
            return ""
        return /\/\/meet\.google\.com\//i.test(link) ? "Google Meet" : /\/\/teams\.(microsoft|live)\.com\//i.test(link) ? "Teams"
            : /zoom\.(us|com)\//i.test(link) ? "Zoom" : "Webex"
    }

    function openEventMenu(item: Item, x: real, y: real, aboveY: real, uid: string, day: string, recurring: bool) {
        if (eventMenu.visible && eventMenu.uid === uid && eventMenu.day === day) {
            eventMenu.close()
            return
        }
        agenda.closeMenus()
        eventMenu.uid = uid
        eventMenu.day = day
        eventMenu.recurring = recurring
        agenda.popupInPanel(eventMenu, item, x, y, aboveY)
    }

    function duplicateEvent(uid: string) {
        agenda.closeMenus()
        const e = AgendaStore.event(uid)
        if (e === null)
            return
        AgendaStore.saveEvent({ title: e.title, location: e.location, notes: e.notes, allDay: e.allDay, date: e.date,
            startMinute: e.startMinute, endMinute: e.endMinute, days: e.days, repeat: Cal.repeatOf(e.rule),
            remind: e.remind, color: e.color })
    }

    function skipDay(uid: string, day: string) {
        agenda.closeMenus()
        AgendaStore.skipDay(uid, day)
    }

    ListModel {
        id: agendaModel
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 48
        visible: list.agendaEmpty
        spacing: 10

        Controls.Glyph {
            agenda: list.agenda
            anchors.horizontalCenter: parent.horizontalCenter
            text: list.settings.icons.empty
            size: list.settings.emptyIconSize
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: list.agenda.selectedDay === AgendaStore.today
                ? qsTr("Nothing planned for the next %1 days").arg(list.settings.agendaDays)
                : qsTr("Nothing planned from %1").arg(list.agenda.dateText(list.agenda.selectedDay))
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: list.settings.popupSecondaryTextColor
            font: list.settings.popupFont
        }
    }

    ListView {
        id: agendaList

        width: parent.width
        height: parent.height
        visible: !list.agendaEmpty
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: agendaModel
        ScrollBar.vertical: ScrollBar {}
        onMovementStarted: eventMenu.close()
        footer: Item {
            height: 8
        }
        section.property: "day"
        section.delegate: Text {
            required property string section

            width: ListView.view.width
            height: 34
            leftPadding: 20
            rightPadding: 20
            bottomPadding: 4
            verticalAlignment: Text.AlignBottom
            text: list.dayTitle(section)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: list.settings.popupSecondaryTextColor
            font: list.settings.captionStrongFont
        }

        delegate: Item {
            id: entry

            required property string day
            required property bool empty
            required property string uid
            required property string title
            required property string place
            required property string notes
            required property string meeting
            required property string startText
            required property string endText
            required property string note
            required property bool allDay
            required property int colorIndex
            required property bool recurring
            required property bool editable
            required property real start
            required property real finish
            required property string link
            required property bool past
            property bool expanded: false
            readonly property bool happening: !empty && !allDay && start <= list.agenda.now && finish > list.agenda.now
            readonly property bool coming: !empty && !allDay && list.agenda.nextEvent !== null
                && list.agenda.nextEvent.uid === uid && list.agenda.nextEvent.start === start && !happening
            readonly property bool joinable: link !== "" && (happening || coming)
            readonly property bool hasSoon: happening || coming || note !== ""
            readonly property bool firstOfDay: ListView.previousSection !== ListView.section
            readonly property bool active: (entryArea.containsMouse && !empty)
                || (eventMenu.visible && eventMenu.uid === uid && eventMenu.day === day)
            width: ListView.view.width
            height: empty ? 36 : Math.max(48, details.implicitHeight + 20)

            Controls.BodyText {
                agenda: list.agenda
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                visible: entry.empty
                text: qsTr("Nothing planned")
                color: list.settings.popupSecondaryTextColor
            }

            Rectangle {
                x: 8
                y: 1
                width: parent.width - 16
                height: parent.height - 2
                radius: 4
                visible: !entry.empty
                color: entry.active ? list.settings.popupHoverColor : "transparent"

                Behavior on color { ColorAnimation { duration: 120 } }
            }

            Controls.Divider {
                agenda: list.agenda
                x: 20
                width: parent.width - 40
                visible: !entry.empty && !entry.firstOfDay
            }

            MouseArea {
                id: entryArea

                anchors.fill: parent
                hoverEnabled: !entry.empty
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (entry.empty)
                        return
                    if (mouse.button === Qt.RightButton) {
                        if (entry.editable)
                            list.openEventMenu(entry, mouse.x, mouse.y, mouse.y, entry.uid, entry.day, entry.recurring)
                    } else {
                        entry.expanded = !entry.expanded
                    }
                }
                onDoubleClicked: mouse => {
                    if (mouse.button === Qt.LeftButton && entry.editable)
                        list.agenda.openEditor(entry.uid)
                }
            }

            Column {
                x: 20
                y: Math.round((parent.height - height) / 2)
                width: 46
                visible: !entry.empty
                opacity: entry.past ? 0.5 : 1
                spacing: 1

                Text {
                    width: parent.width
                    text: entry.startText
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: entry.allDay ? list.settings.popupSecondaryTextColor : list.settings.popupTextColor
                    font: entry.allDay ? list.settings.smallFont : list.settings.popupFont
                }

                Controls.SmallText {
                    agenda: list.agenda
                    width: parent.width
                    visible: entry.endText !== ""
                    text: entry.endText
                    color: list.settings.popupSecondaryTextColor
                }
            }

            Rectangle {
                x: 78
                y: 11
                width: 3
                height: parent.height - 22
                radius: 1.5
                visible: !entry.empty
                color: list.agenda.eventColor(entry.colorIndex)
                opacity: entry.past ? 0.5 : 1
            }

            Column {
                id: details

                x: 93
                y: Math.round((parent.height - height) / 2)
                width: parent.width - x - (joinButton.visible ? joinButton.width + 32 : 20)
                visible: !entry.empty
                opacity: entry.past ? 0.55 : 1
                spacing: 1

                Text {
                    width: parent.width
                    text: entry.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: entry.expanded ? 10 : 2
                    elide: Text.ElideRight
                    color: list.settings.popupTextColor
                    font: list.settings.strongFont
                }

                Controls.SmallText {
                    agenda: list.agenda
                    width: parent.width
                    visible: entry.happening || entry.coming
                    text: entry.happening ? qsTr("Now, until %1").arg(list.agenda.clockText(entry.finish))
                        : qsTr("In %1").arg(list.agenda.untilText(entry.start))
                    color: list.settings.accentColor
                }

                Controls.SmallText {
                    agenda: list.agenda
                    width: parent.width
                    visible: text !== ""
                    text: [entry.note, entry.meeting, entry.place].filter(t => t).join(" · ")
                    wrapMode: Text.Wrap
                    maximumLineCount: entry.expanded ? 10 : 2
                    color: list.settings.popupSecondaryTextColor
                }

                Controls.SmallText {
                    agenda: list.agenda
                    width: parent.width
                    topPadding: 4
                    visible: entry.expanded && entry.notes !== ""
                    text: entry.notes
                    wrapMode: Text.Wrap
                    color: list.settings.popupSecondaryTextColor
                }
            }

            AbstractButton {
                id: joinButton

                anchors.right: parent.right
                anchors.rightMargin: 20
                y: Math.round((parent.height - height) / 2)
                visible: !entry.empty && entry.joinable
                height: 28
                leftPadding: 12
                rightPadding: 12
                hoverEnabled: true
                Accessible.name: qsTr("Join %1").arg(entry.title)
                onClicked: Qt.openUrlExternally(entry.link)

                background: Rectangle {
                    radius: 4
                    color: joinButton.down ? Qt.darker(list.settings.accentColor, 1.15)
                        : joinButton.hovered ? Qt.lighter(list.settings.accentColor, 1.1) : list.settings.accentColor
                }

                contentItem: Text {
                    verticalAlignment: Text.AlignVCenter
                    text: qsTr("Join")
                    color: list.settings.accentTextColor
                    font: list.settings.strongFont
                }
            }
        }
    }

    Controls.PopupMenu {
        id: eventMenu

        agenda: list.agenda
        property string uid
        property string day
        property bool recurring

        MenuItem {
            text: qsTr("Edit")
            onTriggered: list.agenda.openEditor(eventMenu.uid)
        }
        MenuItem {
            text: qsTr("Duplicate")
            onTriggered: list.duplicateEvent(eventMenu.uid)
        }
        MenuSeparator {}
        MenuItem {
            enabled: eventMenu.recurring
            text: qsTr("Skip this day")
            onTriggered: list.skipDay(eventMenu.uid, eventMenu.day)
        }
        MenuItem {
            text: eventMenu.recurring ? qsTr("Delete every one") : qsTr("Delete")
            onTriggered: list.agenda.deleteEvent(eventMenu.uid)
        }
    }
}
