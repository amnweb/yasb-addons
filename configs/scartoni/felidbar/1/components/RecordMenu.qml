pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../themes" as Themes

Menu {
    id: menu

    required property QtObject settings
    required property color outlineColor
    property bool calendarSurface: false

    popupType: Popup.Item
    padding: 6
    spacing: 2
    topInset: 0
    leftInset: 0
    rightInset: 0
    bottomInset: 0
    font: settings.menuFont
    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: menu.settings.menuOpenDuration
            easing.type: Easing.OutCubic
        }
    }
    background: Rectangle {
        implicitWidth: menu.settings.menuWidth
        radius: menu.settings.menuRadius
        color: menu.calendarSurface ? menu.settings.theme.colors.card : menu.settings.menuColor
        border.width: (menu.settings.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
        border.color: menu.outlineColor
    }
}
