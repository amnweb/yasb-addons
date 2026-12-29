import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// Click, then press a combination with at least one modifier. Escape cancels.
RowLayout {
    id: hk
    required property Theme theme
    property string value: ""
    property string defaultValue: ""
    property bool recording: false
    signal hotkeyPicked(string keys)
    property string action: ""
    property string conflict: ""

    // Refuses a combination that another action already has
    function pick(keys: string): void {
        const owner = ControlBus.hotkeyOwner(action, keys)
        conflict = owner === "" ? "" : qsTr("%1 is used by %2").arg(formatKeys(keys)).arg(owner)
        if (owner === "")
            hotkeyPicked(keys)
        else
            conflictTimer.restart()
    }

    Timer { id: conflictTimer; interval: 5000; onTriggered: hk.conflict = "" }

    Text {
        visible: hk.conflict !== ""
        Layout.maximumWidth: 170
        wrapMode: Text.WordWrap
        text: hk.conflict
        textFormat: Text.PlainText
        color: hk.theme.colors.critical
        font.family: hk.theme.popup.font.family
        font.pixelSize: 11
    }

    onRecordingChanged: HotkeyHub.paused = recording
    Component.onDestruction: if (recording) HotkeyHub.paused = false
    onVisibleChanged: if (!visible) recording = false

    spacing: 8

    function formatKeys(raw: string): string {
        if (!raw) return qsTr("Set shortcut")
        return String(raw).split("+").map(s => {
            const p = s.trim()
            return p.length > 0 ? (p[0].toUpperCase() + p.slice(1)) : ""
        }).filter(Boolean).join(" + ")
    }

    function keyNameForEvent(event): string {
        const k = event.key
        if (event.modifiers & Qt.KeypadModifier) {
            if (k >= Qt.Key_0 && k <= Qt.Key_9) return "numpad" + String.fromCharCode(k)
            if (k === Qt.Key_Plus) return "add"
            if (k === Qt.Key_Minus) return "subtract"
            if (k === Qt.Key_Asterisk) return "multiply"
            if (k === Qt.Key_Slash) return "divide"
            if (k === Qt.Key_Period) return "decimal"
        }
        if (k >= Qt.Key_A && k <= Qt.Key_Z)
            return String.fromCharCode(k).toLowerCase()
        if (k >= Qt.Key_0 && k <= Qt.Key_9)
            return String.fromCharCode(k)
        // With Shift held the number row reports its symbol (US layout)
        const shifted = [Qt.Key_ParenRight, Qt.Key_Exclam, Qt.Key_At, Qt.Key_NumberSign, Qt.Key_Dollar,
            Qt.Key_Percent, Qt.Key_AsciiCircum, Qt.Key_Ampersand, Qt.Key_Asterisk, Qt.Key_ParenLeft].indexOf(k)
        if (shifted >= 0 && (event.modifiers & Qt.ShiftModifier))
            return String(shifted)
        if (k >= Qt.Key_F1 && k <= Qt.Key_F24)
            return "f" + String(k - Qt.Key_F1 + 1)
        if (k === Qt.Key_Space) return "space"
        if (k === Qt.Key_Tab || k === Qt.Key_Backtab) return "tab"
        // Punctuation, with and without Shift (US layout, as the number row above)
        const punctuation = [
            ["semicolon", Qt.Key_Semicolon, Qt.Key_Colon], ["equal", Qt.Key_Equal, Qt.Key_Plus],
            ["comma", Qt.Key_Comma, Qt.Key_Less], ["minus", Qt.Key_Minus, Qt.Key_Underscore],
            ["period", Qt.Key_Period, Qt.Key_Greater], ["slash", Qt.Key_Slash, Qt.Key_Question],
            ["backquote", Qt.Key_QuoteLeft, Qt.Key_AsciiTilde], ["bracketleft", Qt.Key_BracketLeft, Qt.Key_BraceLeft],
            ["backslash", Qt.Key_Backslash, Qt.Key_Bar], ["bracketright", Qt.Key_BracketRight, Qt.Key_BraceRight],
            ["quote", Qt.Key_Apostrophe, Qt.Key_QuoteDbl]]
        const match = punctuation.find(p => p[1] === k || p[2] === k)
        if (match) return match[0]
        if (k === Qt.Key_Return || k === Qt.Key_Enter) return "enter"
        return ""
    }

    component LinkButton: Rectangle {
        id: link
        property string text
        signal clicked()
        implicitWidth: linkText.implicitWidth + 20
        implicitHeight: 30
        radius: 8
        color: linkMouse.containsMouse ? hk.theme.colors.controlHover : hk.theme.colors.control
        border.width: 1
        border.color: hk.theme.colors.controlBorder
        Text { id: linkText; anchors.centerIn: parent; text: link.text; color: hk.theme.colors.text; font.family: hk.theme.popup.font.family; font.pixelSize: 12 }
        MouseArea { id: linkMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: link.clicked() }
    }

    Rectangle {
        id: hkBtn
        implicitWidth: Math.max(130, hkBtnText.implicitWidth + 24)
        implicitHeight: 30
        radius: 8
        focus: hk.recording
        color: hk.recording
            ? Qt.alpha(hk.theme.colors.accent, hk.theme.dark ? 0.22 : 0.14)
            : (hkMouse.containsMouse ? hk.theme.colors.controlHover : hk.theme.colors.control)
        border.width: 1
        border.color: hk.recording ? hk.theme.colors.accent : hk.theme.colors.controlBorder

        Keys.onPressed: event => {
            if (!hk.recording)
                return
            event.accepted = true
            if (event.key === Qt.Key_Escape) {
                hk.recording = false
                return
            }
            const keyPart = hk.keyNameForEvent(event)
            const mods = []
            if (event.modifiers & Qt.ControlModifier) mods.push("ctrl")
            if (event.modifiers & Qt.AltModifier) mods.push("alt")
            if (event.modifiers & Qt.ShiftModifier) mods.push("shift")
            if (event.modifiers & Qt.MetaModifier) mods.push("win")
            if (!keyPart || mods.length === 0)
                return
            mods.push(keyPart)
            hk.recording = false
            hk.pick(mods.join("+"))
        }

        onActiveFocusChanged: if (!activeFocus) hk.recording = false

        Text {
            id: hkBtnText
            anchors.centerIn: parent
            text: hk.recording ? qsTr("Press shortcut…") : hk.formatKeys(hk.value)
            textFormat: Text.PlainText
            color: hk.recording ? hk.theme.colors.accent : hk.value ? hk.theme.colors.text : hk.theme.colors.textSecondary
            font.family: hk.theme.popup.font.family
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: hkMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                hk.conflict = ""
                hk.recording = !hk.recording
                if (hk.recording)
                    hkBtn.forceActiveFocus()
            }
        }
    }

    LinkButton {
        visible: hk.defaultValue !== "" && hk.value !== hk.defaultValue
        text: qsTr("Reset")
        onClicked: hk.pick(hk.defaultValue)
    }
    LinkButton {
        visible: hk.value !== ""
        text: qsTr("Clear")
        onClicked: hk.hotkeyPicked("")
    }
}
