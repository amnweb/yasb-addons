pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Common
import "agenda.js" as Cal

Controls.PanePage {
    id: calendarsPage

    readonly property var settings: agenda.settings
    property alias calendarUrl: calendarUrl
    property alias calendarMenu: calendarMenu
    property alias barLeadMenu: barLeadMenu
    property alias barStyleMenu: barStyleMenu

    property bool addingLink: false
    property string calendarMessage: ""
    property bool calendarMessageIsError: false

    readonly property var barLeadOptions: [
        { value: 5, text: qsTr("5 minutes before") },
        { value: 15, text: qsTr("15 minutes before") },
        { value: 30, text: qsTr("30 minutes before") },
        { value: 60, text: qsTr("1 hour before") },
        { value: 180, text: qsTr("3 hours before") },
        { value: 360, text: qsTr("6 hours before") },
        { value: 720, text: qsTr("12 hours before") },
        { value: 1440, text: qsTr("24 hours before") },
        { value: 0, text: qsTr("Never") }
    ]

    readonly property var barStyleOptions: [
        { value: "dot", text: qsTr("Dot") },
        { value: "title", text: qsTr("Dot and event") },
        { value: "time", text: qsTr("Dot, event and time") }
    ]

    name: "calendars"

    function closeMenus() {
        barLeadMenu.close()
        barStyleMenu.close()
        calendarMenu.close()
    }

    function reset() {
        addingLink = false
        calendarMessage = ""
    }

    function fileChosen(purpose: string, url: string) {
        const path = Cal.localPath(url)
        if (purpose === "import") {
            const result = AgendaStore.importFile(path)
            calendarMessageIsError = result.error !== ""
            calendarMessage = result.error !== "" ? result.error
                : result.count === 0 ? qsTr("Every event in %1 is already in your events").arg(Cal.baseName(path))
                : qsTr("%1 events imported from %2").arg(result.count).arg(Cal.baseName(path))
        } else {
            AgendaStore.addCalendar(Cal.baseName(path), path, nextCalendarColor())
            calendarMessageIsError = AgendaStore.readFailed
            calendarMessage = AgendaStore.readFailed ? AgendaStore.readFailedMessage : ""
        }
    }

    function addLink() {
        if (AgendaStore.readFailed) {
            calendarMessageIsError = true
            calendarMessage = AgendaStore.readFailedMessage
            return
        }
        const url = calendarUrl.text.trim()
        if (url === "") {
            calendarUrl.forceActiveFocus()
            return
        }
        AgendaStore.addCalendar(calendarName.text, url, nextCalendarColor())
        calendarUrl.clear()
        calendarName.clear()
        addingLink = false
        calendarMessage = ""
    }

    function nextCalendarColor(): int {
        const count = Math.max(1, agenda.settings.eventColors.length)
        const used = AgendaStore.calendars.map(c => c.color)
        for (let i = 1; i < count; i++) {
            if (!used.includes(i))
                return i
        }
        return (AgendaStore.calendars.length + 1) % count
    }

    function openCalendarMenu(button: Item, calendar: var) {
        if (calendarMenu.visible && calendarMenu.calendarId === calendar.id) {
            calendarMenu.close()
            return
        }
        agenda.closeMenus()
        calendarMenu.calendarId = calendar.id
        calendarMenu.remind = calendar.remind ?? -1
        agenda.popupInPanel(calendarMenu, button, button.width - calendarMenu.implicitWidth, button.height, 0)
    }

    function openFolder() {
        const file = FileStore.resolve(dataFolder.file("events.json"))
        explorer.command = ["explorer.exe", file.slice(0, file.lastIndexOf("\\"))]
        explorer.start()
    }

    function exportEvents() {
        const path = AgendaStore.exportIcs()
        if (path === "")
            return
        explorer.command = ["explorer.exe", "/select," + path]
        explorer.start()
    }

    DataFolder {
        id: dataFolder
    }

    Process {
        id: explorer
    }

    component SectionTitle: Controls.SmallText {
        agenda: calendarsPage.agenda
        leftPadding: 8
        topPadding: 14
        height: 40
        color: calendarsPage.settings.popupSecondaryTextColor
        font: calendarsPage.settings.strongFont
    }

    component Card: Rectangle {
        radius: 8
        color: calendarsPage.settings.cardColor
        border.color: calendarsPage.settings.cardBorderColor
    }

    component ActionRow: AbstractButton {
        id: actionRow

        property string glyph
        property string detail
        property bool line: true

        width: parent.width
        height: 56
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        Accessible.name: text

        background: Rectangle {
            x: 4
            y: 3
            width: parent.width - 8
            height: parent.height - 6
            radius: 4
            color: actionRow.down ? calendarsPage.settings.popupPressedColor
                : actionRow.hovered || actionRow.visualFocus ? calendarsPage.settings.popupHoverColor : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        contentItem: Item {
            Controls.Divider {
                agenda: calendarsPage.agenda
                x: 52
                y: -1
                width: parent.width - 52
                visible: actionRow.line
            }

            Controls.Glyph {
                agenda: calendarsPage.agenda
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                horizontalAlignment: Text.AlignHCenter
                text: actionRow.glyph
                size: 16
                color: calendarsPage.settings.popupTextColor
            }

            Column {
                x: 52
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 52 - 34
                spacing: 1

                Controls.BodyText {
                    agenda: calendarsPage.agenda
                    width: parent.width
                    text: actionRow.text
                }

                Controls.SmallText {
                    agenda: calendarsPage.agenda
                    width: parent.width
                    text: actionRow.detail
                    color: calendarsPage.settings.popupSecondaryTextColor
                }
            }

            Controls.Glyph {
                agenda: calendarsPage.agenda
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: calendarsPage.settings.icons.next
                size: 10
                color: calendarsPage.settings.popupSecondaryTextColor
            }
        }
    }

    Controls.PaneHeader {
        agenda: calendarsPage.agenda
        title: qsTr("Calendars")

        Controls.IconButton {
            agenda: calendarsPage.agenda
            glyph: calendarsPage.settings.icons.sync
            tip: qsTr("Download all again")
            enabled: AgendaStore.calendars.length > 0 && !AgendaStore.syncing
            Accessible.name: qsTr("Download all again")
            onClicked: AgendaStore.syncAll()

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
                running: AgendaStore.syncing
                onRunningChanged: if (!running) parent.rotation = 0
            }
        }
    }

    Flickable {
        y: 53
        width: parent.width
        height: parent.height - 53
        contentHeight: calendarsColumn.height + 20
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        onMovementStarted: {
            calendarMenu.close()
            barLeadMenu.close()
            barStyleMenu.close()
        }

        Column {
            id: calendarsColumn

            x: 12
            y: 8
            width: parent.width - 24
            spacing: 0

            Controls.SmallText {
                agenda: calendarsPage.agenda
                width: parent.width
                leftPadding: 8
                rightPadding: 8
                bottomPadding: 10
                visible: AgendaStore.error !== ""
                text: AgendaStore.readFailed
                    ? qsTr("%1\nRepair that file, or move it elsewhere to start fresh (Open the data folder, below), then restart YASB.").arg(AgendaStore.error)
                    : AgendaStore.error
                wrapMode: Text.Wrap
                color: calendarsPage.settings.errorColor
            }

            SectionTitle {
                topPadding: 0
                height: 26
                text: qsTr("Subscribed")
            }

            Card {
                width: parent.width
                height: AgendaStore.calendars.length > 0 ? calendarRows.height : 60

                Controls.BodyText {
                    agenda: calendarsPage.agenda
                    x: 16
                    width: parent.width - 32
                    anchors.verticalCenter: parent.verticalCenter
                    visible: AgendaStore.calendars.length === 0
                    wrapMode: Text.Wrap
                    text: qsTr("No calendars yet. Add Google, Outlook or iCloud by their link, or an .ics file.")
                    color: calendarsPage.settings.popupSecondaryTextColor
                    font: calendarsPage.settings.smallFont
                }

                Column {
                    id: calendarRows

                    width: parent.width

                    Repeater {
                        model: AgendaStore.calendars

                        delegate: Item {
                            id: calendarRow

                            required property var modelData
                            required property int index

                            width: calendarRows.width
                            height: Math.max(56, calendarText.implicitHeight + 20)

                            Controls.Divider {
                                agenda: calendarsPage.agenda
                                x: 44
                                width: parent.width - 44
                                visible: calendarRow.index > 0
                            }

                            Rectangle {
                                x: 17
                                anchors.verticalCenter: parent.verticalCenter
                                width: 12
                                height: 12
                                radius: 6
                                color: calendarsPage.agenda.eventColor(calendarRow.modelData.color)
                                Accessible.role: Accessible.Button
                                Accessible.name: qsTr("Change colour")

                                Behavior on color { ColorAnimation { duration: 160 } }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AgendaStore.updateCalendar(calendarRow.modelData.id,
                                        { color: (calendarRow.modelData.color + 1) % Math.max(1, calendarsPage.settings.eventColors.length) })
                                }
                            }

                            Column {
                                id: calendarText

                                x: 44
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 44 - calendarSwitch.width - 48
                                spacing: 2

                                Controls.BodyText {
                                    agenda: calendarsPage.agenda
                                    width: parent.width
                                    text: calendarRow.modelData.name || qsTr("Calendar")
                                }

                                Controls.SmallText {
                                    agenda: calendarsPage.agenda
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    color: calendarRow.modelData.error ? calendarsPage.settings.errorColor : calendarsPage.settings.popupTertiaryTextColor
                                    text: {
                                        const c = calendarRow.modelData
                                        if (c.error)
                                            return c.error
                                        const provider = Cal.providerOf(c.url)
                                        const kind = provider === "Link" ? qsTr("Link") : provider === "File" ? qsTr("File") : provider
                                        if (!c.lastSync)
                                            return `${kind}  ·  ${qsTr("reading…")}`
                                        return `${kind}  ·  ${qsTr("%1 events").arg(c.count)}  ·  ${calendarsPage.agenda.agoText(c.lastSync, calendarsPage.agenda.popupTick)}`
                                    }
                                }
                            }

                            Controls.Toggle {
                                id: calendarSwitch

                                anchors.right: calendarMore.left
                                anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                checked: calendarRow.modelData.visible !== false
                                Accessible.name: qsTr("Show %1").arg(calendarRow.modelData.name)
                                onToggled: AgendaStore.updateCalendar(calendarRow.modelData.id, { visible: checked })
                            }

                            Controls.IconButton {
                                id: calendarMore

                                agenda: calendarsPage.agenda
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                glyph: calendarsPage.settings.icons.more
                                glyphSize: 12
                                Accessible.name: qsTr("Calendar menu")
                                onClicked: calendarsPage.openCalendarMenu(calendarMore, calendarRow.modelData)
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: calendarsPage.calendarMessage !== "" ? calendarMessageText.height + 12 : 0
                clip: true

                Behavior on height {
                    enabled: calendarsPage.agenda.popupShown
                    NumberAnimation { duration: calendarsPage.settings.animationDuration; easing.type: Easing.OutCubic }
                }

                Text {
                    id: calendarMessageText

                    x: 8
                    y: 8
                    width: parent.width - 16
                    wrapMode: Text.Wrap
                    text: calendarsPage.calendarMessage
                    textFormat: Text.PlainText
                    color: calendarsPage.calendarMessageIsError ? calendarsPage.settings.errorColor : calendarsPage.settings.successColor
                    font: calendarsPage.settings.smallFont
                }
            }

            SectionTitle {
                text: qsTr("Add a calendar")
            }

            Item {
                width: parent.width
                height: calendarsPage.addingLink ? linkCard.height : choices.height

                Behavior on height {
                    enabled: calendarsPage.agenda.popupShown
                    NumberAnimation { duration: calendarsPage.settings.animationDuration; easing.type: Easing.OutCubic }
                }

                Card {
                    id: choices

                    width: parent.width
                    height: 3 * 56 + 2
                    opacity: calendarsPage.addingLink ? 0 : 1
                    visible: opacity > 0

                    Behavior on opacity {
                        enabled: calendarsPage.agenda.popupShown
                        NumberAnimation { duration: calendarsPage.settings.animationDuration }
                    }

                    Column {
                        width: parent.width
                        y: 1

                        ActionRow {
                            glyph: calendarsPage.settings.icons.link
                            text: qsTr("From a link")
                            detail: qsTr("Google, Outlook, iCloud or any .ics address")
                            line: false
                            onClicked: {
                                calendarsPage.addingLink = true
                                calendarUrl.forceActiveFocus()
                            }
                        }

                        ActionRow {
                            glyph: calendarsPage.settings.icons.file
                            text: qsTr("From a file")
                            detail: qsTr("An .ics file on this PC, kept up to date")
                            onClicked: calendarsPage.agenda.chooseFile("subscribe")
                        }

                        ActionRow {
                            glyph: calendarsPage.settings.icons.importFile
                            text: qsTr("Import into your events")
                            detail: qsTr("Copies a file's events so you can edit them")
                            onClicked: calendarsPage.agenda.chooseFile("import")
                        }
                    }
                }

                Card {
                    id: linkCard

                    width: parent.width
                    height: linkColumn.height + 28
                    opacity: calendarsPage.addingLink ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        enabled: calendarsPage.agenda.popupShown
                        NumberAnimation { duration: calendarsPage.settings.animationDuration }
                    }

                    Column {
                        id: linkColumn

                        x: 14
                        y: 14
                        width: parent.width - 28
                        spacing: 10

                        Controls.TextBox {
                            id: calendarUrl

                            agenda: calendarsPage.agenda
                            width: parent.width
                            placeholderText: qsTr("https://…/basic.ics")
                            Accessible.name: qsTr("Calendar link")
                            onAccepted: calendarsPage.addLink()
                        }

                        Controls.TextBox {
                            id: calendarName

                            agenda: calendarsPage.agenda
                            width: parent.width
                            placeholderText: qsTr("Name (optional)")
                            Accessible.name: qsTr("Calendar name")
                            onAccepted: calendarsPage.addLink()
                        }

                        Controls.SmallText {
                            agenda: calendarsPage.agenda
                            width: parent.width
                            wrapMode: Text.Wrap
                            elide: Text.ElideNone
                            text: qsTr("Paste your calendar's iCal (.ics) link. Google calls it the secret address in iCal format.")
                        }

                        Item {
                            width: parent.width
                            height: 28

                            Row {
                                anchors.right: parent.right
                                spacing: 8

                                Controls.Pill {
                                    agenda: calendarsPage.agenda
                                    text: qsTr("Cancel")
                                    onClicked: calendarsPage.addingLink = false
                                }

                                Controls.Pill {
                                    agenda: calendarsPage.agenda
                                    width: Math.max(implicitWidth, 64)
                                    strong: true
                                    text: qsTr("Add")
                                    enabled: calendarUrl.text.trim() !== ""
                                    onClicked: calendarsPage.addLink()
                                }
                            }
                        }
                    }
                }
            }

            SectionTitle {
                text: qsTr("Your events")
            }

            Card {
                width: parent.width
                height: 2 * 56 + 2

                Column {
                    width: parent.width
                    y: 1

                    ActionRow {
                        glyph: calendarsPage.settings.icons.exportFile
                        text: qsTr("Export as an .ics file")
                        detail: qsTr("To import into another calendar app")
                        line: false
                        onClicked: calendarsPage.exportEvents()
                    }

                    ActionRow {
                        glyph: calendarsPage.settings.icons.folder
                        text: qsTr("Open the data folder")
                        detail: qsTr("Where Agenda keeps your events")
                        onClicked: calendarsPage.openFolder()
                    }
                }
            }

            SectionTitle {
                text: qsTr("On the bar")
            }

            Card {
                width: parent.width
                height: 2 * 56

                Column {
                    width: parent.width

                    Item {
                        width: parent.width
                        height: 56

                        Controls.BodyText {
                            agenda: calendarsPage.agenda
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Show an event")
                        }

                        Controls.ValueButton {
                            id: barLeadButton

                            agenda: calendarsPage.agenda
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: calendarsPage.barLeadOptions.find(o => o.value === calendarsPage.agenda.barLead)?.text
                                ?? qsTr("%1 minutes before").arg(calendarsPage.agenda.barLead)
                            Accessible.name: qsTr("Show an event on the bar")
                            onClicked: calendarsPage.agenda.toggleMenu(barLeadMenu, barLeadButton)
                        }
                    }

                    Item {
                        width: parent.width
                        height: 56

                        Controls.BodyText {
                            agenda: calendarsPage.agenda
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Show as")
                        }

                        Controls.ValueButton {
                            id: barStyleButton

                            agenda: calendarsPage.agenda
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: calendarsPage.barStyleOptions.find(o => o.value === AgendaStore.barStyle).text
                            Accessible.name: qsTr("How the bar shows an event")
                            onClicked: calendarsPage.agenda.toggleMenu(barStyleMenu, barStyleButton)
                        }
                    }
                }

                Controls.Divider {
                    agenda: calendarsPage.agenda
                    x: 16
                    y: 56
                    width: parent.width - 32
                }
            }
        }
    }

    Controls.ChoiceMenu {
        id: barLeadMenu

        agenda: calendarsPage.agenda
        options: calendarsPage.barLeadOptions
        value: calendarsPage.agenda.barLead
        onPicked: choice => AgendaStore.setBarLead(choice)
    }

    Controls.ChoiceMenu {
        id: barStyleMenu

        agenda: calendarsPage.agenda
        options: calendarsPage.barStyleOptions
        value: AgendaStore.barStyle
        onPicked: choice => AgendaStore.setBarStyle(choice)
    }

    Controls.PopupMenu {
        id: calendarMenu

        agenda: calendarsPage.agenda
        property string calendarId
        property int remind: -1

        function setRemind(value: int) {
            AgendaStore.updateCalendar(calendarId, { remind: value })
        }

        MenuItem {
            text: qsTr("Download now")
            onTriggered: AgendaStore.sync(calendarMenu.calendarId)
        }
        MenuSeparator {}
        Instantiator {
            model: [
                { text: qsTr("No reminders"), value: -1 },
                { text: qsTr("Remind 10 min before"), value: 10 },
                { text: qsTr("Remind 1 hour before"), value: 60 },
                { text: qsTr("Remind 1 day before"), value: 1440 }
            ]

            delegate: MenuItem {
                required property var modelData

                text: modelData.text
                checkable: true
                checked: calendarMenu.remind === modelData.value
                onTriggered: calendarMenu.setRemind(modelData.value)
            }

            onObjectAdded: (index, object) => calendarMenu.insertItem(index + 2, object)
            onObjectRemoved: (index, object) => calendarMenu.removeItem(object)
        }
        MenuSeparator {}
        // Close first: the menu's parent is in the row that goes away
        MenuItem {
            text: qsTr("Remove calendar")
            onTriggered: {
                const id = calendarMenu.calendarId
                calendarMenu.close()
                AgendaStore.removeCalendar(id)
            }
        }
    }
}
