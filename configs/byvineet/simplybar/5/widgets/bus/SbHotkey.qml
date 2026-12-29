import QtQuick

// Drop-in for Yasb's Hotkey that picks up new keys immediately. `action` names
// the shortcut (its settings key); each bar's copy of a widget declares one.
Item {
    id: hotkey

    required property string action
    property string keys: ""
    signal activated

    visible: false

    onKeysChanged: HotkeyHub.refresh()
    Component.onCompleted: HotkeyHub.add(hotkey)
    Component.onDestruction: HotkeyHub.remove(hotkey)
}
