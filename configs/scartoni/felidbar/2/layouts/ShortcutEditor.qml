import QtQuick
import "../themes/ColorSchemes"

QtObject {
    id: editor

    property Item capture: null
    property var draft: null
    property bool applying: false
    readonly property var values: draft ?? ColorSchemes.savedShortcuts
    readonly property bool modified: Object.keys(ColorSchemes.shortcutDefaults)
        .some(key => values[key] !== ColorSchemes.savedShortcuts[key])
    readonly property bool canRestore: !applying && Object.keys(ColorSchemes.shortcutDefaults)
        .some(key => values[key] !== ColorSchemes.shortcutDefaults[key])
    signal reloadRequested()

    readonly property var namedKeys: ({
        [Qt.Key_Space]: "space", [Qt.Key_Return]: "enter", [Qt.Key_Enter]: "enter",
        [Qt.Key_Backspace]: "backspace", [Qt.Key_Delete]: "delete", [Qt.Key_Insert]: "insert",
        [Qt.Key_Home]: "home", [Qt.Key_End]: "end", [Qt.Key_PageUp]: "pageup", [Qt.Key_PageDown]: "pagedown",
        [Qt.Key_Left]: "left", [Qt.Key_Up]: "up", [Qt.Key_Right]: "right", [Qt.Key_Down]: "down"
    })

    function beginCapture(recorder: Item) {
        recorder.forceActiveFocus()
        capture = recorder
        ColorSchemes.shortcutCapture = recorder
    }

    function endCapture() {
        if (capture && ColorSchemes.shortcutCapture === capture)
            ColorSchemes.shortcutCapture = null
        capture = null
    }

    function dismiss() {
        endCapture()
        if (!applying)
            draft = null
    }

    function edit(option: string, value: string) {
        if (value !== values[option])
            draft = Object.assign({}, values, { [option]: value })
        endCapture()
    }

    function record(option: string, code: int, flags: int): string {
        if (code === Qt.Key_Escape) {
            endCapture()
            return ""
        }
        if (code === Qt.Key_Backspace && flags === Qt.NoModifier) {
            edit(option, "")
            return ""
        }
        const isFunction = code >= Qt.Key_F1 && code <= Qt.Key_F24
        const isLetterOrDigit = (code >= Qt.Key_A && code <= Qt.Key_Z)
            || (code >= Qt.Key_0 && code <= Qt.Key_9)
        const key = isFunction ? "f" + (code - Qt.Key_F1 + 1)
            : isLetterOrDigit ? String.fromCharCode(code).toLowerCase() : namedKeys[code]
        if (!key || (flags & Qt.KeypadModifier))
            return "appearance.shortcutUnsupported"
        const modifiers = [[Qt.MetaModifier, "win"], [Qt.ControlModifier, "ctrl"],
            [Qt.AltModifier, "alt"], [Qt.ShiftModifier, "shift"]]
            .filter(pair => flags & pair[0]).map(pair => pair[1])
        if (!modifiers.length && !isFunction)
            return "appearance.shortcutNeedsModifier"
        const keys = [...modifiers, key].join("+")
        if (keys === "ctrl+alt+shift+b" || Object.keys(ColorSchemes.shortcutDefaults)
                .some(other => other !== option && other !== "panelScreen" && values[other] === keys))
            return "appearance.shortcutTaken"
        edit(option, keys)
        return ""
    }

    function apply() {
        if (!modified || applying)
            return
        applying = true
        if (!ColorSchemes.updateOptions({ shortcuts: values }))
            applying = false
    }

    // A different preference can finish saving while the shortcut draft is still pending.
    function finishApply() {
        if (!applying || modified)
            return
        applying = false
        draft = null
        reloadRequested()
    }

    readonly property Connections persistence: Connections {
        target: ColorSchemes
        function onDiskOptionsChanged() {
            if (editor.applying)
                Qt.callLater(editor.finishApply)
        }
        function onSaveFailedChanged() {
            if (ColorSchemes.saveFailed)
                editor.applying = false
        }
    }
}
