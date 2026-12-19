pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls

Menu {
    id: menu

    required property QtObject settings
    required property color outlineColor
    required property bool outlined
    readonly property var editor: (parent as TextField) ?? (parent as TextArea)
    readonly property bool editable: !(editor?.readOnly ?? true)
    readonly property bool selected: (editor?.selectedText.length ?? 0) > 0

    // Windows can reopen a reused menu behind its parent popup.
    popupType: Popup.Window
    onAboutToShow: contentItem.Window.window?.raise()
    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: menu.settings.menuOpenDuration
            easing.type: Easing.OutCubic
        }
    }
    topInset: 0
    leftInset: 0
    rightInset: 0
    bottomInset: 0
    font: settings.menuFont
    palette.active.text: settings.menuTextColor
    palette.inactive.text: settings.menuTextColor

    background: Rectangle {
        implicitWidth: menu.settings.menuWidth
        radius: menu.settings.menuRadius
        color: menu.settings.menuColor
        border.width: menu.outlined ? 1 : 0
        border.color: menu.outlineColor
    }
}
