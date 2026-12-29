// Entry and Divider are instantiated across files and need unbound creation contexts.
pragma ComponentBehavior: Unbound
import QtQuick
import QtQuick.Controls
import "../../themes" as Themes

Menu {
    id: menu

    required property QtObject settings
    required property color outlineColor
    property bool calendarSurface: false

    component Entry: MenuItem {
        id: entry

        required property QtObject settings
        property color labelColor: settings.popupTextColor
        property bool showsSelection: checkable
        property bool selected: checked
        implicitHeight: 34
        leftPadding: 12
        rightPadding: showsSelection || subMenu ? 32 : 12
        font: settings.popupFont
        Accessible.checkable: showsSelection
        Accessible.checked: selected

        contentItem: Text {
            text: entry.text
            textFormat: Text.PlainText
            font: entry.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            color: entry.enabled ? entry.labelColor : entry.settings.popupTertiaryTextColor
        }
        arrow: Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: !!entry.subMenu
            text: "\ue5cc"
            font.family: entry.settings.theme.popup.iconFont.family
            font.pixelSize: 20
            color: entry.settings.accentColor
        }
        indicator: Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            visible: entry.showsSelection && entry.selected
            text: "\ue668"
            font.family: entry.settings.theme.popup.iconFont.family
            font.pixelSize: 14
            color: entry.settings.accentColor
        }
        background: Rectangle {
            radius: 10
            color: entry.highlighted || entry.selected ? entry.settings.tonalColor : "transparent"
        }
    }

    component Divider: MenuSeparator {
        id: divider
        required property color accentColor
        padding: 5
        contentItem: Rectangle {
            implicitHeight: 1
            color: Qt.alpha(divider.accentColor, 0.20)
        }
    }

    // Qt confines item menus to the window, which extends beyond the visible panel.
    // Both attachment points are in anchor coordinates; keep the anchor for outside clicks.
    function openInPanel(panel: Item, anchor: Item, x: real, belowY: real, aboveY: real) {
        const inset = 8
        const below = anchor.mapToItem(panel, x, belowY)
        const bottom = panel.height - implicitHeight - inset
        const left = Math.max(inset, Math.min(below.x, panel.width - implicitWidth - inset))
        const top = below.y <= bottom ? below.y : anchor.mapToItem(panel, x, aboveY).y - implicitHeight
        popup(anchor, anchor.mapFromItem(panel, left, Math.max(inset, Math.min(top, bottom))))
    }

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
