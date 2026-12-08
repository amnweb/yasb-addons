pragma ComponentBehavior: Bound

// Quick notes from the bar, shared by every bar through NotesStore.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Icons: QtObject {
        property string note
        property string add
        property string back
        property string remove
        property string pin
        property string unpin
    }

    // Every option a user may change, each with its default. Colours and fonts start from the theme.
    component Settings: QtObject {
        required property Theme theme

        // The notes file, such as "D:\\Sync\\notes.json"; "" for notes.json in %LOCALAPPDATA%\YASB\data\amnweb.notes
        property string file: ""
        // Text beside the icon; {count} is the number of notes. "" for the icon alone
        property string label: "{count}"
        // Hides the label while there are no notes
        property bool hideEmptyLabel: true
        property bool tooltip: true
        // Keys that open the popup, such as "alt+shift+n"; "" for none
        property string hotkey: ""
        // Keys that open the popup on a new note; "" for none
        property string newNoteHotkey: ""
        // How a note's last change is shown, as Qt.formatDateTime takes it
        property string dateFormat: "d MMM, HH:mm"
        // Lines of a note shown under its first line in the list
        property int previewLines: 2
        property color textColor: theme.colors.text
        // Labels on the bar take the bar's font; parts set here replace the bar's
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            note: "\ue70b"
            add: "\ue710"
            back: "\ue72b"
            remove: "\ue74d"
            pin: "\ue718"
            unpin: "\ue77a"
        }
        property int popupWidth: 360
        // The list grows with the notes up to this height, then scrolls
        property int listMaxHeight: 420
        property int editorHeight: 300
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupCriticalColor: theme.colors.critical
        property color accentColor: theme.colors.accent
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property real cardRadius: 6
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        // Where the popup opens, in pixels from the screen's top and right edges; -1 for next to the widget
        property int popupTop: -1
        property int popupRight: -1
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font noteTitleFont
        noteTitleFont.family: theme.popup.font.family
        noteTitleFont.pixelSize: 13
        noteTitleFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 11
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // The text menu: the theme's, unless set here
        property int menuWidth: 160
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color menuTextColor: theme.colors.text
        property real menuRadius: theme.menu.radius
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    // A square button with a glyph, for the popup's header and the notes in the list
    component IconButton: Item {
        id: button

        property string glyph
        property string name
        property color glyphColor
        property color hoverColor
        property font glyphFont
        property int glyphSize: 14
        signal activated()

        implicitWidth: 28
        implicitHeight: 28
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: activated()
        Keys.onReturnPressed: activated()
        Keys.onSpacePressed: activated()

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: buttonArea.containsMouse || button.activeFocus ? button.hoverColor : "transparent"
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

    // YASB sets the bar the widget is in; its theme is the bar's
    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property int count: NotesStore.count
    // The note open in this bar's editor, or "" while the list shows
    property string editingUid: ""
    readonly property bool editing: editingUid !== ""
    // true while the editor's text is set from the store, so that isn't taken as typing
    property bool loadingEditor: false
    // The open note's pin and last change, read again from the store whenever the notes change
    property bool editingPinned: false
    property real editingUpdated: 0

    function refreshEditing() {
        const n = editing ? NotesStore.note(editingUid) : null
        if (editing && !n) {
            // Removed on another bar
            editingUid = ""
            return
        }
        editingPinned = n?.pinned ?? false
        editingUpdated = n?.updated ?? 0
    }

    function firstLine(text: string): string {
        const lines = text.split("\n").map(l => l.trim()).filter(l => l !== "")
        return lines.length > 0 ? lines[0] : qsTr("Empty note")
    }

    function restLines(text: string): string {
        const lines = text.split("\n").map(l => l.trim()).filter(l => l !== "")
        return lines.slice(1).join("\n")
    }

    function formatDate(ms: real): string {
        return Qt.formatDateTime(new Date(ms), settings.dateFormat)
    }

    function openEditor(uid: string) {
        const n = NotesStore.note(uid)
        if (!n)
            return
        loadingEditor = true
        editor.text = n.text
        editor.cursorPosition = editor.length
        loadingEditor = false
        editingUid = uid
        refreshEditing()
        editor.forceActiveFocus()
    }

    // Back to the list; a note left empty is removed
    function closeEditor() {
        if (!editing)
            return
        const uid = editingUid
        editingUid = ""
        NotesStore.dropIfEmpty(uid)
    }

    function newNote() {
        openEditor(NotesStore.add(""))
    }

    function removeNote(uid: string) {
        if (uid === editingUid)
            editingUid = ""
        NotesStore.remove(uid)
    }

    // Next to the widget on the bar's side away from the screen edge, kept on the screen
    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - popup.width - gap : start.x + (width - popup.width) / 2
        let py = edge === "top" ? start.y + height + gap
            : edge === "bottom" ? start.y - popup.height - gap : start.y + (height - popup.height) / 2
        const screen = root.Screen
        if (settings.popupRight >= 0)
            px = screen.virtualX + screen.width - popup.width - settings.popupRight
        if (settings.popupTop >= 0)
            py = screen.virtualY + settings.popupTop
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        placePopup()
        popup.open()
    }

    function openOnNewNote() {
        if (!popup.visible) {
            placePopup()
            popup.open()
        }
        newNote()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Notes: %1").arg(count)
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

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
        function onVisibleChanged() {
            if (!popup.visible)
                root.closeEditor()
        }
    }

    Row {
        id: row

        height: parent.height
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.settings.icons.note
            textFormat: Text.PlainText
            color: root.settings.textColor
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== "" && !(root.settings.hideEmptyLabel && root.count === 0)
            text: root.settings.label.replace("{count}", root.count)
            textFormat: Text.PlainText
            color: root.settings.textColor
            font: root.settings.font
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    ToolTip {
        popupType: Popup.Window
        visible: root.settings.tooltip && area.containsMouse && !popup.visible
        delay: 400
        text: root.count === 1 ? qsTr("1 note") : qsTr("%1 notes").arg(root.count)
        // Away from the bar's edge
        y: root.edge === "bottom" ? -implicitHeight - root.settings.popupGap : root.height + root.settings.popupGap
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: qsTr("Notes")
        width: root.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                width: parent.width
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: root.editing ? 8 : 16
                    Layout.rightMargin: 10
                    Layout.topMargin: 12
                    Layout.bottomMargin: 10
                    spacing: 4

                    IconButton {
                        visible: root.editing
                        glyph: root.settings.icons.back
                        name: qsTr("Back to the notes")
                        glyphColor: root.settings.popupTextColor
                        hoverColor: root.settings.popupHoverColor
                        glyphFont: root.settings.popupIconFont
                        onActivated: root.closeEditor()
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.editing ? qsTr("Note") : qsTr("Notes")
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    IconButton {
                        visible: root.editing
                        glyph: root.editingPinned ? root.settings.icons.unpin : root.settings.icons.pin
                        name: root.editingPinned ? qsTr("Unpin") : qsTr("Pin to the top")
                        glyphColor: root.editingPinned ? root.settings.accentColor : root.settings.popupTextColor
                        hoverColor: root.settings.popupHoverColor
                        glyphFont: root.settings.popupIconFont
                        onActivated: NotesStore.togglePin(root.editingUid)
                    }

                    IconButton {
                        visible: root.editing
                        glyph: root.settings.icons.remove
                        name: qsTr("Delete note")
                        glyphColor: root.settings.popupTextColor
                        hoverColor: root.settings.popupHoverColor
                        glyphFont: root.settings.popupIconFont
                        onActivated: root.removeNote(root.editingUid)
                    }

                    IconButton {
                        visible: !root.editing
                        glyph: root.settings.icons.add
                        name: qsTr("New note")
                        glyphColor: root.settings.popupTextColor
                        hoverColor: root.settings.popupHoverColor
                        glyphFont: root.settings.popupIconFont
                        onActivated: root.newNote()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: root.settings.popupDividerColor
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 10
                    visible: NotesStore.error !== ""
                    text: NotesStore.error + "\n" + qsTr("Changes are not saved until the file is fixed.")
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.settings.popupCriticalColor
                    font: root.settings.smallFont
                }

                // The list of notes
                Text {
                    Layout.fillWidth: true
                    Layout.margins: 24
                    visible: !root.editing && root.count === 0
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("No notes yet. Click + to write one.")
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                ListView {
                    id: list

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight + topMargin + bottomMargin, root.settings.listMaxHeight)
                    visible: !root.editing && root.count > 0
                    clip: true
                    topMargin: 8
                    bottomMargin: 8
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: NotesStore.notes
                    ScrollBar.vertical: ScrollBar {}

                    delegate: Item {
                        id: entry

                        required property string uid
                        required property string text
                        required property real updated
                        required property bool pinned
                        readonly property string rest: root.restLines(text)

                        width: ListView.view.width
                        height: card.height

                        Rectangle {
                            id: card

                            x: 10
                            width: parent.width - 20
                            height: cardColumn.implicitHeight + 20
                            radius: root.settings.cardRadius
                            color: cardHover.hovered ? root.settings.popupHoverColor : root.settings.cardColor
                            border.width: 1
                            border.color: root.settings.cardBorderColor

                            HoverHandler {
                                id: cardHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.openEditor(entry.uid)
                            }

                            ColumnLayout {
                                id: cardColumn

                                x: 12
                                y: 10
                                width: parent.width - 24
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        visible: entry.pinned
                                        text: root.settings.icons.pin
                                        textFormat: Text.PlainText
                                        color: root.settings.accentColor
                                        font.family: root.settings.popupIconFont.family
                                        font.weight: root.settings.popupIconFont.weight
                                        font.variableAxes: root.settings.popupIconFont.variableAxes
                                        font.pixelSize: 12
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.firstLine(entry.text)
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: root.settings.popupTextColor
                                        font: root.settings.noteTitleFont
                                    }

                                    IconButton {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        opacity: cardHover.hovered || activeFocus ? 1 : 0
                                        glyph: entry.pinned ? root.settings.icons.unpin : root.settings.icons.pin
                                        glyphSize: 12
                                        name: entry.pinned ? qsTr("Unpin") : qsTr("Pin to the top")
                                        glyphColor: root.settings.popupSecondaryTextColor
                                        hoverColor: root.settings.popupHoverColor
                                        glyphFont: root.settings.popupIconFont
                                        onActivated: NotesStore.togglePin(entry.uid)
                                    }

                                    IconButton {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        opacity: cardHover.hovered || activeFocus ? 1 : 0
                                        glyph: root.settings.icons.remove
                                        glyphSize: 12
                                        name: qsTr("Delete note")
                                        glyphColor: root.settings.popupSecondaryTextColor
                                        hoverColor: root.settings.popupHoverColor
                                        glyphFont: root.settings.popupIconFont
                                        onActivated: root.removeNote(entry.uid)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: entry.rest !== "" && root.settings.previewLines > 0
                                    text: entry.rest
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    elide: Text.ElideRight
                                    maximumLineCount: Math.max(1, root.settings.previewLines)
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 2
                                    text: root.formatDate(entry.updated)
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font: root.settings.smallFont
                                }
                            }
                        }
                    }
                }

                // The editor
                ScrollView {
                    id: editorScroll

                    Layout.fillWidth: true
                    Layout.preferredHeight: root.settings.editorHeight
                    Layout.topMargin: 4
                    visible: root.editing

                    TextArea {
                        id: editor

                        // Qt's own text menu is replaced by textMenu, which the right button opens
                        ContextMenu.menu: null

                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onPressedChanged: {
                                if (pressed === (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press))
                                    textMenu.popup()
                            }
                        }

                        leftPadding: 16
                        rightPadding: 16
                        topPadding: 10
                        bottomPadding: 10
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        placeholderText: qsTr("Write a note. The first line is its title.")
                        color: root.settings.popupTextColor
                        placeholderTextColor: root.settings.popupTertiaryTextColor
                        font: root.settings.popupFont
                        background: Item {}
                        Accessible.name: qsTr("Note")
                        onTextChanged: {
                            if (!root.loadingEditor && root.editing)
                                NotesStore.update(root.editingUid, text)
                        }

                        Menu {
                            id: textMenu

                            popupType: Popup.Window
                            // Its reused window would open under the popup
                            onAboutToShow: contentItem.Window.window?.raise()
                            enter: Transition {
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.settings.menuOpenDuration; easing.type: Easing.OutCubic }
                            }
                            topInset: 0
                            leftInset: 0
                            rightInset: 0
                            bottomInset: 0
                            font: root.settings.menuFont
                            // Active and inactive only, so disabled items keep the style's dimmed colours
                            palette.active.text: root.settings.menuTextColor
                            palette.inactive.text: root.settings.menuTextColor

                            background: Rectangle {
                                implicitWidth: root.settings.menuWidth
                                radius: root.settings.menuRadius
                                color: root.settings.menuColor
                                border.color: root.settings.menuBorderColor
                            }

                            MenuItem {
                                text: qsTr("Undo")
                                enabled: editor.canUndo
                                onTriggered: editor.undo()
                            }
                            MenuItem {
                                text: qsTr("Redo")
                                enabled: editor.canRedo
                                onTriggered: editor.redo()
                            }
                            MenuSeparator {}
                            MenuItem {
                                text: qsTr("Cut")
                                enabled: editor.selectedText.length > 0
                                onTriggered: editor.cut()
                            }
                            MenuItem {
                                text: qsTr("Copy")
                                enabled: editor.selectedText.length > 0
                                onTriggered: editor.copy()
                            }
                            MenuItem {
                                text: qsTr("Paste")
                                enabled: editor.canPaste
                                onTriggered: editor.paste()
                            }
                            MenuSeparator {}
                            MenuItem {
                                text: qsTr("Select all")
                                enabled: editor.length > 0
                                onTriggered: editor.selectAll()
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    visible: root.editing
                    color: root.settings.popupDividerColor
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 8
                    Layout.bottomMargin: 10
                    visible: root.editing
                    text: qsTr("Edited %1 \u00b7 %2 characters").arg(root.formatDate(root.editingUpdated)).arg(editor.length)
                    textFormat: Text.PlainText
                    color: root.settings.popupTertiaryTextColor
                    font: root.settings.smallFont
                }
            }
        }
    }
}
