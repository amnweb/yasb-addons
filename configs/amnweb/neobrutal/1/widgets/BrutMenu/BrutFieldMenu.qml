import QtQuick
import QtQuick.Controls
import "../BrutKit"

// The text fields' right-click menu, acting on the field that opened it with popup(field)
BrutMenu {
    id: fieldMenu

    readonly property TextField editor: parent as TextField
    readonly property bool editable: !(editor?.readOnly ?? true)
    readonly property bool selected: (editor?.selectedText.length ?? 0) > 0

    // A window of its own, so it opens where clicked even past the popup's edges
    popupType: Popup.Window
    // Its window is reused, and Windows shows it again under the popup unless it is raised first
    onAboutToShow: contentItem.Window.window?.raise()

    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue7a7"
        text: qsTr("Undo")
        enabled: fieldMenu.editor?.canUndo ?? false
        onTriggered: fieldMenu.editor.undo()
    }
    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue7a6"
        text: qsTr("Redo")
        enabled: fieldMenu.editor?.canRedo ?? false
        onTriggered: fieldMenu.editor.redo()
    }
    BrutSeparator {
        look: fieldMenu.look
    }
    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue8c6"
        text: qsTr("Cut")
        enabled: fieldMenu.editable && fieldMenu.selected
        onTriggered: fieldMenu.editor.cut()
    }
    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue8c8"
        text: qsTr("Copy")
        enabled: fieldMenu.selected
        onTriggered: fieldMenu.editor.copy()
    }
    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue77f"
        text: qsTr("Paste")
        enabled: fieldMenu.editable && (fieldMenu.editor?.canPaste ?? false)
        onTriggered: fieldMenu.editor.paste()
    }
    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue74d"
        text: qsTr("Delete")
        enabled: fieldMenu.editable && fieldMenu.selected
        onTriggered: fieldMenu.editor.remove(fieldMenu.editor.selectionStart, fieldMenu.editor.selectionEnd)
    }
    BrutSeparator {
        look: fieldMenu.look
    }
    BrutMenuItem {
        look: fieldMenu.look
        glyph: "\ue8b3"
        text: qsTr("Select All")
        onTriggered: fieldMenu.editor.selectAll()
    }
}
