pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import "NoteText.js" as Note
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

// Write a line and press Enter: that is a note. Below it the one that is open, then the others, the newest first.
Item {
    id: notes
    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property var all: store.value.notes
    readonly property var current: Note.find(all, store.value.open)
    readonly property var others: all.filter(note => note.id !== store.value.open)
    // The one pinned to the front, for the Control Center: { id, text, ink, at } or null
    readonly property var front: Note.find(all, store.value.front)
    readonly property color ink: Note.inks[current?.ink ?? 0]
    // The one that was deleted last can be had back for five seconds
    property var gone: null
    Timer { id: forget; interval: 5000; onTriggered: notes.gone = null }

    function add(text: string) {
        if (Note.blank(text)) return
        const id = "n" + Date.now().toString(36) + Math.floor(Math.random()*1296).toString(36)
        const note = { id: id, text: text.trim(), ink: ((all[0]?.ink ?? -1) + 1) % Note.inks.length, at: Date.now() }
        store.set({ open: id, front: store.value.front, notes: [note].concat(withText()) })
    }
    // One that was emptied goes when it is left
    function withText(): var { return all.filter(note => !Note.blank(note.text)) }
    function show(id: string) { page.stop(); store.set({ open: id, front: store.value.front, notes: withText() }) }
    function write(text: string) { if (current && current.text !== text) store.set(Note.changed(store.value, current.id, { text: text, at: Date.now() })) }
    function tick(id: string, line: int) { const note = Note.find(all, id); if (note) store.set(Note.changed(store.value, id, { text: Note.ticked(note.text, line) })) }
    function paint(id: string) { store.set(Note.changed(store.value, id, { ink: (Note.find(all, id).ink + 1) % Note.inks.length })) }
    function pinFront(id: string) { store.set({ open: store.value.open, front: store.value.front === id ? "" : id, notes: all }) }
    function remove(id: string) {
        const note = Note.find(all, id)
        if (!note) return
        page.stop()
        gone = Note.blank(note.text) ? null : { note: note, front: store.value.front === id }
        forget.restart()
        store.set({ open: store.value.open, front: store.value.front, notes: all.filter(other => other.id !== id) })
        entry.forceActiveFocus()
    }
    function undo() {
        if (!gone) return
        store.set({ open: gone.note.id, front: gone.front ? gone.note.id : store.value.front, notes: all.concat([gone.note]) })
        gone = null
        entry.forceActiveFocus()
    }
    function when(at: real): string {
        if (!at) return ""
        const day = new Date(at), today = new Date(), eve = new Date(today.getFullYear(), today.getMonth(), today.getDate()-1)
        if (day.toDateString() === today.toDateString()) return Qt.locale().toString(day, bar.prefs?.clock12 === true ? "h:mm AP" : "HH:mm")
        if (day.toDateString() === eve.toDateString()) return Strings.tr("Yesterday")
        return Qt.locale().toString(day, day.getFullYear() === today.getFullYear() ? "d MMM" : "d MMM yyyy")
    }
    function remaining(text: string): string {
        const left = Note.left(text)
        return Note.items(text) === 0 ? "" : left === 0 ? Strings.tr("All done") : left === 1 ? Strings.tr("1 item left") : Strings.tr("%1 items left").arg(left)
    }
    readonly property var writing: Note
    readonly property alias panelOpen: panel.visible


    DataFolder { id: folder }
    Glass.SavedData { id: store; path: folder.file("notes.json"); clean: Note.clean; rest: 500 }
    // The four sheets of before stay in a file of their own. The new one is written at the first change, not before.
    Component.onCompleted: {
        const text = FileStore.read(store.path), kept = folder.file("notes-four-sheets.json")
        let old = null
        try { old = JSON.parse(text || "null") } catch (damaged) {}
        if (Note.isOld(old) && !FileStore.read(kept)) FileStore.write(kept, text)
    }

    implicitWidth: glyph.implicitWidth
    implicitHeight: glyph.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("Quick note")
    Accessible.onPressAction: openPanel()
    Keys.onReturnPressed: openPanel()
    Keys.onSpacePressed: openPanel()
    Component.onDestruction: panel.hide()

    function openPanel(from) {
        panel.stand = from ?? notes
        panel.toggle()
        if (!panel.closing) Qt.callLater(() => entry.forceActiveFocus())
    }

    Glass.Symbol {
        id: glyph
        anchors.centerIn: parent
        text: "\ue745"
        size: 18
        color: notes.theme.colors.text
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.LeftButton ? notes.openPanel() : notes.bar.showWidgetMenu(notes, "Notes")
    }

    component Words: Glass.PanelText { theme: notes.theme }
    component Tool: Glass.SymbolButton {
        systemReducedMotion: notes.reducedMotion
        implicitWidth: 30; implicitHeight: 30
        ToolTip.visible: hovered
        ToolTip.delay: 500
        ToolTip.text: tip
    }

    Glass.GlassPanel {
        id: panel
        owner: notes
        title: Strings.tr("Quick note")
        width: 320
        margin: 14
        spacing: 8
        onVisibleChanged: if (!visible) {
            page.stop()
            if (notes.withText().length < notes.all.length) store.set({ open: store.value.open, front: store.value.front, notes: notes.withText() })
            if (store.saveLater.running) store.save()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Basic.TextField {
                id: entry
                Layout.fillWidth: true
                implicitHeight: 44
                leftPadding: 40; rightPadding: 12
                verticalAlignment: TextInput.AlignVCenter
                selectByMouse: true
                maximumLength: 4000
                color: notes.theme.colors.text
                selectionColor: Qt.alpha("#ffffff", 0.3)
                selectedTextColor: notes.theme.colors.text
                placeholderText: Strings.tr("New note")
                placeholderTextColor: notes.theme.colors.textSecondary
                font.family: notes.theme.popup.font.family
                font.pixelSize: 14
                Accessible.name: placeholderText
                onAccepted: { notes.add(text); clear() }
                background: Rectangle {
                    radius: 14
                    color: Qt.alpha("#ffffff", entry.activeFocus ? 0.11 : 0.07)
                    border.width: 1
                    border.color: Qt.alpha("#ffffff", entry.activeFocus ? 0.32 : 0.12)
                    Glass.Symbol { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "\ue145"; size: 20; color: notes.theme.colors.textSecondary }
                }
            }
        }

        // What was just deleted
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 40
            visible: notes.gone !== null
            radius: 14
            color: Qt.alpha("#ffffff", 0.07)
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 5 }
                Words { Layout.fillWidth: true; text: Strings.tr("Note deleted"); rank: 1 }
                Glass.GlassAction {
                    systemReducedMotion: notes.reducedMotion
                    implicitHeight: 30
                    implicitWidth: implicitContentWidth + 24
                    text: Strings.tr("Undo")
                    font.family: notes.theme.popup.font.family
                    onClicked: notes.undo()
                }
            }
        }

        // The open one
        Rectangle {
            id: sheet
            Layout.fillWidth: true
            visible: notes.current !== null
            implicitHeight: inner.implicitHeight + 20
            radius: 16
            color: Qt.alpha(notes.ink, 0.16)
            border.width: 1
            border.color: Qt.alpha(notes.ink, 0.45)
            ColumnLayout {
                id: inner
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 12; rightMargin: 8; topMargin: 8 }
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Words {
                        Layout.fillWidth: true
                        text: notes.remaining(notes.current?.text ?? "") || notes.when(notes.current?.at ?? 0)
                        size: 11
                        rank: 1
                    }
                    Tool {
                        tip: Strings.tr("Change the color")
                        onClicked: notes.paint(notes.current.id)
                        contentItem: Item { Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: notes.ink } }
                    }
                    Tool { glyph: "\uf10d"; tip: Strings.tr("Pin to the front"); checked: notes.current !== null && store.value.front === notes.current.id; onClicked: notes.pinFront(notes.current.id) }
                    Tool { glyph: "\ue92e"; tip: Strings.tr("Delete"); onClicked: notes.remove(notes.current.id) }
                }
                Flickable {
                    id: page
                    Layout.fillWidth: true
                    Layout.rightMargin: 4
                    Layout.preferredHeight: Math.min(220, contentHeight)
                    contentWidth: width
                    contentHeight: writes ? paper.implicitHeight : Math.max(36, rows.implicitHeight)
                    clip: contentHeight > height
                    interactive: clip
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: page.clip ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
                    // Read with its boxes to tick, or written
                    property bool writes: false
                    function start(at: int) {
                        paper.text = notes.current.text
                        writes = true
                        paper.forceActiveFocus()
                        paper.cursorPosition = at < 0 ? paper.length : Math.min(at, paper.length)
                    }
                    function stop() { writes = false }
                    function seen(y: real, height: real) {
                        if (y < contentY) contentY = y
                        else if (y + height > contentY + page.height) contentY = Math.max(0, y + height - page.height)
                    }
                    activeFocusOnTab: true
                    Accessible.role: Accessible.EditableText
                    Accessible.name: notes.current?.text ?? ""
                    Keys.onReturnPressed: start(-1)
                    Rectangle { z: 2; anchors.fill: parent; radius: 8; visible: page.activeFocus && !page.writes; color: "transparent"; border.width: 2; border.color: Qt.alpha("#ffffff", 0.5) }
                    TapHandler { enabled: !page.writes; onTapped: page.start(-1) }
                    HoverHandler { enabled: !page.writes; cursorShape: Qt.IBeamCursor }
                    ColumnLayout {
                        id: rows
                        readonly property var lines: notes.current ? Note.lines(notes.current.text) : []
                        readonly property int first: lines.findIndex(line => !Note.blank(line.text))
                        visible: !page.writes
                        width: page.width - (page.clip ? 10 : 0)
                        spacing: 0
                        Repeater {
                            model: rows.lines.length
                            NoteLine {
                                required property int index
                                readonly property var part: rows.lines[index] ?? ({ text: "", item: false, ticked: false })
                                Layout.fillWidth: true
                                theme: notes.theme
                                text: part.text
                                item: part.item
                                ticked: part.ticked
                                heading: index === rows.first && !part.item
                                ink: notes.ink
                                onTicking: notes.tick(notes.current.id, index)
                                onActiveFocusChanged: if (activeFocus) page.seen(y, height)
                            }
                        }
                    }
                    Basic.TextArea {
                        id: paper
                        visible: page.writes
                        width: page.width
                        topPadding: 2; bottomPadding: 2; leftPadding: 0; rightPadding: 10
                        background: null
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        selectByMouse: true
                        color: notes.theme.colors.text
                        selectionColor: Qt.alpha(notes.ink, 0.4)
                        selectedTextColor: notes.theme.colors.text
                        font.family: notes.theme.popup.font.family
                        font.pixelSize: 14
                        KeyNavigation.priority: KeyNavigation.BeforeItem
                        KeyNavigation.tab: entry
                        Accessible.name: Strings.tr("Quick note")
                        onTextChanged: if (page.writes) notes.write(text)
                        onCursorRectangleChanged: if (page.writes) page.seen(cursorRectangle.y, cursorRectangle.height)
                        onActiveFocusChanged: if (!activeFocus && panel.window.active) page.stop()
                        // The next line of a list is part of it. An empty one ends it.
                        Keys.onReturnPressed: event => {
                            const from = text.lastIndexOf("\n", cursorPosition-1) + 1, line = text.slice(from, cursorPosition)
                            if (line === Note.todo) remove(from, cursorPosition)
                            else insert(cursorPosition, line.startsWith(Note.todo) || line.startsWith(Note.done) ? "\n" + Note.todo : "\n")
                        }
                    }
                }
            }
        }
        Words {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            visible: notes.current !== null && notes.others.length === 0 && Note.items(notes.current.text) === 0
            text: Strings.tr("A line that starts with “- ” can be ticked")
            size: 11
            rank: 2
            wrapMode: Text.Wrap
        }

        // The others
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(4.5*44, count*44)
            visible: count > 0
            clip: true
            model: notes.others.length
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            ScrollBar.vertical: ScrollBar { policy: list.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
            delegate: Glass.GlassAction {
                id: entryRow
                required property int index
                readonly property var note: notes.others[index] ?? ({ id: "", text: "", ink: 0, at: 0 })
                width: list.width - (list.interactive ? 10 : 0)
                height: 44
                quiet: true
                opticalCornerRadius: 12
                systemReducedMotion: notes.reducedMotion
                leftPadding: 8; rightPadding: 8; topPadding: 0; bottomPadding: 0
                Accessible.name: [Note.title(note.text), notes.when(note.at)].filter(Boolean).join(", ")
                onClicked: notes.show(note.id)
                onActiveFocusChanged: if (activeFocus) list.positionViewAtIndex(index, ListView.Contain)
                Keys.onReturnPressed: notes.show(note.id)
                Keys.onDeletePressed: notes.remove(note.id)
                contentItem: RowLayout {
                    spacing: 10
                    Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Note.inks[entryRow.note.ink] }
                    Words { Layout.fillWidth: true; text: Note.title(entryRow.note.text) }
                    Glass.Symbol { visible: store.value.front === entryRow.note.id; text: "\ue866"; size: 15; color: notes.theme.colors.textSecondary }
                    Words { visible: text !== ""; text: notes.when(entryRow.note.at); size: 11; rank: 1 }
                }
            }
        }
    }
}
