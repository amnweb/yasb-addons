pragma ComponentBehavior: Bound

// Quick notes from the bar, shared by every bar through NotesStore.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../layouts" as Layouts
import "../../themes" as Themes
import "../../themes/ColorSchemes"

Item {
    id: root

    component Icons: QtObject {
        property string note
        property string back
        property string more
    }

    component Settings: QtObject {
        required property Theme theme

        // Use an explicit notes file, or leave this empty to use the widget's DataFolder.
        property string file: ""
        // Text beside the icon when the count is shown; {count} uses a localized note label by default
        property string label: "{count}"
        property bool hideEmptyLabel: true
        property bool tooltip: true
        // Keys that open the popup, such as "alt+shift+n"; "" for none
        property string hotkey: ""
        // Keys that open the popup on a new note; "" for none
        property string newNoteHotkey: ""
        property string dateFormat: "d MMM, HH:mm"
        property string dateLocale: ColorSchemes.localeName
        // Lines of a note shown under its first line in the list
        property int previewLines: 2
        property color textColor: theme.colors.accent
        // Labels on the bar take the bar's font; parts set here replace the bar's
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: 22
        readonly property Icons icons: Icons {
            note: "\ue745"
            back: "\ue5c4"
            more: "\ue5d3"
        }
        property int popupWidth: panelStyle.panelWidth
        property int editorHeight: 180
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color popupCriticalColor: theme.colors.critical
        property color popupSuccessColor: theme.colors.success
        property color accentColor: theme.colors.accent
        property color onAccentColor: theme.colors.textOnAccent
        property color noteCardColor: theme.colors.controlHover
        property color tonalColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.20))
        property color cardColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.10))
        property color pinnedAccent: theme.colors.accent
        property real cardRadius: panelStyle.cardRadius
        property real popupRadius: panelStyle.panelRadius
        property real popupGap: theme.popup.gap
        // Where the popup opens, in pixels from the screen's top and right edges; -1 for next to the widget
        property int popupTop: -1
        property int popupRight: -1
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: panelStyle.titleSize
        popupTitleFont.weight: 700
        property font noteTitleFont
        noteTitleFont.family: theme.popup.font.family
        noteTitleFont.pixelSize: 15
        noteTitleFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 12
        property int menuWidth: 190
        property color menuColor: popupColor
        property color menuOutlineColor: theme.colors.cardBorder
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    component IconButton: Item {
        id: button

        property string glyph
        property string name
        property color glyphColor
        property color hoverColor
        property color idleColor: "transparent"
        property font glyphFont
        property int glyphSize: 14
        signal activated()

        implicitWidth: 30
        implicitHeight: 30
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: activated()
        Keys.onReturnPressed: activated()
        Keys.onSpacePressed: activated()

        Rectangle {
            anchors.fill: parent
            radius: buttonArea.pressed ? 11 : height / 2
            color: buttonArea.containsMouse || button.activeFocus ? button.hoverColor : button.idleColor
            Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            textFormat: Text.PlainText
            color: button.glyphColor
            font.family: button.glyphFont.family
            font.weight: button.glyphFont.weight
            font.variableAxes: button.glyphFont.variableAxes
            font.pixelSize: button.glyphSize
        }

        MouseArea {
            id: buttonArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.activated()
        }
    }

    component FelidButton: Button {
        id: action
        property bool filled: false
        property string leadingGlyph: ""
        property color fillColor: root.settings.accentColor
        property color inkColor: root.settings.onAccentColor
        readonly property color labelColor: !enabled ? root.settings.popupTertiaryTextColor
            : filled ? inkColor : root.settings.popupTextColor

        implicitHeight: 42
        leftPadding: 16
        rightPadding: 16
        topPadding: 8
        bottomPadding: 8
        font: root.settings.popupFont

        contentItem: Item {
            implicitWidth: actionLabel.implicitWidth
            implicitHeight: actionLabel.implicitHeight
            Row {
                id: actionLabel
                anchors.centerIn: parent
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: action.leadingGlyph !== ""
                    text: action.leadingGlyph
                    font.family: root.theme.popup.iconFont.family
                    font.pixelSize: 16
                    color: action.labelColor
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: action.text
                    font: action.font
                    color: action.labelColor
                }
            }
        }

        background: Rectangle {
            radius: action.down ? 12 : height / 2
            color: !action.enabled ? root.settings.cardColor
                : action.filled ? Qt.tint(action.fillColor, Qt.alpha(action.inkColor, action.hovered ? 0.12 : 0))
                : action.hovered ? root.settings.popupHoverColor : root.settings.tonalColor
            border.width: action.visualFocus ? 2 : 0
            border.color: action.filled ? action.inkColor
                : Qt.alpha(root.settings.accentColor, action.visualFocus || action.hovered ? 1 : 0.45)
            Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
    }

    component WidgetMenu: RecordMenu {
        settings: root.settings
        outlineColor: root.settings.menuOutlineColor
    }

    component FelidMenuItem: MenuItem {
        id: menuAction
        property bool destructive: false
        property bool viewChoice: false
        property bool selectedView: false

        implicitHeight: 34
        leftPadding: 12
        rightPadding: viewChoice || subMenu ? 32 : 12
        font: root.settings.popupFont
        Accessible.checkable: viewChoice
        Accessible.checked: selectedView

        arrow: Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: !!menuAction.subMenu
            text: "\ue5cc"
            font.family: root.theme.popup.iconFont.family
            font.pixelSize: 20
            color: root.settings.accentColor
        }

        indicator: Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: menuAction.selectedView
            text: "\ue668"
            font.family: root.theme.popup.iconFont.family
            font.pixelSize: 14
            color: root.settings.accentColor
        }

        contentItem: Text {
            text: menuAction.text
            font: menuAction.font
            color: !menuAction.enabled ? root.settings.popupTertiaryTextColor
                : menuAction.destructive ? root.settings.popupCriticalColor : root.settings.popupTextColor
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: 10
            color: menuAction.highlighted || menuAction.selectedView ? root.settings.tonalColor : "transparent"
        }
    }

    component NoteColorChoice: FelidMenuItem {
        id: choice

        required property string colorKey
        viewChoice: true
        selectedView: noteMenu.colorKey === colorKey
        onTriggered: {
            const uid = noteMenu.uid
            colorMenu.dismiss()
            NotesStore.setColor(uid, colorKey)
        }

        contentItem: RowLayout {
            spacing: 8

            Rectangle {
                implicitWidth: 14
                implicitHeight: 14
                radius: height / 2
                color: choice.colorKey === "" ? root.settings.cardColor : root.noteColor(choice.colorKey)
            }

            Text {
                Layout.fillWidth: true
                text: choice.text
                textFormat: Text.PlainText
                font: choice.font
                color: root.settings.popupTextColor
                elide: Text.ElideRight
            }
        }
    }

    component FelidMenuDivider: MenuSeparator {
        padding: 5
        contentItem: Rectangle {
            implicitHeight: 1
            color: Qt.alpha(root.settings.accentColor, 0.20)
        }
    }

    component TextMenuHandlers: SelectionMenuHandler {
        onMenuRequested: p => {
            const field = input ?? edit
            if (!root.editing || !field.visible)
                return
            if (edit?.readOnly) {
                readTextMenu.field = edit
                root.openTextMenu(readTextMenu, field, p)
            } else {
                textMenu.input = input
                textMenu.edit = edit
                root.openTextMenu(textMenu, field, p)
            }
        }
    }

    component ReadingText: TextEdit {
        id: readingArea

        readOnly: true
        selectByMouse: true
        persistentSelection: readTextMenu.field === readingArea
        selectionColor: root.settings.accentColor
        selectedTextColor: root.settings.onAccentColor
        textFormat: TextEdit.PlainText
        wrapMode: TextEdit.Wrap
        renderType: TextEdit.NativeRendering
        color: root.settings.popupTextColor
        font: root.settings.popupFont

        TextMenuHandlers { edit: readingArea }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Themes.FelidbarTheme popupAppearance: theme as Themes.FelidbarTheme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property int count: NotesStore.count
    readonly property bool configuredCount: bar.widgetText.Notes
    property bool showCount: configuredCount
    onConfiguredCountChanged: showCount = configuredCount
    readonly property bool listMode: NotesStore.listMode
    onListModeChanged: {
        if (listMode)
            popup.view?.listView.positionViewAtBeginning()
        else
            popup.view?.gridView.positionViewAtBeginning()
    }
    // The note open in this bar's editor, or "" while the list shows
    property string editingUid: ""
    readonly property bool editing: editingUid !== ""
    readonly property bool editingForm: editing && !reading
    property bool creatingNote: false
    property bool reading: false
    property string readingText: ""
    readonly property int readingBreak: readingText.indexOf("\n")
    // The open note's last change, read again from the store whenever the notes change.
    property real editingUpdated: 0
    property string pendingDeleteUid: ""
    NotesAndTasksPanelMetrics { id: panelStyle }

    TextEdit {
        id: copyBuffer
        visible: false
        textFormat: TextEdit.PlainText
    }

    function refreshEditing() {
        if (creatingNote)
            return
        const n = editing ? NotesStore.note(editingUid) : null
        if (editing && !n) {
            // Removed on another bar
            closeEditor()
            return
        }
        if (reading)
            readingText = n?.text ?? ""
        editingUpdated = n?.updated ?? 0
    }

    function noteLines(text: string): list<string> {
        return text.split("\n").map(line => line.trim()).filter(line => line !== "")
    }

    function copyNote(uid: string) {
        const note = NotesStore.note(uid)
        if (!note)
            return
        copyBuffer.text = note.text
        copyBuffer.selectAll()
        copyBuffer.copy()
    }

    function formatDate(ms: real): string {
        return Qt.locale(settings.dateLocale).toString(new Date(ms), settings.dateFormat)
    }

    function noteColor(key: string): color {
        switch (key) {
        case "lavender": return settings.accentColor
        case "pink": return settings.popupCriticalColor
        case "green": return settings.popupSuccessColor
        case "yellow": return theme.colors.warning
        default: return "transparent"
        }
    }

    function openReader(uid: string) {
        activatePopup()
        reading = true
        editingUid = uid
        refreshEditing()
    }

    function openEditor(uid: string) {
        const n = NotesStore.note(uid)
        if (!n)
            return
        activatePopup()
        reading = false
        creatingNote = false
        const separator = n.text.indexOf("\n")
        const titleEditor = popup.view.titleField
        const editor = popup.view.bodyField
        titleEditor.text = separator < 0 ? n.text : n.text.slice(0, separator)
        editor.text = separator < 0 ? "" : n.text.slice(separator + 1)
        editor.cursorPosition = editor.length
        editingUid = uid
        refreshEditing()
        Qt.callLater(focusTitle)
    }

    function activatePopup() {
        contentLoader.active = true
        pendingDeleteUid = ""
        popup.hoverPreview?.dismissForClick(popup)
        if (!popup.visible) {
            placePopup()
            popup.open()
        }
    }

    function focusTitle() {
        if (popup.visible && editingForm)
            popup.view.titleField.forceActiveFocus()
    }

    // Closing the window is temporary; leaving the editor explicitly discards the draft.
    function closeEditor() {
        if (!editing)
            return
        textMenu.close()
        readTextMenu.close()
        submittedNote = null
        editingUid = ""
        creatingNote = false
        reading = false
        readingText = ""
        popup.view?.titleField.clear()
        popup.view?.bodyField.clear()
    }

    function newNote() {
        activatePopup()
        closeEditor()
        creatingNote = true
        editingUpdated = Date.now()
        popup.view.titleField.text = ""
        popup.view.bodyField.text = ""
        editingUid = "__new__"
        Qt.callLater(focusTitle)
    }

    property var submittedNote: null

    function noteDraft(): string {
        const body = popup.view.bodyField.text
        return popup.view.titleField.text.trim() + (body.trim() !== "" ? "\n" + body : "")
    }

    function saveEditor() {
        const title = popup.view.titleField.text.trim()
        if (!editingForm || title === "")
            return
        // Keep the title and body in the existing single-string format.
        const text = noteDraft()
        if (creatingNote) {
            editingUid = NotesStore.add(text)
            creatingNote = false
        } else {
            NotesStore.update(editingUid, text)
        }
        submittedNote = { uid: editingUid, text: text }
        if (NotesStore.save())
            closeEditor()
    }

    Connections {
        target: NotesStore
        function onSaved() {
            const submitted = root.submittedNote
            root.submittedNote = null
            if (submitted && root.editingForm && root.editingUid === submitted.uid && root.noteDraft() === submitted.text)
                root.closeEditor()
        }
    }

    function removeNote(uid: string) {
        if (uid === editingUid)
            closeEditor()
        NotesStore.remove(uid)
    }

    function confirmRemove(uid: string) {
        if (NotesStore.note(uid))
            pendingDeleteUid = uid
    }

    function openNoteMenu(uid: string, anchor: Item) {
        const toggled = (noteMenu.visible || colorMenu.visible) && noteMenu.uid === uid
        closeNoteMenus()
        if (toggled)
            return
        const note = NotesStore.note(uid)
        if (!note)
            return
        noteMenu.uid = uid
        noteMenu.pinned = note.pinned
        noteMenu.colorKey = noteColor(note.colorKey).a > 0 ? note.colorKey : ""
        const inset = 8
        const corner = anchor.mapToItem(surface, anchor.width - noteMenu.implicitWidth, anchor.height + 4)
        const panelX = Math.max(inset, Math.min(corner.x, surface.width - noteMenu.implicitWidth - inset))
        const bottom = surface.height - noteMenu.implicitHeight - inset
        const above = anchor.mapToItem(surface, 0, -4).y - noteMenu.implicitHeight
        const panelY = Math.max(inset, Math.min(corner.y <= bottom ? corner.y : above, bottom))
        noteMenu.popup(anchor, anchor.mapFromItem(surface, panelX, panelY))
    }

    function closeNoteMenus() {
        colorMenu.close()
        noteMenu.close()
    }

    function openTextMenu(menu: WidgetMenu, field: Item, at: point) {
        field.forceActiveFocus()
        const p = field.mapToItem(surface, at.x, at.y)
        const inset = 8
        const right = surface.width - menu.implicitWidth - inset
        const bottom = surface.height - menu.implicitHeight - inset
        const x = Math.max(inset, Math.min(p.x + 4, right))
        const y = Math.max(inset, Math.min(p.y + 8 <= bottom ? p.y + 8 : p.y - menu.implicitHeight - 6, bottom))
        menu.popup(surface, x, y)
    }

    function placePopup() {
        panelStyle.place(popup, root)
    }

    function togglePopup() {
        contentLoader.active = true
        panelStyle.toggle(popup, root)
    }

    function openOnNewNote() {
        if (hasDraft()) {
            activatePopup()
            return
        }
        newNote()
    }

    function hasDraft(): bool {
        if (!editingForm || !popup.view)
            return false
        const title = popup.view.titleField.text
        const body = popup.view.bodyField.text
        if (creatingNote)
            return title !== "" || body !== ""
        const original = NotesStore.note(editingUid)?.text ?? ""
        const split = original.indexOf("\n")
        return title !== (split < 0 ? original : original.slice(0, split))
            || body !== (split < 0 ? "" : original.slice(split + 1))
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight + sideLabel.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("notes.accessibleSummary").arg(count)
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // Every copy of the widget names the same file, so the store reads it once
    Component.onCompleted: NotesStore.use(settings.file)
    Connections {
        target: root.settings
        function onFileChanged() { NotesStore.use(root.settings.file) }
    }

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: {
        closeEditor()
        popup.hide()
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Hotkey {
        keys: root.settings.newNoteHotkey
        onActivated: root.openOnNewNote()
    }

    // The open note changed, moved or was removed, here or on another bar
    Connections {
        target: NotesStore.notes
        enabled: root.editing
        function onDataChanged() { root.refreshEditing() }
        function onRowsMoved() { root.refreshEditing() }
        function onRowsRemoved() { root.refreshEditing() }
    }

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Timer {
        id: draftExpiry
        interval: 10 * 60 * 1000
        onTriggered: if (!popup.visible) root.closeEditor()
    }

    Row {
        id: row

        anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
        height: parent.height - sideLabel.implicitHeight
        spacing: 6

        Text {
            id: noteIcon

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 1
            text: root.settings.icons.note
            textFormat: Text.PlainText
            color: noteHover.color
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize

            BarIconHover {
                id: noteHover
                theme: root.theme
                baseColor: root.settings.textColor
                hovered: area.containsMouse
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.bar.vertical && root.showCount && text !== "" && !(root.settings.hideEmptyLabel && root.count === 0)
            text: root.settings.label === "{count}"
                ? (root.count === 1 ? ColorSchemes.translate("notes.value1Note") : ColorSchemes.translate("notes.count").arg(root.count))
                : root.settings.label.replace("{count}", root.count)
            textFormat: Text.PlainText
            color: noteHover.color
            font: root.settings.font
        }
    }

    SideBarLabel {
        id: sideLabel
        text: root.bar.vertical && root.showCount && (!root.settings.hideEmptyLabel || root.count > 0)
            ? String(root.count) : ""
        labelFont: root.settings.font
        ink: noteHover.color
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.togglePopup()
            else
                root.showCount = !root.showCount
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: noteIcon
        hoverRequested: root.settings.tooltip && area.containsMouse && !area.pressed && !popup.visible
        tonalDetail: true
        badgeTone: root.settings.pinnedAccent
        text: root.count === 1 ? ColorSchemes.translate("notes.value1Note") : ColorSchemes.translate("notes.count").arg(root.count)
        detail: ColorSchemes.translate("notes.pinnedCount").arg(NotesStore.pinnedCount)
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        readonly property NotesView view: contentLoader.item as NotesView
        dragHandle: view?.heading ?? null
        property Layouts.PopupHoverPreview hoverPreview
        Component.onCompleted: Qt.callLater(() => {
            const watchingBar = root.bar as Layouts.PopupWatchingBar
            hoverPreview = watchingBar?.watchPopup(popup, () => root.togglePopup(),
                () => triggerHover.hovered, () => panelHover.hovered, null) ?? null
        })

        property real reveal: 0

        title: ColorSchemes.translate("notes.title")
        width: panelStyle.fitWidth(root.Screen.width, root.settings.popupWidth)
        height: panelStyle.fitHeight(root.Screen.desktopAvailableHeight, root.edge, root.bar.height, root.settings.popupGap)
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onHeightChanged: { if (visible) root.placePopup() }
        onVisibleChanged: {
            if (visible) {
                draftExpiry.stop()
            } else {
                if (root.hasDraft())
                    draftExpiry.restart()
                else
                    root.closeEditor()
                reveal = 0
                root.pendingDeleteUid = ""
                root.closeNoteMenus()
                viewMenu.close()
                textMenu.close()
                readTextMenu.close()
            }
        }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }

            anchors.fill: parent
            radius: root.popupAppearance?.popupCornerRadius ?? root.settings.popupRadius
            border.width: root.popupAppearance?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
            color: ColorSchemes.popupSurface(root.settings.popupColor)
            opacity: popup.reveal
            scale: 0.95 + popup.reveal * 0.05
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            Loader {
                id: contentLoader
                anchors.fill: parent
                anchors.margins: panelStyle.margin
                active: false
                sourceComponent: NotesView {}
            }

            component NotesView: ColumnLayout {
                readonly property alias heading: headerTitle
                readonly property alias listView: notesList
                readonly property alias gridView: notesGrid
                readonly property alias titleField: titleEditor
                readonly property alias bodyField: editor
                spacing: panelStyle.gap

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: panelStyle.headerHeight
                    spacing: panelStyle.gap

                    IconButton {
                        visible: root.editing
                        glyph: root.settings.icons.back
                        name: ColorSchemes.translate("notes.backToNotes")
                        glyphColor: root.settings.accentColor
                        idleColor: root.settings.cardColor
                        hoverColor: root.settings.popupHoverColor
                        glyphFont: root.theme.popup.iconFont
                        onActivated: root.closeEditor()
                    }

                    Text {
                        visible: !root.editing
                        text: "\uea19"
                        font.family: root.theme.popup.iconFont.family
                        font.pixelSize: panelStyle.titleSize
                        color: root.settings.accentColor
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: root.editing ? ColorSchemes.translate("notes.notebook") : ColorSchemes.translate("notes.myNotebook")
                            color: root.settings.accentColor
                            font.family: root.settings.smallFont.family
                            font.pixelSize: 11
                            font.weight: 600
                            font.letterSpacing: 1.5
                        }

                        Text {
                            id: headerTitle
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: !root.editing ? ColorSchemes.translate("notes.title") : root.creatingNote ? ColorSchemes.translate("notes.newNote")
                                : root.reading ? ColorSchemes.translate("notes.preview") : ColorSchemes.translate("notes.editNote")
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.popupTitleFont
                        }

                    }

                    IconButton {
                        id: viewButton
                        visible: !root.editing
                        glyph: root.settings.icons.more
                        glyphFont: root.theme.popup.iconFont
                        glyphSize: 17
                        name: ColorSchemes.translate("common.viewOptions")
                        glyphColor: root.settings.accentColor
                        idleColor: viewMenu.visible ? root.settings.tonalColor : root.settings.cardColor
                        hoverColor: root.settings.tonalColor
                        onActivated: {
                            if (viewMenu.visible)
                                viewMenu.close()
                            else
                                viewMenu.popup(viewButton, viewButton.width - viewMenu.implicitWidth, viewButton.height + 4)
                        }
                    }

                    PopupPinButton {
                        panelWindow: popup
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: !root.editing
                    Layout.fillHeight: false
                    Layout.minimumHeight: panelStyle.controlHeight
                    Layout.preferredHeight: panelStyle.controlHeight
                    Layout.maximumHeight: panelStyle.controlHeight
                    spacing: panelStyle.gap

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: height / 2
                        color: root.settings.cardColor

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: panelStyle.cardPadding
                            anchors.rightMargin: panelStyle.cardPadding
                            spacing: panelStyle.gap
                            Text {
                                text: "\ue745"
                                font.family: root.theme.popup.iconFont.family
                                font.pixelSize: 18
                                color: root.settings.accentColor
                            }
                            Text {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("notes.everyIdeaDeservesAPlace")
                                font: root.settings.popupFont
                                color: root.settings.popupSecondaryTextColor
                                elide: Text.ElideRight
                            }
                        }
                    }

                    FelidButton {
                        text: ColorSchemes.translate("notes.newNote")
                        leadingGlyph: "\ue145"
                        filled: true
                        Layout.fillHeight: true
                        onClicked: root.newNote()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: NotesStore.error !== "" || NotesStore.status !== ""
                    text: NotesStore.error ? NotesStore.error + "\n" + ColorSchemes.translate("storage.retry")
                        : NotesStore.status
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.settings.popupCriticalColor
                    font: root.settings.smallFont
                    activeFocusOnTab: NotesStore.error !== ""
                    Accessible.name: text
                    Accessible.role: NotesStore.error ? Accessible.Button : Accessible.StaticText
                    Accessible.onPressAction: NotesStore.retry()
                    Keys.onReturnPressed: NotesStore.retry()
                    Keys.onSpacePressed: NotesStore.retry()
                    TapHandler { enabled: NotesStore.error !== ""; onTapped: NotesStore.retry() }
                }

                RowLayout {
                    visible: !root.editing
                    Layout.fillWidth: true
                    Layout.preferredHeight: panelStyle.tabHeight
                    spacing: panelStyle.gap

                    MetadataBadge {
                        glyph: "\ue865"
                        label: root.count === 1 ? ColorSchemes.translate("notes.value1Note") : ColorSchemes.translate("notes.count").arg(root.count)
                        foreground: root.settings.popupSecondaryTextColor
                        labelFont: root.settings.smallFont
                        iconFont: root.theme.popup.iconFont
                        tinted: true
                    }

                    Item { Layout.fillWidth: true }

                    MetadataBadge {
                        glyph: root.listMode ? "\ue8ef" : "\ue9b0"
                        label: ColorSchemes.translate(root.listMode ? "common.list" : "common.grid")
                        foreground: root.settings.accentColor
                        labelFont: root.settings.smallFont
                        iconFont: root.theme.popup.iconFont
                        tinted: true
                    }
                }

                // The notes board
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    implicitHeight: emptyMessage.implicitHeight + 42
                    radius: root.settings.cardRadius
                    color: root.settings.cardColor
                    visible: !root.editing && root.count === 0

                    Text {
                        id: emptyMessage
                        anchors.centerIn: parent
                        width: parent.width - 32
                        horizontalAlignment: Text.AlignHCenter
                        text: ColorSchemes.translate("notes.aSpaceForYourIdeasCreate")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupFont
                    }
                }

                GridView {
                    id: notesGrid

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: !root.editing && !root.listMode && root.count > 0
                    clip: true
                    cellWidth: Math.floor((width - panelStyle.scrollGutter) / 2)
                    cellHeight: panelStyle.gridCellHeight
                    bottomMargin: panelStyle.gap
                    boundsBehavior: Flickable.StopAtBounds
                    model: !root.listMode ? NotesStore.notes : null
                    delegate: noteDelegate
                    onMovementStarted: root.closeNoteMenus()
                    ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }
                }

                ListView {
                    id: notesList

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: !root.editing && root.listMode && root.count > 0
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    bottomMargin: panelStyle.gap
                    model: root.listMode ? NotesStore.notes : null
                    delegate: noteDelegate
                    onMovementStarted: root.closeNoteMenus()
                    section.property: "pinned"
                    ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }
                    section.delegate: Item {
                        id: noteSection

                        required property string section
                        width: ListView.view.width
                        implicitHeight: 24

                        RowLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 24
                            anchors.rightMargin: 24
                            anchors.bottomMargin: 5
                            spacing: 7

                            Rectangle {
                                implicitWidth: 5
                                implicitHeight: 5
                                radius: 2.5
                                color: root.settings.popupSecondaryTextColor
                            }
                            Text {
                                text: noteSection.section === "true" ? ColorSchemes.translate("common.pinnedGroup") : ColorSchemes.translate("common.recent")
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.smallFont.family
                                font.pixelSize: root.settings.smallFont.pixelSize
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: Qt.alpha(root.settings.popupSecondaryTextColor, 0.22)
                            }
                        }
                    }
                }

                Component {
                    id: noteDelegate

                    Item {
                        id: entry

                        required property string uid
                        required property string text
                        required property real updated
                        required property bool pinned
                        required property string colorKey
                        readonly property list<string> lines: root.noteLines(text)
                        readonly property string titleText: lines[0] ?? ColorSchemes.translate("notes.emptyNote")
                        readonly property string rest: lines.slice(1).join("\n")
                        readonly property color customColor: root.noteColor(colorKey)
                        readonly property bool gridCard: !!GridView.view
                        readonly property bool hasColor: customColor.a > 0
                        readonly property bool hasPreview: rest !== "" && root.settings.previewLines > 0
                        width: gridCard ? GridView.view.cellWidth : (ListView.view?.width ?? 0)
                        height: gridCard ? GridView.view.cellHeight : panelStyle.listRowHeight

                        Rectangle {
                            id: card

                            anchors.fill: parent
                            anchors.leftMargin: 0
                            anchors.rightMargin: entry.gridCard ? panelStyle.gap : panelStyle.scrollGutter + panelStyle.gap
                            anchors.topMargin: entry.gridCard ? 3 : 2
                            anchors.bottomMargin: anchors.topMargin
                            radius: root.settings.cardRadius
                            color: entry.gridCard
                                ? (entry.hasColor
                                    ? Qt.tint(root.settings.cardColor, Qt.alpha(entry.customColor, cardHover.hovered ? 0.29 : 0.21))
                                    : Qt.tint(root.settings.noteCardColor, Qt.alpha(root.settings.accentColor, cardHover.hovered ? 0.06 : 0)))
                                : Qt.tint(root.settings.popupColor, Qt.alpha(
                                    entry.hasColor ? entry.customColor : root.settings.accentColor,
                                    cardHover.hovered ? (entry.hasColor ? 0.20 : 0.13) : entry.hasColor ? 0.13 : 0.07))
                            Behavior on color { ColorAnimation { duration: 130 } }

                            HoverHandler {
                                id: cardHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            MouseArea {
                                id: noteArea
                                anchors.fill: parent
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: entry.pinned ? ColorSchemes.translate("notes.pinnedNote").arg(entry.titleText) : entry.titleText
                                onClicked: root.openReader(entry.uid)
                                Accessible.onPressAction: root.openReader(entry.uid)
                                Keys.onReturnPressed: root.openReader(entry.uid)
                                Keys.onSpacePressed: root.openReader(entry.uid)
                            }
                            border.width: noteArea.activeFocus ? 2 : 0
                            border.color: root.settings.accentColor

                            IconButton {
                                id: noteMoreButton

                                implicitWidth: 28
                                implicitHeight: 28
                                z: 1
                                anchors.right: parent.right
                                anchors.rightMargin: 6
                                anchors.top: entry.gridCard ? parent.top : undefined
                                anchors.topMargin: 6
                                anchors.verticalCenter: entry.gridCard ? undefined : parent.verticalCenter
                                glyph: root.settings.icons.more
                                name: ColorSchemes.translate("notes.noteMenu")
                                glyphColor: root.settings.popupSecondaryTextColor
                                hoverColor: root.settings.popupHoverColor
                                glyphFont: root.theme.popup.iconFont
                                onActivated: root.openNoteMenu(entry.uid, noteMoreButton)
                            }

                            ColumnLayout {
                                visible: entry.gridCard
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: cardFooter.top
                                anchors.margins: panelStyle.cardPadding
                                anchors.bottomMargin: 3
                                clip: true
                                spacing: 3

                                MetadataBadge {
                                    visible: entry.pinned
                                    Layout.preferredHeight: 19
                                    glyph: "\uf10d"
                                    label: ColorSchemes.translate("common.pinned")
                                    foreground: root.settings.pinnedAccent
                                    labelFont: root.settings.smallFont
                                    iconFont: root.theme.popup.iconFont
                                    tinted: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.rightMargin: entry.pinned ? 0 : noteMoreButton.width + 6 - panelStyle.cardPadding
                                    text: entry.titleText
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupTextColor
                                    font: root.settings.noteTitleFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: entry.hasPreview
                                    text: entry.rest
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    elide: Text.ElideRight
                                    maximumLineCount: Math.min(entry.pinned ? 2 : 3, root.settings.previewLines)
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupFont
                                }

                                Item { Layout.fillHeight: true }
                            }

                            MetadataBadge {
                                id: cardFooter
                                visible: entry.gridCard
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: panelStyle.cardPadding
                                anchors.rightMargin: panelStyle.cardPadding
                                anchors.bottomMargin: 7
                                height: implicitHeight
                                glyph: "\ue935"
                                label: root.formatDate(entry.updated)
                                foreground: root.settings.popupSecondaryTextColor
                                labelFont: root.settings.smallFont
                                iconFont: root.theme.popup.iconFont
                            }

                            RowLayout {
                                visible: !entry.gridCard
                                anchors.left: parent.left
                                anchors.right: noteMoreButton.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: panelStyle.cardPadding
                                anchors.rightMargin: 4
                                spacing: panelStyle.gap

                                MetadataBadge {
                                    visible: entry.pinned
                                    Layout.preferredHeight: 20
                                    glyph: "\uf10d"
                                    Accessible.name: ColorSchemes.translate("common.pinned")
                                    foreground: root.settings.pinnedAccent
                                    labelFont: root.settings.smallFont
                                    iconFont: root.theme.popup.iconFont
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: entry.titleText
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: root.settings.popupTextColor
                                        font: root.settings.noteTitleFont
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: entry.hasPreview
                                        text: entry.rest.replace(/\s+/g, " ")
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: root.settings.popupSecondaryTextColor
                                        font: root.settings.smallFont
                                    }
                                }

                                MetadataBadge {
                                    Layout.maximumWidth: Math.floor(card.width * 0.32)
                                    glyph: "\ue935"
                                    label: root.formatDate(entry.updated)
                                    foreground: root.settings.popupSecondaryTextColor
                                    labelFont: root.settings.smallFont
                                    iconFont: root.theme.popup.iconFont
                                }
                            }
                        }
                    }
                }

                RowLayout {

                    visible: !root.editing && root.pendingDeleteUid !== ""
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("common.deleteConfirmation").arg(root.noteLines(NotesStore.note(root.pendingDeleteUid)?.text ?? "")[0]
                            ?? ColorSchemes.translate("notes.emptyNote"))
                        textFormat: Text.PlainText
                        color: root.settings.popupCriticalColor
                        font: root.settings.popupFont
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    FelidButton {
                        text: ColorSchemes.translate("common.cancel")
                        onClicked: root.pendingDeleteUid = ""
                    }
                    FelidButton {
                        filled: true
                        fillColor: root.settings.popupCriticalColor
                        text: ColorSchemes.translate("common.delete")
                        onClicked: {
                            const uid = root.pendingDeleteUid
                            root.pendingDeleteUid = ""
                            root.removeNote(uid)
                        }
                    }
                }

                ScrollView {
                    id: readerScroll

                    visible: root.editing && root.reading
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }

                    onVisibleChanged: {
                        const flickable = contentItem as Flickable
                        if (visible && flickable)
                            flickable.contentY = flickable.originY
                    }

                    background: Rectangle {
                        radius: root.settings.cardRadius
                        color: root.settings.noteCardColor
                    }

                    Column {
                        id: readerColumn

                        width: readerScroll.availableWidth
                        padding: 16
                        rightPadding: padding + panelStyle.scrollGutter
                        spacing: 10

                        ReadingText {
                            width: readerColumn.width - readerColumn.leftPadding - readerColumn.rightPadding
                            text: root.readingBreak < 0 ? root.readingText : root.readingText.slice(0, root.readingBreak)
                            font: root.settings.noteTitleFont
                        }

                        ReadingText {
                            width: readerColumn.width - readerColumn.leftPadding - readerColumn.rightPadding
                            visible: text !== ""
                            text: root.readingBreak < 0 ? "" : root.readingText.slice(root.readingBreak + 1)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.editingForm
                    text: ColorSchemes.translate("common.title")
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.smallFont
                }

                TextField {
                    id: titleEditor

                    Layout.fillWidth: true
                    Layout.preferredHeight: panelStyle.controlHeight
                    visible: root.editingForm
                    placeholderText: ColorSchemes.translate("notes.giveYourNoteATitle")
                    color: root.settings.popupTextColor
                    placeholderTextColor: root.settings.popupSecondaryTextColor
                    font: root.settings.noteTitleFont
                    renderType: TextInput.NativeRendering
                    leftPadding: 16
                    rightPadding: 16
                    selectByMouse: true
                    persistentSelection: textMenu.input === titleEditor
                    selectionColor: root.settings.accentColor
                    selectedTextColor: root.settings.onAccentColor
                    Accessible.name: ColorSchemes.translate("notes.noteTitle")
                    ContextMenu.menu: null

                    TextMenuHandlers { input: titleEditor }

                    background: Rectangle {
                        radius: panelStyle.cardRadius
                        color: root.settings.noteCardColor
                        border.width: titleEditor.activeFocus ? 1 : 0
                        border.color: root.settings.accentColor
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.editingForm
                    text: ColorSchemes.translate("notes.content")
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.smallFont
                }

                ScrollView {
                    id: editorScroll

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: root.settings.editorHeight
                    visible: root.editingForm
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }
                    background: Rectangle {
                        radius: root.settings.cardRadius
                        color: root.settings.noteCardColor
                        border.width: editor.activeFocus ? 1 : 0
                        border.color: root.settings.accentColor
                    }

                    TextArea {
                        id: editor

                        ContextMenu.menu: null
                        TextMenuHandlers { edit: editor }

                        leftPadding: 12
                        rightPadding: leftPadding + panelStyle.scrollGutter
                        topPadding: 12
                        bottomPadding: 12
                        width: editorScroll.availableWidth
                        height: Math.max(editorScroll.availableHeight, contentHeight + topPadding + bottomPadding)
                        verticalAlignment: Text.AlignTop
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        persistentSelection: textMenu.edit === editor
                        selectionColor: root.settings.accentColor
                        selectedTextColor: root.settings.onAccentColor
                        placeholderText: ColorSchemes.translate("notes.writeYourNote")
                        color: root.settings.popupTextColor
                        placeholderTextColor: root.settings.popupTertiaryTextColor
                        font: root.settings.popupFont
                        background: Item {}
                        Accessible.name: ColorSchemes.translate("notes.noteContent")
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.editingForm
                    spacing: panelStyle.gap

                    Item { Layout.fillWidth: true }

                    FelidButton {
                        Layout.preferredHeight: panelStyle.controlHeight
                        text: ColorSchemes.translate("common.cancel")
                        onClicked: root.closeEditor()
                    }

                    FelidButton {
                        Layout.preferredHeight: panelStyle.controlHeight
                        filled: true
                        text: ColorSchemes.translate("common.save")
                        enabled: titleEditor.text.trim() !== ""
                        onClicked: root.saveEditor()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.editing
                    readonly property int totalCharacters: root.reading ? root.readingText.length
                        : titleEditor.length + (editor.length > 0 ? editor.length + 1 : 0)
                    text: root.creatingNote ? ColorSchemes.translate("notes.draftCharacters").arg(totalCharacters)
                        : ColorSchemes.translate("notes.editedCharacters").arg(root.formatDate(root.editingUpdated)).arg(totalCharacters)
                    textFormat: Text.PlainText
                    color: root.settings.popupTertiaryTextColor
                    font: root.settings.smallFont
                }
            }

            WidgetMenu {
                id: textMenu
                calendarSurface: true

                property TextInput input
                property TextEdit edit
                readonly property bool hasSelection: (input?.selectedText.length ?? edit?.selectedText.length ?? 0) > 0

                onClosed: {
                    input = null
                    edit = null
                }

                FelidMenuItem {
                    text: ColorSchemes.translate("common.undo")
                    enabled: textMenu.input?.canUndo ?? textMenu.edit?.canUndo ?? false
                    onTriggered: textMenu.input ? textMenu.input.undo() : textMenu.edit?.undo()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.redo")
                    enabled: textMenu.input?.canRedo ?? textMenu.edit?.canRedo ?? false
                    onTriggered: textMenu.input ? textMenu.input.redo() : textMenu.edit?.redo()
                }
                FelidMenuDivider {}
                FelidMenuItem {
                    text: ColorSchemes.translate("common.cut")
                    enabled: textMenu.hasSelection
                    onTriggered: textMenu.input ? textMenu.input.cut() : textMenu.edit?.cut()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    enabled: textMenu.hasSelection
                    onTriggered: textMenu.input ? textMenu.input.copy() : textMenu.edit?.copy()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.paste")
                    enabled: textMenu.input?.canPaste ?? textMenu.edit?.canPaste ?? false
                    onTriggered: textMenu.input ? textMenu.input.paste() : textMenu.edit?.paste()
                }
                FelidMenuDivider {}
                FelidMenuItem {
                    text: ColorSchemes.translate("common.selectAll")
                    enabled: (textMenu.input?.length ?? textMenu.edit?.length ?? 0) > 0
                    onTriggered: textMenu.input ? textMenu.input.selectAll() : textMenu.edit?.selectAll()
                }
            }

            WidgetMenu {
                id: readTextMenu
                calendarSurface: true

                property TextEdit field

                onClosed: field = null

                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    enabled: (readTextMenu.field?.selectedText.length ?? 0) > 0
                    onTriggered: readTextMenu.field?.copy()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.selectAll")
                    enabled: (readTextMenu.field?.length ?? 0) > 0
                    onTriggered: readTextMenu.field?.selectAll()
                }
            }

            WidgetMenu {
                id: viewMenu
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                FelidMenuItem {
                    text: ColorSchemes.translate("common.grid")
                    viewChoice: true
                    selectedView: !root.listMode
                    onTriggered: NotesStore.setListMode(false)
                }

                FelidMenuItem {
                    text: ColorSchemes.translate("common.list")
                    viewChoice: true
                    selectedView: root.listMode
                    onTriggered: NotesStore.setListMode(true)
                }
            }

            WidgetMenu {
                id: noteMenu
                calendarSurface: true

                property string uid: ""
                property bool pinned: false
                property string colorKey: ""

                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
                cascade: false
                delegate: FelidMenuItem {}

                FelidMenuItem {
                    text: ColorSchemes.translate("common.edit")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        root.openEditor(uid)
                    }
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        root.copyNote(uid)
                    }
                }
                FelidMenuItem {
                    text: noteMenu.pinned ? ColorSchemes.translate("common.unpin") : ColorSchemes.translate("common.pinToTop")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        NotesStore.togglePin(uid)
                    }
                }
                WidgetMenu {
                    id: colorMenu
                    calendarSurface: true

                    title: ColorSchemes.translate("notes.noteColor")
                    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                    ItemDelegate {
                        id: colorBack

                        text: colorMenu.title
                        implicitHeight: 34
                        leftPadding: 12
                        rightPadding: 12
                        Accessible.name: ColorSchemes.translate("notes.backToTheNoteMenu")
                        onClicked: {
                            noteMenu.open()
                            colorMenu.close()
                        }

                        contentItem: RowLayout {
                            spacing: 5
                            Text {
                                text: "\ue5cb"
                                color: root.settings.accentColor
                                font.family: root.theme.popup.iconFont.family
                                font.pixelSize: 14
                            }
                            Text {
                                Layout.fillWidth: true
                                text: colorBack.text
                                textFormat: Text.PlainText
                                color: root.settings.accentColor
                                font: root.settings.smallFont
                            }
                        }

                        background: Rectangle {
                            radius: 10
                            color: colorBack.hovered || colorBack.visualFocus
                                ? root.settings.tonalColor : root.settings.cardColor
                        }
                    }

                    NoteColorChoice { text: ColorSchemes.translate("notes.noColor"); colorKey: "" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.lavender"); colorKey: "lavender" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.pink"); colorKey: "pink" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.green"); colorKey: "green" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.yellow"); colorKey: "yellow" }
                }
                FelidMenuDivider {}
                FelidMenuItem {
                    destructive: true
                    text: ColorSchemes.translate("common.delete")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        root.confirmRemove(uid)
                    }
                }
            }

        }
    }
}
