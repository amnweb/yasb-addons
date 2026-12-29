pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../bus"
import "../performance"

// Notes & Todo — Left-Edge Slide-Out Panel
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme

    implicitWidth: bar.width
    implicitHeight: bar.height
    visible: ControlBus.notesTodoEnabled || ControlBus.performanceEnabled

    property int hoverTopMargin: 48
    property int sidebarTopClearance: 48
    property int sidebarPadding: 8
    property int popupWidth: ControlBus.notesTodoWidth

    readonly property int maxPanelHeight: {
        const screenH = root.Screen.height > 0 ? root.Screen.height : 900
        return Math.max(360, screenH - sidebarTopClearance - (sidebarPadding * 2) - 16)
    }

    readonly property int panelHeight: {
        if (ControlBus.notesTodoHeight <= 0)
            return maxPanelHeight
        return Math.max(320, Math.min(maxPanelHeight, ControlBus.notesTodoHeight))
    }

    readonly property color popupColor: theme.popup.background
    readonly property color borderColor: theme.colors.border
    readonly property color cardColor: theme.colors.card
    readonly property color cardBorderColor: theme.colors.cardBorder
    readonly property color controlColor: theme.colors.control
    readonly property color controlHoverColor: theme.colors.controlHover
    readonly property color controlBorderColor: theme.colors.controlBorder
    readonly property color textColor: theme.colors.text
    readonly property color secondaryColor: theme.colors.textSecondary
    readonly property color tertiaryColor: theme.colors.textTertiary
    readonly property color dividerColor: theme.colors.divider
    readonly property color accentColor: theme.colors.accent
    readonly property color onAccentColor: theme.colors.textOnAccent
    readonly property color successColor: theme.colors.success
    readonly property color warningColor: theme.colors.warning
    readonly property color criticalColor: theme.colors.critical

    // Local UI state
    property string noteSearch: ""
    property bool noteEditorOpen: false
    property string editingNoteId: ""
    property string draftNoteTitle: ""
    property string draftNoteBody: ""
    property string draftNoteColor: "default"

    property string todoFilter: "all" // "all" | "active" | "done"
    property string newTodoText: ""
    property string newTodoPriority: "medium"
    property string newTodoDue: ""
    property bool composerExpanded: false
    property bool showCustomDueInput: false
    property bool calendarStripExpanded: false

    property string editingTodoId: ""
    property string editTodoText: ""
    property string editTodoPriority: "medium"
    property string editTodoDue: ""
    property bool confirmClearTodos: false
    property string confirmDeleteNoteId: ""
    property string confirmDeleteTodoId: ""

    Timer {
        id: confirmDeleteTodoTimer
        interval: 3000
        onTriggered: root.confirmDeleteTodoId = ""
    }

    Timer {
        id: confirmClearTimer
        interval: 3000
        onTriggered: root.confirmClearTodos = false
    }

    Timer {
        id: confirmDeleteNoteTimer
        interval: 3000
        onTriggered: root.confirmDeleteNoteId = ""
    }

    readonly property var filteredNotes: {
        const list = NotesTodoStore.notes || []
        const q = String(noteSearch || "").trim().toLowerCase()
        if (!q)
            return list
        return list.filter(n =>
            String(n.title || "").toLowerCase().includes(q)
            || String(n.body || "").toLowerCase().includes(q)
        )
    }

    readonly property int totalTodoCount: (NotesTodoStore.todos || []).length
    readonly property int completedTodoCount: (NotesTodoStore.todos || []).filter(t => t.completed).length
    readonly property int activeTodoCount: totalTodoCount - completedTodoCount

    readonly property var filteredTodos: {
        const list = NotesTodoStore.todos || []
        if (todoFilter === "active")
            return list.filter(t => !t.completed)
        if (todoFilter === "done")
            return list.filter(t => t.completed)
        return list
    }

    readonly property var upcomingCalendarEvents: {
        if (!ControlBus.notesTodoSyncCalendar)
            return []
        const today = NotesTodoStore.todayDateKey()
        const limit = NotesTodoStore.dateKeyOffset(7)
        const evs = ControlBus.calendarEvents || []
        return evs.filter(e => e && e.date >= today && e.date <= limit)
            .slice()
            .sort((a, b) => String(a.date).localeCompare(String(b.date)))
            .slice(0, 6)
    }

    function tagColor(tag: string): color {
        switch (tag) {
        case "accent": return accentColor
        case "amber": return warningColor
        case "green": return successColor
        case "rose": return criticalColor
        default: return Qt.alpha(textColor, 0.25)
        }
    }

    function priorityColor(prio: string): color {
        switch (prio) {
        case "high": return criticalColor
        case "low": return accentColor
        default: return warningColor
        }
    }

    function priorityLabel(prio: string): string {
        switch (prio) {
        case "high": return qsTr("High")
        case "low": return qsTr("Low")
        default: return qsTr("Med")
        }
    }

    function relativeTime(ms: real): string {
        if (!ms || ms <= 0)
            return ""
        const diffSec = Math.max(0, Math.floor((Date.now() - ms) / 1000))
        if (diffSec < 60) return qsTr("now")
        const diffMin = Math.floor(diffSec / 60)
        if (diffMin < 60) return qsTr("%1m").arg(diffMin)
        const diffHr = Math.floor(diffMin / 60)
        if (diffHr < 24) return qsTr("%1h").arg(diffHr)
        return qsTr("%1d").arg(Math.floor(diffHr / 24))
    }

    function ensurePinnedForInput(): void {
        if (!drawer.pinned)
            drawer.open(true)
    }

    function openNewNote(): void {
        ensurePinnedForInput()
        editingNoteId = ""
        draftNoteTitle = ""
        draftNoteBody = ""
        draftNoteColor = "accent"
        noteEditorOpen = true
        noteTitleField.forceActiveFocus()
    }

    function openEditNote(note: var): void {
        ensurePinnedForInput()
        editingNoteId = note.id
        draftNoteTitle = note.title || ""
        draftNoteBody = note.body || ""
        draftNoteColor = note.colorTag || "default"
        noteEditorOpen = true
        noteTitleField.forceActiveFocus()
    }

    function saveDraftNote(): void {
        if (editingNoteId !== "")
            NotesTodoStore.updateNote(editingNoteId, draftNoteTitle, draftNoteBody, draftNoteColor)
        else if (NotesTodoStore.notesFull)
            return   // keep the draft open; the limit warning says why
        else
            NotesTodoStore.addNote(draftNoteTitle, draftNoteBody, draftNoteColor)
        noteEditorOpen = false
        editingNoteId = ""
        draftNoteTitle = ""
        draftNoteBody = ""
    }

    function submitNewTodo(): void {
        const txt = String(newTodoText || "").trim()
        if (!txt || NotesTodoStore.todosFull)
            return
        NotesTodoStore.addTodo(txt, newTodoPriority, newTodoDue)
        newTodoText = ""
        newTodoDue = ""
        showCustomDueInput = false
        composerExpanded = false
    }

    function startEditTodo(todo: var): void {
        ensurePinnedForInput()
        editingTodoId = todo.id
        editTodoText = todo.text || ""
        editTodoPriority = todo.priority || "medium"
        editTodoDue = todo.dueDate || ""
    }

    function saveEditTodo(): void {
        if (editingTodoId !== "")
            NotesTodoStore.updateTodo(editingTodoId, editTodoText, editTodoPriority, editTodoDue)
        editingTodoId = ""
        editTodoText = ""
        editTodoDue = ""
    }

    function toggleDrawer(): void {
        if (!ControlBus.notesTodoEnabled)
            return
        drawer.toggle()
    }

    function copyNote(note: var): void {
        const title = String(note.title || "").trim()
        const body = String(note.body || "").trim()
        clipboardHelper.text = title && body ? (title + "\n\n" + body) : (title || body)
        clipboardHelper.selectAll()
        clipboardHelper.copy()
    }

    TextEdit {
        id: clipboardHelper
        visible: false
    }

    component Glyph: SbGlyph {
        theme: root.theme
    }

    component IconBtn: SbIconButton {
        theme: root.theme
        boxSize: 28
        iconSize: 15
        cornerRadius: 10
        iconColor: root.secondaryColor
    }

    component SmallChip: Rectangle {
        id: chip
        property string text: ""
        property bool on: false
        property color activeColor: root.accentColor
        signal clicked

        implicitWidth: chipText.implicitWidth + 18
        implicitHeight: 26
        radius: 13
        color: chip.on
            ? Qt.alpha(chip.activeColor, root.theme.dark ? 0.22 : 0.14)
            : (chipArea.containsMouse ? root.controlHoverColor : root.controlColor)
        border.width: 1
        border.color: chip.on ? Qt.alpha(chip.activeColor, 0.45) : root.controlBorderColor
        scale: chipArea.pressed ? 0.95 : 1

        Behavior on color { ColorAnimation { duration: ControlBus.ms(130) } }
        Behavior on border.color { ColorAnimation { duration: ControlBus.ms(130) } }
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(100); easing.type: Easing.OutCubic } }

        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.text
            textFormat: Text.PlainText
            font.family: root.theme.popup.font.family
            font.pixelSize: ControlBus.fs(11)
            font.weight: chip.on ? Font.DemiBold : Font.Medium
            color: chip.on ? chip.activeColor : root.secondaryColor
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    SbHotkey {
        action: "notesTodoHotkey"
        keys: ControlBus.notesTodoEnabled ? ControlBus.notesTodoHotkey.trim() : ""
        onActivated: {
            perfDrawer.close()
            root.toggleDrawer()
        }
    }

    SbHotkey {
        action: "performanceHotkey"
        keys: ControlBus.performanceEnabled ? ControlBus.performanceHotkey.trim() : ""
        onActivated: {
            drawer.close()
            perfDrawer.toggle()
        }
    }

    Component.onCompleted: {
        ControlBus.registerTheme(root.theme)
        if (ControlBus.matugenPalette)
            ControlBus.applyAppearanceToTheme(root.theme)
        NotesTodoStore.syncCalendarEvents()
    }

    Component.onDestruction: {
        ControlBus.unregisterTheme(root.theme)
        NotesTodoStore.saveNow()
        drawer.hide()
        perfDrawer.hide()
    }

    Connections {
        target: ControlBus
        function onMatugenPaletteChanged(): void {
            if (ControlBus.matugenPalette)
                ControlBus.applyAppearanceToTheme(root.theme)
        }
        function onNotesTodoSyncCalendarChanged(): void {
            NotesTodoStore.syncCalendarEvents()
        }
        function onNotesTodoEnabledChanged(): void {
            if (!ControlBus.notesTodoEnabled && drawer.shown)
                drawer.close()
        }
    }

    Connections {
        target: drawer
        function onShownChanged(): void {
            ControlBus.notesTodoOpen = drawer.shown
            if (drawer.shown) {
                if (ControlBus.notesTodoDefaultTab === "notes" || ControlBus.notesTodoDefaultTab === "todo")
                    NotesTodoStore.setActiveTab(ControlBus.notesTodoDefaultTab)
            } else {
                NotesTodoStore.saveNow()
                root.editingTodoId = ""
                root.composerExpanded = false
                root.showCustomDueInput = false
            }
        }
    }

    // Left-edge TOP HALF hover & click trigger strip — Notes & Todo
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        y: root.hoverTopMargin
        height: Math.max(0, Math.floor(parent.height * 0.5) - root.hoverTopMargin)
        visible: ControlBus.notesTodoEnabled && ControlBus.edgeTriggerActive(ControlBus.notesTodoEdgeScreen, root.Screen)

        // Subtle left-edge peek pill for Notes & Todo
        Rectangle {
            visible: ControlBus.prefs.edgeHandles
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: leftZoneHover.hovered || drawer.shown ? 56 : 36
            radius: 1
            color: (leftZoneHover.hovered || drawer.shown) ? root.accentColor : root.theme.colors.text
            opacity: (leftZoneHover.hovered || drawer.shown) ? 0.90 : 0.24
            Behavior on height { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        }

        HoverHandler {
            id: leftZoneHover
            onHoveredChanged: {
                if (hovered && ControlBus.notesTodoOpenOnHover) {
                    perfDrawer.close()
                    drawer.open(false)
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                perfDrawer.close()
                root.toggleDrawer()
            }
        }
    }

    // Left-edge BOTTOM HALF hover & click trigger strip — Performance Monitor
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        y: Math.floor(parent.height * 0.5)
        height: Math.max(0, parent.height - Math.floor(parent.height * 0.5))
        visible: ControlBus.performanceEnabled && ControlBus.edgeTriggerActive(ControlBus.performanceEdgeScreen, root.Screen)

        // Subtle left-edge peek pill for Performance
        Rectangle {
            visible: ControlBus.prefs.edgeHandles
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: perfZoneHover.hovered || perfDrawer.shown ? 56 : 36
            radius: 1
            color: (perfZoneHover.hovered || perfDrawer.shown) ? root.accentColor : root.theme.colors.text
            opacity: (perfZoneHover.hovered || perfDrawer.shown) ? 0.90 : 0.24
            Behavior on height { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        }

        HoverHandler {
            id: perfZoneHover
            onHoveredChanged: {
                if (hovered && ControlBus.performanceEnabled) {
                    drawer.close()
                    perfDrawer.open(false)
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!ControlBus.performanceEnabled)
                    return
                drawer.close()
                perfDrawer.toggle()
            }
        }
    }

    // Bottom-half Performance Monitor drawer (native YASB 3 monitors loaded only while open)
    Performance {
        id: perfDrawer
        bar: root.bar
        keepOpen: perfZoneHover.hovered
    }

    // Left-edge spring drawer
    IslandDrawer {
        id: drawer

        bar: root.bar
        edge: "left"
        align: "start"
        endMargin: root.sidebarTopClearance
        padding: root.sidebarPadding
        fillet: 12
        panelColor: root.popupColor
        panelBorderColor: root.borderColor
        stayVisibleOnFocusLoss: false
        keepOpen: leftZoneHover.hovered

        Item {
            id: surface

            implicitWidth: root.popupWidth
            implicitHeight: root.panelHeight
            palette.active.accent: root.accentColor
            palette.inactive.accent: root.accentColor

            Keys.onEscapePressed: event => {
                if (root.noteEditorOpen) {
                    root.noteEditorOpen = false
                    root.editingNoteId = ""
                    event.accepted = true
                } else if (root.editingTodoId !== "") {
                    root.editingTodoId = ""
                    event.accepted = true
                } else if (root.composerExpanded) {
                    root.composerExpanded = false
                    root.showCustomDueInput = false
                    event.accepted = true
                } else {
                    drawer.close()
                    event.accepted = true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 2
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        id: tabBar
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: 14
                        color: root.cardColor
                        border.width: 1
                        border.color: root.cardBorderColor

                        Rectangle {
                            id: tabIndicator
                            y: 3
                            height: parent.height - 6
                            width: (parent.width - 6) / 2
                            x: NotesTodoStore.activeTab === "notes" ? 3 : 3 + width
                            radius: 12
                            color: root.accentColor

                            Behavior on x {
                                NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
                            }
                        }

                        Row {
                            anchors.fill: parent
                            anchors.margins: 3

                            Item {
                                width: parent.width / 2
                                height: parent.height

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Glyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "sticky_note_2"
                                        font.pixelSize: 14
                                        color: NotesTodoStore.activeTab === "notes" ? root.onAccentColor : root.secondaryColor
                                        Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Notes · %1").arg((NotesTodoStore.notes || []).length)
                                        textFormat: Text.PlainText
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: ControlBus.fs(12)
                                        font.weight: Font.DemiBold
                                        color: NotesTodoStore.activeTab === "notes" ? root.onAccentColor : root.secondaryColor
                                        Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.ensurePinnedForInput()
                                        NotesTodoStore.setActiveTab("notes")
                                    }
                                }
                            }

                            Item {
                                width: parent.width / 2
                                height: parent.height

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Glyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "check_circle"
                                        font.pixelSize: 14
                                        color: NotesTodoStore.activeTab === "todo" ? root.onAccentColor : root.secondaryColor
                                        Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Todo · %1 left").arg(root.activeTodoCount)
                                        textFormat: Text.PlainText
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: ControlBus.fs(12)
                                        font.weight: Font.DemiBold
                                        color: NotesTodoStore.activeTab === "todo" ? root.onAccentColor : root.secondaryColor
                                        Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.ensurePinnedForInput()
                                        NotesTodoStore.setActiveTab("todo")
                                    }
                                }
                            }
                        }
                    }
                }

                // Shown from 90% of the limit of the open tab
                Text {
                    readonly property bool onNotes: NotesTodoStore.activeTab === "notes"
                    readonly property int used: ((onNotes ? NotesTodoStore.notes : NotesTodoStore.todos) || []).length
                    readonly property int limit: onNotes ? NotesTodoStore.maxNotes : NotesTodoStore.maxTodos

                    Layout.fillWidth: true
                    visible: used >= limit * 0.9
                    text: used >= limit
                        ? (onNotes ? qsTr("Note limit reached (%1). Delete notes to add more.")
                                   : qsTr("Task limit reached (%1). Delete or clear done tasks to add more.")).arg(limit)
                        : (onNotes ? qsTr("Almost full: %1 of %2 notes used.")
                                   : qsTr("Almost full: %1 of %2 tasks used.")).arg(used).arg(limit)
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    color: used >= limit ? root.theme.colors.critical : root.theme.colors.warning
                    font.family: root.theme.popup.font.family
                    font.pixelSize: ControlBus.fs(11)
                }

                // ANIMATED PAGE HOST
                Item {
                    id: pageHost
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // ══════════════════════════════════════════════════
                    // PAGE 1: NOTES (with Markdown support)
                    // ══════════════════════════════════════════════════
                    Item {
                        width: pageHost.width
                        height: pageHost.height
                        visible: opacity > 0.01
                        opacity: NotesTodoStore.activeTab === "notes" ? 1 : 0
                        x: NotesTodoStore.activeTab === "notes" ? 0 : -22

                        Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 10

                            // Search + New Note bar
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 34
                                    radius: 12
                                    color: root.controlColor
                                    border.width: 1
                                    border.color: noteSearchInput.activeFocus ? root.accentColor : root.controlBorderColor

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 8
                                        spacing: 6

                                        Glyph {
                                            text: "search"
                                            font.pixelSize: 14
                                            color: root.tertiaryColor
                                        }

                                        TextInput {
                                            id: noteSearchInput
                                            Layout.fillWidth: true
                                            text: root.noteSearch
                                            color: root.textColor
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(12)
                                            clip: true
                                            selectByMouse: true
                                            onActiveFocusChanged: if (activeFocus) root.ensurePinnedForInput()
                                            onTextChanged: root.noteSearch = text

                                            Text {
                                                anchors.fill: parent
                                                verticalAlignment: Text.AlignVCenter
                                                text: qsTr("Search notes…")
                                                textFormat: Text.PlainText
                                                color: root.tertiaryColor
                                                font: noteSearchInput.font
                                                visible: noteSearchInput.text.length === 0
                                            }
                                        }

                                        IconBtn {
                                            visible: root.noteSearch !== ""
                                            glyph: "close"
                                            iconSize: 13
                                            boxSize: 22
                                            onClicked: {
                                                root.noteSearch = ""
                                                noteSearchInput.text = ""
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    implicitWidth: newNoteRow.implicitWidth + 20
                                    height: 34
                                    radius: 12
                                    color: newNoteMouse.pressed ? Qt.darker(root.accentColor, 1.12) : root.accentColor
                                    scale: newNoteMouse.pressed ? 0.96 : 1
                                    Behavior on scale { NumberAnimation { duration: ControlBus.ms(100); easing.type: Easing.OutCubic } }

                                    Row {
                                        id: newNoteRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Glyph {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "add"
                                            font.pixelSize: 16
                                            color: root.onAccentColor
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: qsTr("New")
                                            textFormat: Text.PlainText
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(12)
                                            font.weight: Font.DemiBold
                                            color: root.onAccentColor
                                        }
                                    }

                                    MouseArea {
                                        id: newNoteMouse
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openNewNote()
                                    }
                                }
                            }

                            // Smoothly animated Note Editor (only opens when creating/editing)
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: height
                                visible: height > 0.5
                                height: root.noteEditorOpen ? (noteEditorCol.implicitHeight + 20) : 0
                                clip: true
                                Behavior on height { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    width: parent.width
                                    height: noteEditorCol.implicitHeight + 20
                                    radius: 14
                                    color: root.cardColor
                                    border.width: 1
                                    border.color: Qt.alpha(root.accentColor, 0.55)
                                    opacity: root.noteEditorOpen ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: ControlBus.ms(170); easing.type: Easing.OutCubic } }

                                    ColumnLayout {
                                        id: noteEditorCol
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8

                                        TextInput {
                                            id: noteTitleField
                                            Layout.fillWidth: true
                                            text: root.draftNoteTitle
                                            color: root.textColor
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(13)
                                            font.weight: Font.DemiBold
                                            selectByMouse: true
                                            onActiveFocusChanged: if (activeFocus) root.ensurePinnedForInput()
                                            onTextChanged: root.draftNoteTitle = text

                                            Text {
                                                anchors.fill: parent
                                                text: qsTr("Note title…")
                                                textFormat: Text.PlainText
                                                color: root.tertiaryColor
                                                font: noteTitleField.font
                                                visible: noteTitleField.text.length === 0
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 1
                                            color: root.dividerColor
                                        }

                                        Flickable {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 104
                                            clip: true
                                            contentWidth: width
                                            contentHeight: Math.max(104, noteBodyField.contentHeight)

                                            TextEdit {
                                                id: noteBodyField
                                                width: parent.width
                                                height: Math.max(104, contentHeight)
                                                text: root.draftNoteBody
                                                color: root.secondaryColor
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(12)
                                                wrapMode: TextEdit.Wrap
                                                selectByMouse: true
                                                onActiveFocusChanged: if (activeFocus) root.ensurePinnedForInput()
                                                onTextChanged: root.draftNoteBody = text

                                                Text {
                                                    anchors.left: parent.left
                                                    anchors.top: parent.top
                                                    text: qsTr("Write with **Markdown**…")
                                                    textFormat: Text.PlainText
                                                    color: root.tertiaryColor
                                                    font: noteBodyField.font
                                                    visible: noteBodyField.text.length === 0
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Repeater {
                                                model: ["default", "accent", "amber", "green", "rose"]
                                                delegate: Rectangle {
                                                    required property string modelData
                                                    width: 16
                                                    height: 16
                                                    radius: 8
                                                    color: root.tagColor(modelData)
                                                    border.width: root.draftNoteColor === modelData ? 2 : 0
                                                    border.color: root.textColor
                                                    scale: root.draftNoteColor === modelData ? 1.15 : 1.0
                                                    Behavior on scale { NumberAnimation { duration: ControlBus.ms(100) } }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.draftNoteColor = modelData
                                                    }
                                                }
                                            }

                                            Item { Layout.fillWidth: true }

                                            SmallChip {
                                                text: qsTr("Cancel")
                                                onClicked: {
                                                    root.noteEditorOpen = false
                                                    root.editingNoteId = ""
                                                }
                                            }

                                            SmallChip {
                                                text: root.editingNoteId !== "" ? qsTr("Update") : qsTr("Save")
                                                on: true
                                                onClicked: root.saveDraftNote()
                                            }
                                        }
                                    }
                                }
                            }

                            // Notes List (hidden when empty so empty state centers cleanly)
                            ListView {
                                id: notesList
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: count > 0
                                clip: true
                                spacing: 8
                                boundsBehavior: Flickable.StopAtBounds
                                interactive: true
                                model: root.filteredNotes

                                add: Transition {
                                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: ControlBus.ms(180) }
                                    NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
                                }
                                remove: Transition {
                                    NumberAnimation { property: "opacity"; to: 0; duration: ControlBus.ms(140) }
                                }
                                displaced: Transition {
                                    NumberAnimation { properties: "x,y"; duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
                                }

                                ScrollBar.vertical: ScrollBar { id: notesScrollBar; policy: ScrollBar.AsNeeded }

                                delegate: Rectangle {
                                    id: noteCard
                                    required property var modelData
                                    width: notesList.width - (notesScrollBar.visible ? 10 : 0)
                                    implicitHeight: noteCardCol.implicitHeight + 20
                                    radius: 14
                                    color: noteCardMouse.containsMouse ? root.controlHoverColor : root.cardColor
                                    border.width: 1
                                    border.color: modelData.pinned ? Qt.alpha(root.accentColor, 0.42) : root.cardBorderColor

                                    Behavior on color { ColorAnimation { duration: ControlBus.ms(120) } }

                                    MouseArea {
                                        id: noteCardMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onDoubleClicked: root.openEditNote(noteCard.modelData)
                                    }

                                    Rectangle {
                                        x: 6
                                        y: 10
                                        width: 3
                                        height: parent.height - 20
                                        radius: 1.5
                                        color: root.tagColor(noteCard.modelData.colorTag || "default")
                                    }

                                    ColumnLayout {
                                        id: noteCardCol
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 10
                                        anchors.topMargin: 10
                                        anchors.bottomMargin: 10
                                        spacing: 4

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Glyph {
                                                visible: noteCard.modelData.pinned === true
                                                text: "push_pin"
                                                font.pixelSize: 13
                                                color: root.accentColor
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: noteCard.modelData.title || qsTr("Untitled note")
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                color: root.textColor
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(13)
                                                font.weight: Font.DemiBold
                                            }

                                            Text {
                                                text: root.relativeTime(noteCard.modelData.updatedAt)
                                                textFormat: Text.PlainText
                                                color: root.tertiaryColor
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(10)
                                            }

                                            IconBtn {
                                                glyph: "content_copy"
                                                iconSize: 13
                                                boxSize: 22
                                                cornerRadius: 8
                                                tip: qsTr("Copy note")
                                                onClicked: root.copyNote(noteCard.modelData)
                                            }

                                            IconBtn {
                                                glyph: "push_pin"
                                                iconSize: 13
                                                boxSize: 22
                                                cornerRadius: 8
                                                active: noteCard.modelData.pinned === true
                                                tip: noteCard.modelData.pinned ? qsTr("Unpin") : qsTr("Pin")
                                                onClicked: NotesTodoStore.toggleNotePin(noteCard.modelData.id)
                                            }

                                            IconBtn {
                                                glyph: "edit"
                                                iconSize: 13
                                                boxSize: 22
                                                tip: qsTr("Edit")
                                                onClicked: root.openEditNote(noteCard.modelData)
                                            }

                                            IconBtn {
                                                readonly property bool confirming: root.confirmDeleteNoteId === noteCard.modelData.id
                                                glyph: confirming ? "check" : "delete"
                                                iconSize: 13
                                                boxSize: 22
                                                cornerRadius: 8
                                                active: confirming
                                                iconColor: root.criticalColor
                                                tip: confirming ? qsTr("Click again to delete") : qsTr("Delete")
                                                onClicked: {
                                                    if (confirming) {
                                                        root.confirmDeleteNoteId = ""
                                                        confirmDeleteNoteTimer.stop()
                                                        NotesTodoStore.deleteNote(noteCard.modelData.id)
                                                    } else {
                                                        root.confirmDeleteNoteId = noteCard.modelData.id
                                                        confirmDeleteNoteTimer.restart()
                                                    }
                                                }
                                            }
                                        }

                                        // Markdown-rendered note body
                                        Text {
                                            Layout.fillWidth: true
                                            visible: String(noteCard.modelData.body || "").length > 0
                                            text: noteCard.modelData.body || ""
                                            textFormat: Text.MarkdownText
                                            wrapMode: Text.Wrap
                                            linkColor: root.accentColor
                                            color: root.secondaryColor
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(12)
                                            onLinkActivated: url => Qt.openUrlExternally(url)
                                        }
                                    }
                                }
                            }

                            // Centered Notes Empty State (keeps fillHeight even while editor is open)
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: notesList.count === 0

                                Column {
                                    visible: !root.noteEditorOpen
                                    anchors.centerIn: parent
                                    spacing: 8
                                    width: parent.width - 40

                                    Glyph {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "sticky_note_2"
                                        font.pixelSize: 24
                                        color: root.tertiaryColor
                                    }
                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: root.noteSearch !== "" ? qsTr("No matching notes") : qsTr("No notes yet")
                                        textFormat: Text.PlainText
                                        color: root.textColor
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: ControlBus.fs(13)
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                        text: root.noteSearch !== ""
                                            ? qsTr("Try a different search term.")
                                            : qsTr("Click New above to jot down a quick note.")
                                        textFormat: Text.PlainText
                                        color: root.secondaryColor
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: ControlBus.fs(11)
                                    }
                                }
                            }
                        }
                    }

                    // ══════════════════════════════════════════════════
                    // PAGE 2: TODO
                    // ══════════════════════════════════════════════════
                    Item {
                        width: pageHost.width
                        height: pageHost.height
                        visible: opacity > 0.01
                        opacity: NotesTodoStore.activeTab === "todo" ? 1 : 0
                        x: NotesTodoStore.activeTab === "todo" ? 0 : 22

                        Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 9

                            // Clean Quick-Add Bar (options expand smoothly on focus or click)
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: addTodoCol.implicitHeight + 14
                                radius: 14
                                color: root.cardColor
                                border.width: 1
                                border.color: (newTodoInput.activeFocus || root.composerExpanded)
                                    ? root.accentColor : root.cardBorderColor
                                Behavior on border.color { ColorAnimation { duration: ControlBus.ms(150) } }

                                ColumnLayout {
                                    id: addTodoCol
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    spacing: 0

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Glyph {
                                            Layout.leftMargin: 4
                                            text: "add_task"
                                            font.pixelSize: 16
                                            color: newTodoInput.activeFocus ? root.accentColor : root.tertiaryColor
                                        }

                                        TextInput {
                                            id: newTodoInput
                                            Layout.fillWidth: true
                                            text: root.newTodoText
                                            color: root.textColor
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(12)
                                            selectByMouse: true
                                            onActiveFocusChanged: {
                                                if (activeFocus) {
                                                    root.ensurePinnedForInput()
                                                    root.composerExpanded = true
                                                }
                                            }
                                            onTextChanged: root.newTodoText = text
                                            Keys.onReturnPressed: root.submitNewTodo()
                                            Keys.onEnterPressed: root.submitNewTodo()

                                            Text {
                                                anchors.fill: parent
                                                verticalAlignment: Text.AlignVCenter
                                                text: qsTr("Add a task…")
                                                textFormat: Text.PlainText
                                                color: root.tertiaryColor
                                                font: newTodoInput.font
                                                visible: newTodoInput.text.length === 0
                                            }
                                        }

                                        IconBtn {
                                            glyph: "tune"
                                            iconSize: 14
                                            boxSize: 26
                                            active: root.composerExpanded
                                            tip: qsTr("Priority & due date")
                                            onClicked: root.composerExpanded = !root.composerExpanded
                                        }

                                        Rectangle {
                                            visible: root.newTodoText.trim().length > 0
                                            implicitWidth: 46
                                            height: 26
                                            radius: 8
                                            color: root.accentColor

                                            Text {
                                                anchors.centerIn: parent
                                                text: qsTr("Add")
                                                textFormat: Text.PlainText
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(11)
                                                font.weight: Font.DemiBold
                                                color: root.onAccentColor
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.submitNewTodo()
                                            }
                                        }
                                    }

                                    // Progressive-disclosure priority & due date options
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: height
                                        height: root.composerExpanded ? (composerOpts.implicitHeight + 8) : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic } }

                                        ColumnLayout {
                                            id: composerOpts
                                            width: parent.width
                                            y: 8
                                            spacing: 6
                                            opacity: root.composerExpanded ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: ControlBus.ms(150); easing.type: Easing.OutCubic } }

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 4

                                                Repeater {
                                                    model: ["high", "medium", "low"]
                                                    delegate: SmallChip {
                                                        required property string modelData
                                                        text: root.priorityLabel(modelData)
                                                        on: root.newTodoPriority === modelData
                                                        activeColor: root.priorityColor(modelData)
                                                        onClicked: root.newTodoPriority = modelData
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }

                                                SmallChip {
                                                    text: root.newTodoDue !== ""
                                                        ? NotesTodoStore.formatDueDisplay(root.newTodoDue)
                                                        : qsTr("Due date")
                                                    on: root.showCustomDueInput || root.newTodoDue !== ""
                                                    onClicked: root.showCustomDueInput = !root.showCustomDueInput
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                visible: root.showCustomDueInput
                                                spacing: 6

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 4

                                                    SmallChip {
                                                        text: qsTr("Today")
                                                        on: root.newTodoDue === NotesTodoStore.todayDateKey()
                                                        onClicked: root.newTodoDue = NotesTodoStore.todayDateKey()
                                                    }
                                                    SmallChip {
                                                        text: qsTr("Tomorrow")
                                                        on: root.newTodoDue === NotesTodoStore.dateKeyOffset(1)
                                                        onClicked: root.newTodoDue = NotesTodoStore.dateKeyOffset(1)
                                                    }
                                                    SmallChip {
                                                        text: qsTr("+3d")
                                                        on: root.newTodoDue === NotesTodoStore.dateKeyOffset(3)
                                                        onClicked: root.newTodoDue = NotesTodoStore.dateKeyOffset(3)
                                                    }
                                                    SmallChip {
                                                        text: qsTr("Mon")
                                                        on: root.newTodoDue === NotesTodoStore.nextMondayKey()
                                                        onClicked: root.newTodoDue = NotesTodoStore.nextMondayKey()
                                                    }
                                                    Item { Layout.fillWidth: true }
                                                    SmallChip {
                                                        visible: root.newTodoDue !== ""
                                                        text: qsTr("Clear")
                                                        activeColor: root.criticalColor
                                                        onClicked: root.newTodoDue = ""
                                                    }
                                                }

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6

                                                    IconBtn {
                                                        glyph: "chevron_left"
                                                        iconSize: 15
                                                        boxSize: 24
                                                        tip: qsTr("Previous day")
                                                        onClicked: root.newTodoDue = NotesTodoStore.shiftDateKey(root.newTodoDue, -1)
                                                    }

                                                    Rectangle {
                                                        Layout.fillWidth: true
                                                        height: 26
                                                        radius: 8
                                                        color: root.controlColor
                                                        border.width: 1
                                                        border.color: customDueInput.activeFocus ? root.accentColor : root.controlBorderColor

                                                        TextInput {
                                                            id: customDueInput
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 8
                                                            anchors.rightMargin: 8
                                                            verticalAlignment: Text.AlignVCenter
                                                            text: root.newTodoDue
                                                            color: root.textColor
                                                            font.family: root.theme.popup.font.family
                                                            font.pixelSize: ControlBus.fs(11)
                                                            selectByMouse: true
                                                            onActiveFocusChanged: if (activeFocus) root.ensurePinnedForInput()
                                                            onTextEdited: root.newTodoDue = text.trim()

                                                            Text {
                                                                anchors.fill: parent
                                                                verticalAlignment: Text.AlignVCenter
                                                                text: qsTr("YYYY-MM-DD")
                                                                textFormat: Text.PlainText
                                                                color: root.tertiaryColor
                                                                font: customDueInput.font
                                                                visible: customDueInput.text.length === 0
                                                            }
                                                        }
                                                    }

                                                    IconBtn {
                                                        glyph: "chevron_right"
                                                        iconSize: 15
                                                        boxSize: 24
                                                        tip: qsTr("Next day")
                                                        onClicked: root.newTodoDue = NotesTodoStore.shiftDateKey(root.newTodoDue, 1)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Compact Filter Row + Inline Progress Count
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                SmallChip {
                                    text: qsTr("All")
                                    on: root.todoFilter === "all"
                                    onClicked: root.todoFilter = "all"
                                }
                                SmallChip {
                                    text: qsTr("Active")
                                    on: root.todoFilter === "active"
                                    onClicked: root.todoFilter = "active"
                                }
                                SmallChip {
                                    text: qsTr("Done")
                                    on: root.todoFilter === "done"
                                    onClicked: root.todoFilter = "done"
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    visible: root.totalTodoCount > 0
                                    text: qsTr("%1 of %2 done").arg(root.completedTodoCount).arg(root.totalTodoCount)
                                    textFormat: Text.PlainText
                                    color: root.tertiaryColor
                                    font.family: root.theme.popup.font.family
                                    font.pixelSize: ControlBus.fs(11)
                                    font.weight: Font.DemiBold
                                }

                                SmallChip {
                                    visible: root.completedTodoCount > 0
                                    text: root.confirmClearTodos ? qsTr("Confirm?") : qsTr("Clear")
                                    on: root.confirmClearTodos
                                    activeColor: root.criticalColor
                                    onClicked: {
                                        if (root.confirmClearTodos) {
                                            root.confirmClearTodos = false
                                            confirmClearTimer.stop()
                                            NotesTodoStore.clearCompletedTodos()
                                        } else {
                                            root.confirmClearTodos = true
                                            confirmClearTimer.restart()
                                        }
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 3
                                visible: root.totalTodoCount > 0

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 1.5
                                    color: Qt.alpha(root.tertiaryColor, 0.28)
                                }
                                Rectangle {
                                    height: parent.height
                                    radius: 1.5
                                    width: root.totalTodoCount > 0
                                        ? Math.round(parent.width * (root.completedTodoCount / root.totalTodoCount))
                                        : 0
                                    color: root.accentColor
                                    Behavior on width { NumberAnimation { duration: ControlBus.ms(220); easing.type: Easing.OutCubic } }
                                }
                            }

                            // Upcoming Calendar Events Strip (only when synced events exist)
                            Rectangle {
                                Layout.fillWidth: true
                                visible: ControlBus.notesTodoSyncCalendar && root.upcomingCalendarEvents.length > 0
                                implicitHeight: calStripCol.implicitHeight + 10
                                radius: 12
                                color: root.cardColor
                                border.width: 1
                                border.color: root.cardBorderColor

                                ColumnLayout {
                                    id: calStripCol
                                    anchors.fill: parent
                                    anchors.margins: 5
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 5
                                        Layout.rightMargin: 2

                                        Glyph {
                                            text: "calendar_month"
                                            font.pixelSize: 14
                                            color: root.accentColor
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: qsTr("Calendar (%1 upcoming)").arg(root.upcomingCalendarEvents.length)
                                            textFormat: Text.PlainText
                                            color: root.secondaryColor
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(11)
                                            font.weight: Font.DemiBold
                                        }
                                        IconBtn {
                                            glyph: root.calendarStripExpanded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                                            iconSize: 15
                                            boxSize: 22
                                            onClicked: root.calendarStripExpanded = !root.calendarStripExpanded
                                        }
                                    }

                                    Repeater {
                                        model: root.calendarStripExpanded ? root.upcomingCalendarEvents : []
                                        delegate: RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 5
                                            Layout.rightMargin: 2
                                            spacing: 6

                                            Text {
                                                text: NotesTodoStore.formatDueDisplay(modelData.date)
                                                textFormat: Text.PlainText
                                                color: root.accentColor
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(10)
                                                font.weight: Font.DemiBold
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.title || ""
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                color: root.textColor
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(11)
                                            }
                                            SmallChip {
                                                text: qsTr("+ Task")
                                                enabled: !NotesTodoStore.todosFull
                                                opacity: enabled ? 1 : 0.4
                                                onClicked: NotesTodoStore.addTodo(modelData.title, "medium", modelData.date)
                                            }
                                        }
                                    }
                                }
                            }

                            // Todo List (hidden when empty so empty state centers cleanly)
                            ListView {
                                id: todoList
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: count > 0
                                clip: true
                                spacing: 7
                                boundsBehavior: Flickable.StopAtBounds
                                interactive: true
                                model: root.filteredTodos

                                add: Transition {
                                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: ControlBus.ms(160) }
                                    NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: ControlBus.ms(160); easing.type: Easing.OutCubic }
                                }
                                remove: Transition {
                                    NumberAnimation { property: "opacity"; to: 0; duration: ControlBus.ms(140) }
                                }
                                displaced: Transition {
                                    NumberAnimation { properties: "x,y"; duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
                                }

                                ScrollBar.vertical: ScrollBar { id: todoScrollBar; policy: ScrollBar.AsNeeded }

                                delegate: Rectangle {
                                    id: todoRow
                                    required property var modelData
                                    readonly property bool isEditing: root.editingTodoId === modelData.id
                                    readonly property bool overdue: NotesTodoStore.isOverdue(modelData.dueDate, modelData.completed)

                                    width: todoList.width - (todoScrollBar.visible ? 10 : 0)
                                    implicitHeight: isEditing ? editTodoCol.implicitHeight + 16 : viewTodoCol.implicitHeight + 16
                                    radius: 14
                                    color: todoRowMouse.containsMouse ? root.controlHoverColor : root.cardColor
                                    border.width: 1
                                    border.color: isEditing ? root.accentColor : root.cardBorderColor
                                    opacity: modelData.completed && !isEditing ? 0.72 : 1.0

                                    Behavior on color { ColorAnimation { duration: ControlBus.ms(120) } }
                                    Behavior on opacity { NumberAnimation { duration: ControlBus.ms(150) } }

                                    MouseArea {
                                        id: todoRowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onDoubleClicked: root.startEditTodo(todoRow.modelData)
                                    }

                                    // View mode
                                    RowLayout {
                                        id: viewTodoCol
                                        visible: !todoRow.isEditing
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        spacing: 8

                                        Rectangle {
                                            Layout.preferredWidth: 20
                                            Layout.preferredHeight: 20
                                            Layout.alignment: Qt.AlignTop
                                            Layout.topMargin: 1
                                            radius: 6
                                            color: todoRow.modelData.completed ? root.accentColor : "transparent"
                                            border.width: 1.5
                                            border.color: todoRow.modelData.completed ? root.accentColor : root.priorityColor(todoRow.modelData.priority)
                                            scale: checkArea.pressed ? 0.85 : 1.0

                                            Behavior on color { ColorAnimation { duration: ControlBus.ms(140) } }
                                            Behavior on scale { NumberAnimation { duration: ControlBus.ms(100); easing.type: Easing.OutCubic } }

                                            Glyph {
                                                anchors.centerIn: parent
                                                visible: todoRow.modelData.completed
                                                text: "check"
                                                font.pixelSize: 13
                                                color: root.onAccentColor
                                            }

                                            MouseArea {
                                                id: checkArea
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: NotesTodoStore.toggleTodo(todoRow.modelData.id)
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Text {
                                                Layout.fillWidth: true
                                                text: todoRow.modelData.text || ""
                                                textFormat: Text.PlainText
                                                wrapMode: Text.Wrap
                                                color: todoRow.modelData.completed ? root.tertiaryColor : root.textColor
                                                font.family: root.theme.popup.font.family
                                                font.pixelSize: ControlBus.fs(12)
                                                font.strikeout: todoRow.modelData.completed
                                            }

                                            RowLayout {
                                                spacing: 6

                                                Rectangle {
                                                    implicitWidth: prioText.implicitWidth + 10
                                                    implicitHeight: 16
                                                    radius: 5
                                                    color: Qt.alpha(root.priorityColor(todoRow.modelData.priority), root.theme.dark ? 0.20 : 0.14)

                                                    Text {
                                                        id: prioText
                                                        anchors.centerIn: parent
                                                        text: root.priorityLabel(todoRow.modelData.priority)
                                                        textFormat: Text.PlainText
                                                        color: root.priorityColor(todoRow.modelData.priority)
                                                        font.family: root.theme.popup.font.family
                                                        font.pixelSize: ControlBus.fs(10)
                                                        font.weight: Font.DemiBold
                                                    }
                                                }

                                                Rectangle {
                                                    visible: String(todoRow.modelData.dueDate || "").length > 0
                                                    implicitWidth: dueText.implicitWidth + 10
                                                    implicitHeight: 16
                                                    radius: 5
                                                    color: todoRow.overdue
                                                        ? Qt.alpha(root.criticalColor, root.theme.dark ? 0.22 : 0.14)
                                                        : root.controlColor

                                                    Text {
                                                        id: dueText
                                                        anchors.centerIn: parent
                                                        text: (todoRow.overdue ? qsTr("Overdue · ") : "")
                                                            + NotesTodoStore.formatDueDisplay(todoRow.modelData.dueDate)
                                                        textFormat: Text.PlainText
                                                        color: todoRow.overdue ? root.criticalColor : root.secondaryColor
                                                        font.family: root.theme.popup.font.family
                                                        font.pixelSize: ControlBus.fs(10)
                                                        font.weight: todoRow.overdue ? Font.DemiBold : Font.Normal
                                                    }
                                                }
                                            }
                                        }

                                        IconBtn {
                                            Layout.alignment: Qt.AlignTop
                                            glyph: "edit"
                                            iconSize: 13
                                            boxSize: 22
                                            tip: qsTr("Edit")
                                            onClicked: root.startEditTodo(todoRow.modelData)
                                        }

                                        IconBtn {
                                            readonly property bool confirming: root.confirmDeleteTodoId === todoRow.modelData.id
                                            Layout.alignment: Qt.AlignTop
                                            glyph: confirming ? "check" : "delete"
                                            iconSize: 13
                                            boxSize: 22
                                            iconColor: root.criticalColor
                                            active: confirming
                                            tip: confirming ? qsTr("Click again to delete") : qsTr("Delete")
                                            onClicked: {
                                                if (confirming) {
                                                    root.confirmDeleteTodoId = ""
                                                    confirmDeleteTodoTimer.stop()
                                                    NotesTodoStore.deleteTodo(todoRow.modelData.id)
                                                } else {
                                                    root.confirmDeleteTodoId = todoRow.modelData.id
                                                    confirmDeleteTodoTimer.restart()
                                                }
                                            }
                                        }
                                    }

                                    // Inline Edit mode
                                    ColumnLayout {
                                        id: editTodoCol
                                        visible: todoRow.isEditing
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        spacing: 6

                                        TextInput {
                                            Layout.fillWidth: true
                                            text: root.editTodoText
                                            color: root.textColor
                                            font.family: root.theme.popup.font.family
                                            font.pixelSize: ControlBus.fs(12)
                                            selectByMouse: true
                                            onActiveFocusChanged: if (activeFocus) root.ensurePinnedForInput()
                                            onTextChanged: root.editTodoText = text
                                            Keys.onReturnPressed: root.saveEditTodo()
                                            Keys.onEnterPressed: root.saveEditTodo()
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Repeater {
                                                model: ["high", "medium", "low"]
                                                delegate: SmallChip {
                                                    required property string modelData
                                                    text: root.priorityLabel(modelData)
                                                    on: root.editTodoPriority === modelData
                                                    activeColor: root.priorityColor(modelData)
                                                    onClicked: root.editTodoPriority = modelData
                                                }
                                            }

                                            Item { Layout.fillWidth: true }

                                            IconBtn {
                                                glyph: "chevron_left"
                                                iconSize: 14
                                                boxSize: 22
                                                onClicked: root.editTodoDue = NotesTodoStore.shiftDateKey(root.editTodoDue, -1)
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: 82
                                                height: 24
                                                radius: 8
                                                color: root.controlColor
                                                border.width: 1
                                                border.color: root.controlBorderColor

                                                TextInput {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 6
                                                    anchors.rightMargin: 6
                                                    verticalAlignment: Text.AlignVCenter
                                                    text: root.editTodoDue
                                                    color: root.textColor
                                                    font.family: root.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(10)
                                                    selectByMouse: true
                                                    onActiveFocusChanged: if (activeFocus) root.ensurePinnedForInput()
                                                    onTextEdited: root.editTodoDue = text.trim()

                                                    Text {
                                                        anchors.fill: parent
                                                        verticalAlignment: Text.AlignVCenter
                                                        text: qsTr("YYYY-MM-DD")
                                                        textFormat: Text.PlainText
                                                        color: root.tertiaryColor
                                                        font.family: root.theme.popup.font.family
                                                        font.pixelSize: ControlBus.fs(10)
                                                        visible: parent.text.length === 0
                                                    }
                                                }
                                            }

                                            IconBtn {
                                                glyph: "chevron_right"
                                                iconSize: 14
                                                boxSize: 22
                                                onClicked: root.editTodoDue = NotesTodoStore.shiftDateKey(root.editTodoDue, 1)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            SmallChip {
                                                visible: root.editTodoDue !== ""
                                                text: qsTr("Clear date")
                                                activeColor: root.criticalColor
                                                onClicked: root.editTodoDue = ""
                                            }

                                            Item { Layout.fillWidth: true }

                                            SmallChip {
                                                text: qsTr("Cancel")
                                                onClicked: root.editingTodoId = ""
                                            }

                                            SmallChip {
                                                text: qsTr("Save")
                                                on: true
                                                onClicked: root.saveEditTodo()
                                            }
                                        }
                                    }
                                }
                            }

                            // Centered Todo Empty State
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: todoList.count === 0

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    width: parent.width - 40

                                    Glyph {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "task_alt"
                                        font.pixelSize: 34
                                        color: root.tertiaryColor
                                    }
                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: root.todoFilter === "done"
                                            ? qsTr("No completed tasks")
                                            : root.todoFilter === "active"
                                                ? qsTr("All caught up!")
                                                : qsTr("No tasks yet")
                                        textFormat: Text.PlainText
                                        color: root.textColor
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: ControlBus.fs(13)
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                        text: qsTr("Type a task above and press Enter.")
                                        textFormat: Text.PlainText
                                        color: root.secondaryColor
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: ControlBus.fs(11)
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
