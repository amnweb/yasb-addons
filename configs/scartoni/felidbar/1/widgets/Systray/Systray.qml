pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

Item {
    id: systray

    component Settings: QtObject {
        required property Theme theme

        property string chevronClosed: "\ue5cf"
        property string chevronExpanded: "\ue5ce"
        property color chevronColor: theme.colors.accent
        // Button label; empty shows the chevron.
        property string labelCollapsed: ""
        property string labelExpanded: ""
        // Button side relative to pinned icons: left or right (top or bottom on a vertical bar).
        property string labelPosition: "left"
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property int pinnedIconSize: Math.max(1, Math.round(iconSize * 0.8))
        // Modifier used to pin or unpin an icon: ctrl, alt, or shift.
        property string pinModifier: "alt"
        property int popupWidth: 268
        property int rowHeight: 38
        property int maxVisibleRows: 11
        property int blockHeight: 44
        property int blockMinWidth: 56
        // Popup alignment relative to the button: left, right, or center.
        property string popupAlignment: "center"
        // Windows' own battery, volume and network icons
        property bool showBattery: false
        property bool showVolume: false
        property bool showNetwork: false
        // Process names without .exe, matched case-insensitively (for example, ["discord"]).
        property list<string> hideIcons: []
        property bool tooltip: false
        // Use the Explorer hook instead of the legacy tray window; the first widget sets this for all bars.
        property bool useHook: true
        property color hoveredColor: "transparent"
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property color popupColor: theme.popup.background
        property color popupCardColor: theme.colors.card
        property color popupHoverColor: theme.colors.controlHover
        property color popupAccent: theme.colors.accent
        property real popupRadius: 24
        property real popupGap: theme.popup.gap
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 17
        popupTitleFont.weight: Font.DemiBold
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color menuColor: theme.colors.card
        property color menuTextColor: theme.colors.text
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
        property color popupTextColor: theme.colors.text
        property color popupTertiaryTextColor: theme.colors.textTertiary
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: systray.theme
    }

    readonly property string edge: bar.edge
    readonly property bool vertical: bar.vertical

    readonly property int pinKey: {
        switch (settings.pinModifier.toLowerCase()) {
        case "ctrl":
            return Qt.ControlModifier
        case "shift":
            return Qt.ShiftModifier
        default:
            return Qt.AltModifier
        }
    }
    readonly property string mimeType: "application/x-yasb-systray-icon"
    readonly property Preferences.PreferenceFile viewPreference: Preferences.PreferenceFile {
        path: Addon.Storage.file("Systray/systray-view.txt")
        accepts: mode => mode === "list" || mode === "blocks"
    }
    readonly property bool showBlocks: viewPreference.text.trim() === "blocks"
    // While an icon is dragged, from the bar or the popup
    property bool dragging: false

    function clamp(value: real, low: real, high: real): real {
        return Math.max(low, Math.min(value, high))
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const alignment = settings.popupAlignment
        popup.place(systray, edge, settings.popupGap, bar.vertical || alignment === "center"
            ? "center" : alignment === "left" ? "left" : "right")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else
            openPopup()
    }

    function openPopup() {
        iconList.positionViewAtBeginning()
        placePopup()
        popup.open()
    }

    function openMenu(position: point) {
        const screen = systray.Screen
        toggleMenu.createObject(null, {
            position: position,
            area: Qt.rect(screen.virtualX, screen.virtualY, screen.width, screen.height)
        })
    }

    // The insertion index includes the dragged icon, as required by moveIcon().
    function pinnedDropIndex(x: real, y: real): int {
        for (let index = 0; index < pinnedRepeater.count; ++index) {
            const icon = pinnedRepeater.itemAt(index)
            if (!icon)
                continue
            const point = icon.mapFromItem(pinnedDrop, x, y)
            const along = vertical ? point.y : point.x
            const length = vertical ? icon.height : icon.width
            if (along < length / 2)
                return index
        }
        return pinnedRepeater.count
    }

    function setView(blocks: bool) {
        if (showBlocks === blocks || dragging)
            return
        if (viewPreference.save(blocks ? "blocks" : "list"))
            Qt.callLater(() => iconList?.positionViewAtBeginning())
    }

    function dropIcon(drop: var, pinned: bool, index: int) {
        const iconId = parseInt(drop.getDataAsString(mimeType))
        tray.moveIcon(iconId, pinned, index)
        drop.accept(Qt.MoveAction)
        // Moving to the other list destroys the dragged delegate before its Drag.onDragFinished runs
        dragging = false
    }

    // In Pills the surface needs the full tray width, including the space after the last icon.
    implicitWidth: layout.implicitWidth - (vertical || bar.pillFormat === true ? 0
        : pinnedDrop.empty ? 4 : layout.second === pinnedDrop ? 3 : 0)
    implicitHeight: layout.implicitHeight

    Component.onDestruction: popup.hide()

    // Restore popup focus after a drop so clicks elsewhere can close it.
    onDraggingChanged: {
        if (!dragging && popup.visible)
            popup.window.requestActivate()
    }

    SystrayModel {
        id: tray

        screenName: systray.bar.screenName
        showBattery: systray.settings.showBattery
        showVolume: systray.settings.showVolume
        showNetwork: systray.settings.showNetwork
        hideIcons: systray.settings.hideIcons
        useHook: systray.settings.useHook

        // Close the popup when the menu ends unless the popup has focus.
        onMenuOpenChanged: {
            if (!menuOpen && popup.visible && !popup.window.active)
                popup.close()
        }
    }

    Connections {
        target: systray.Window.window

        function onVisibleChanged() {
            if (!systray.Window.window?.visible)
                popup.hide()
        }

        function onXChanged() {
            if (popup.visible)
                systray.placePopup()
        }

        function onYChanged() {
            if (popup.visible)
                systray.placePopup()
        }
    }

    // Icons that come or go while the popup is open change its size, which moves it away from the button
    Connections {
        target: popup

        function onWidthChanged() {
            if (popup.visible)
                systray.placePopup()
        }

        function onHeightChanged() {
            if (popup.visible)
                systray.placePopup()
        }
    }

    component ViewButton: Button {
        id: viewButton

        leftPadding: 9
        rightPadding: 9
        topPadding: 0
        bottomPadding: 0
        implicitHeight: 25
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        font: systray.settings.popupSmallFont
        Accessible.selected: checked
        HoverHandler { cursorShape: Qt.PointingHandCursor }

        contentItem: Text {
            text: viewButton.text
            font: viewButton.font
            color: viewButton.checked ? systray.theme.colors.textOnAccent : systray.settings.popupTextColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            radius: height / 2
            color: viewButton.checked ? systray.settings.popupAccent
                : viewButton.hovered ? systray.settings.popupHoverColor : "transparent"
            border.width: viewButton.visualFocus ? 1 : 0
            border.color: viewButton.checked ? systray.theme.colors.textOnAccent : systray.settings.popupAccent
        }
    }

    // One tray icon, on the bar or in the popup
    component TrayButton: Item {
        id: button

        required property int index
        required property int iconId
        required property string tip
        required property string source
        // Drop area used to detect drags over this icon.
        property DropArea dropArea: null
        property int padding: 4
        property bool listRow: false
        property bool blockTile: false
        readonly property bool inPopup: listRow || blockTile
        readonly property string appName: tip.split(/\r?\n/).map(line => line.trim()).find(line => line.length > 0)
            ?? ColorSchemes.translate("systray.trayIcon")
        // Open the popup on drag start so it can receive the icon.
        property bool opensPopup: false
        readonly property bool dragOver: {
            if (!dropArea || !dropArea.containsDrag)
                return false
            return contains(mapFromItem(dropArea, dropArea.drag.x, dropArea.drag.y))
        }

        objectName: "trayIcon"
        implicitWidth: !inPopup && !systray.vertical ? systray.settings.pinnedIconSize + 2
            : systray.settings.iconSize + 2 * padding
        implicitHeight: !inPopup && systray.vertical ? systray.settings.pinnedIconSize + 6
            : systray.settings.iconSize + 2 * padding
        opacity: Drag.active ? 0.3 : 1
        activeFocusOnTab: inPopup
        Accessible.role: Accessible.Button
        Accessible.name: inPopup ? appName : tip
        Accessible.onPressAction: tray.click(iconId, Qt.LeftButton)
        Keys.onReturnPressed: tray.click(iconId, Qt.LeftButton)
        Keys.onSpacePressed: tray.click(iconId, Qt.LeftButton)

        Drag.active: dragHandler.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.MoveAction
        Drag.keys: [systray.mimeType]
        Drag.mimeData: ({ [systray.mimeType]: String(button.iconId) })
        Drag.imageSource: button.source
        Drag.imageSourceSize: inPopup ? Qt.size(systray.settings.iconSize, systray.settings.iconSize)
            : Qt.size(trayImage.width, trayImage.height)
        Drag.hotSpot: Qt.point(trayImage.width / 2, trayImage.height / 2)
        Drag.onDragStarted: {
            systray.dragging = true
            if (opensPopup && !popup.visible)
                systray.openPopup()
        }
        Drag.onDragFinished: systray.dragging = false

        Rectangle {
            anchors.fill: parent
            radius: button.inPopup ? 13 : 4
            color: {
                if (button.dragOver)
                    return Qt.alpha(systray.settings.popupAccent, 0.22)
                if ((hover.hovered || button.activeFocus) && !systray.dragging)
                    return button.inPopup ? systray.settings.popupHoverColor : systray.settings.hoveredColor
                return button.blockTile ? systray.settings.popupColor : "transparent"
            }
            Behavior on color { ColorAnimation { duration: 110 } }
        }

        Rectangle {
            visible: button.inPopup
            x: button.blockTile ? Math.round((parent.width - width) / 2) : 7
            anchors.verticalCenter: parent.verticalCenter
            width: button.blockTile ? 24 : 28
            height: width
            radius: button.blockTile ? 8 : 9
            color: button.blockTile ? Qt.alpha(systray.settings.popupAccent, 0.12) : systray.settings.popupColor
        }

        Image {
            id: trayImage

            x: button.listRow ? 7 + (28 - width) / 2 : (parent.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: !button.inPopup ? systray.settings.pinnedIconSize
                : button.blockTile ? 17 : systray.settings.iconSize
            height: width
            sourceSize: Qt.size(width, height)
            source: button.source
            smooth: true
        }

        Text {
            id: nameLabel
            visible: button.listRow
            x: 45
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - x - 10)
            text: button.appName
            textFormat: Text.PlainText
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            maximumLineCount: 1
            color: systray.settings.popupTextColor
            font: systray.settings.popupFont
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            id: tap

            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onTapped: (point, mouseButton) => {
                const leftClick = mouseButton === Qt.LeftButton
                if (leftClick && (tap.point.modifiers & systray.pinKey))
                    tray.togglePinned(button.iconId)
                else if (leftClick && tap.tapCount === 2)
                    tray.doubleClick(button.iconId)
                else
                    tray.click(button.iconId, mouseButton)
            }
        }

        DragHandler {
            id: dragHandler

            target: null
            acceptedButtons: Qt.LeftButton
        }

        BarInfoToolTip {
            bar: systray.bar
            anchorItem: trayImage
            insidePopup: button.inPopup
            wrapTitle: true
            hoverRequested: hover.hovered && !tap.pressed && !systray.dragging && text !== ""
                && (button.inPopup ? popup.visible && (systray.settings.tooltip || button.blockTile
                    || nameLabel.truncated || nameLabel.contentWidth > nameLabel.width || text.includes("\n"))
                    : !popup.visible)
            iconSource: trayImage.source
            badgeGlyph: "\ue5c3"
            text: button.tip.trim()
        }
    }

    // Arrange the button and pinned icons along the bar; labelPosition controls their order.
    Item {
        id: layout

        readonly property Item first: systray.settings.labelPosition === "right" ? pinnedDrop : toggle
        readonly property Item second: systray.settings.labelPosition === "right" ? toggle : pinnedDrop
        readonly property int toggleGap: systray.vertical || pinnedDrop.empty ? 0 : 4

        function xOf(item: Item): real {
            if (systray.vertical)
                return Math.round((width - item.width) / 2)
            return item === second ? first.width + toggleGap : 0
        }

        function yOf(item: Item): real {
            if (systray.vertical)
                return item === second ? first.height : 0
            return Math.round((height - item.height) / 2)
        }

        anchors.verticalCenter: systray.vertical ? undefined : parent.verticalCenter
        anchors.horizontalCenter: systray.vertical ? parent.horizontalCenter : undefined
        implicitWidth: systray.vertical ? Math.max(toggle.width, pinnedDrop.width)
            : toggle.width + toggleGap + pinnedDrop.width
        implicitHeight: systray.vertical ? toggle.height + pinnedDrop.height : Math.max(toggle.height, pinnedDrop.height)

        // Opens the popup with the unpinned icons
        Item {
            id: toggle

            readonly property string label: popup.visible ? systray.settings.labelExpanded : systray.settings.labelCollapsed
            readonly property bool showsLabel: label !== ""

            x: layout.xOf(toggle)
            y: layout.yOf(toggle)
            width: implicitWidth
            height: implicitHeight
            implicitWidth: Math.max(systray.settings.iconSize, showsLabel ? labelText.implicitWidth + 8 : 0)
            implicitHeight: Math.max(systray.settings.iconSize, showsLabel ? labelText.implicitHeight : 0) + 8
            Accessible.role: Accessible.Button
            Accessible.name: popup.visible ? ColorSchemes.translate("systray.hideTrayIcons") : ColorSchemes.translate("systray.showTrayIcons")
            Accessible.expanded: popup.visible
            Accessible.onPressAction: systray.togglePopup()

            Rectangle {
                anchors.fill: parent
                visible: toggle.showsLabel && toggleHover.hovered
                radius: 4
                color: systray.settings.hoveredColor
            }

            BarIconHover {
                id: chevronHover
                theme: systray.theme
                baseColor: systray.settings.chevronColor
                hovered: toggleHover.hovered
            }

            Label {
                id: labelText

                anchors.centerIn: parent
                visible: toggle.showsLabel
                text: toggle.label
                textFormat: Text.PlainText
                color: systray.settings.textColor
                font: systray.settings.font
            }

            Text {
                anchors.centerIn: parent
                visible: !toggle.showsLabel
                text: popup.visible ? systray.settings.chevronExpanded : systray.settings.chevronClosed
                rotation: systray.edge === "bottom" ? 180 : systray.edge === "left" ? -90 : systray.edge === "right" ? 90 : 0
                color: chevronHover.color
                font.family: systray.settings.iconFont.family
                font.weight: systray.settings.iconFont.weight
                font.variableAxes: systray.settings.iconFont.variableAxes
                font.pixelSize: systray.settings.iconSize
            }

            HoverHandler {
                id: toggleHover

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                id: toggleTap

                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onTapped: (point, mouseButton) => {
                    if (mouseButton === Qt.LeftButton)
                        systray.togglePopup()
                    else
                        systray.openMenu(toggle.mapToGlobal(point.position))
                }
            }

            BarInfoToolTip {
                bar: systray.bar
                anchorItem: toggle
                hoverRequested: toggleHover.hovered && !toggleTap.pressed && !systray.dragging
                    && !popup.visible && !toggleMenu.visible
                badgeGlyph: "\ue5c3"
                text: ColorSchemes.translate("systray.systemTray")
                detail: ColorSchemes.translate(popup.iconCount === 1 ? "systray.oneTrayIcon" : "systray.trayIcons")
                    .arg(popup.iconCount)
            }
        }

        // Pinned icons and their drop area.
        DropArea {
            id: pinnedDrop

            readonly property bool empty: pinnedRepeater.count === 0
            // Keep an empty drop target available during a drag.
            readonly property int emptySize: systray.dragging ? systray.settings.iconSize + 8 : 0

            x: layout.xOf(pinnedDrop)
            y: layout.yOf(pinnedDrop)
            width: implicitWidth
            height: implicitHeight
            implicitWidth: empty ? emptySize : pinned.implicitWidth
            implicitHeight: empty ? emptySize : pinned.implicitHeight
            keys: [systray.mimeType]
            onDropped: drop => systray.dropIcon(drop, true, systray.pinnedDropIndex(drop.x, drop.y))

            Rectangle {
                anchors.fill: parent
                radius: 4
                visible: pinnedDrop.empty && systray.dragging
                color: Qt.alpha(systray.settings.textColor, pinnedDrop.containsDrag ? 0.16 : 0.08)
            }

            Flow {
                id: pinned

                flow: systray.vertical ? Flow.TopToBottom : Flow.LeftToRight
                spacing: systray.vertical ? 0 : 6

                Repeater {
                    id: pinnedRepeater

                    model: tray.pinnedIcons

                    delegate: TrayButton {
                        dropArea: pinnedDrop
                        opensPopup: true
                    }
                }
            }
        }
    }

    // Opened by a right-click on the button
    Component {
        id: toggleMenu

        Window {
            id: menuWindow

            required property point position
            required property rect area

            // Open at the click, away from the bar edge and within the screen.
            readonly property real wantedX: systray.edge === "right" ? position.x - width : position.x
            readonly property real wantedY: systray.edge === "bottom" ? position.y - height : position.y

            flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            color: "transparent"
            x: systray.clamp(wantedX, area.x, area.x + area.width - width)
            y: systray.clamp(wantedY, area.y, area.y + area.height - height)
            width: menu.width
            height: menu.implicitHeight

            Component.onCompleted: {
                show()
                requestActivate()
                menu.open()
            }

            onActiveChanged: {
                if (!active)
                    close()
            }

            onVisibleChanged: {
                if (!visible)
                    destroy()
            }

            Menu {
                id: menu

                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0
                popupType: Popup.Item
                // Fades in when it opens, in place of the style's growing from a third of its height
                enter: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: systray.settings.menuOpenDuration; easing.type: Easing.OutCubic }
                }
                onClosed: menuWindow.close()
                font: systray.settings.menuFont
                // Active and inactive only, so disabled controls keep the style's dimmed colours
                palette.active.text: systray.settings.menuTextColor
                palette.inactive.text: systray.settings.menuTextColor

                background: Rectangle {
                    implicitWidth: 180
                    radius: systray.settings.menuRadius
                    color: systray.settings.menuColor
                    border.width: (systray.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: systray.theme.colors.cardBorder
                }

                MenuItem {
                    text: ColorSchemes.translate("systray.refreshTray")
                    onTriggered: tray.refresh()
                }
            }
        }
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading
        Component.onCompleted: Qt.callLater(() => (systray.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => systray.openPopup(),
            () => toggleHover.hovered, () => panelHover.hovered, null))

        property real reveal: 0
        readonly property int iconCount: tray.unpinnedIcons.count
        readonly property int columns: systray.showBlocks
            ? Math.max(1, Math.min(3, Math.floor(iconList.width / systray.settings.blockMinWidth))) : 1
        readonly property int rowPitch: systray.showBlocks ? systray.settings.blockHeight + 4 : systray.settings.rowHeight + 2
        readonly property int rowCount: Math.ceil(iconCount / columns)
        readonly property int shownRows: Math.max(1, Math.min(rowCount, systray.settings.maxVisibleRows,
            Math.floor((systray.Screen.desktopAvailableHeight - 112) / rowPitch)))
        readonly property int listHeight: shownRows * rowPitch
        readonly property bool scrollable: rowCount > shownRows

        objectName: "menu"
        title: ColorSchemes.translate("systray.systemTray")
        width: Math.min(systray.settings.popupWidth, systray.Screen.width - 16)
        height: trayContent.implicitHeight + 20
        anchor: toggle
        font: systray.settings.popupFont
        theme: systray.theme
        backdropItem: surface
        // Keep the popup open during a drag or while an icon's app shows its menu.
        pinned: systray.dragging || tray.menuOpen
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: systray.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: systray.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }

            anchors.fill: parent
            radius: (systray.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? systray.settings.popupRadius
            border.width: (systray.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: systray.theme.popup.border
            color: ColorSchemes.popupSurface(systray.settings.popupColor)
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: systray.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: trayContent

                x: 10
                y: 10
                width: parent.width - 20
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 5
                    Layout.rightMargin: 2
                    Layout.topMargin: 2

                    Text {
                        id: panelHeading
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("systray.tray")
                        color: systray.settings.popupTextColor
                        font: systray.settings.popupTitleFont
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        implicitWidth: viewButtons.implicitWidth + 4
                        implicitHeight: viewButtons.implicitHeight + 4
                        radius: height / 2
                        color: systray.settings.popupCardColor

                        RowLayout {
                            id: viewButtons
                            anchors.centerIn: parent
                            spacing: 2

                            ViewButton {
                                text: ColorSchemes.translate("common.list")
                                checked: !systray.showBlocks
                                onClicked: systray.setView(false)
                            }
                            ViewButton {
                                text: ColorSchemes.translate("common.grid")
                                checked: systray.showBlocks
                                onClicked: systray.setView(true)
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: countLabel.implicitWidth + 16
                        implicitHeight: 27
                        radius: height / 2
                        color: Qt.alpha(systray.settings.popupAccent, 0.15)

                        Text {
                            id: countLabel
                            anchors.centerIn: parent
                            text: popup.iconCount.toString()
                            Accessible.name: ColorSchemes.translate("systray.trayIcons").arg(popup.iconCount)
                            color: systray.settings.popupAccent
                            font: systray.settings.popupSmallFont
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: popup.listHeight + 12
                    radius: 18
                    color: systray.settings.popupCardColor

                    DropArea {
                        id: unpinnedDrop
                        anchors.fill: parent
                        anchors.margins: 6
                        keys: [systray.mimeType]
                        onDropped: drop => {
                            const y = drop.y + iconList.contentY - iconList.originY
                            const row = Math.floor(y / popup.rowPitch)
                            const column = systray.showBlocks
                                ? Math.min(popup.columns, Math.floor((drop.x + iconList.cellWidth / 2) / iconList.cellWidth))
                                : Number(y - row * popup.rowPitch >= systray.settings.rowHeight / 2)
                            const index = row * popup.columns + column
                            systray.dropIcon(drop, false, systray.clamp(index, 0, iconList.count))
                        }

                        Timer {
                            interval: 32
                            repeat: true
                            running: unpinnedDrop.containsDrag && popup.scrollable
                            onTriggered: {
                                const y = unpinnedDrop.drag.y
                                const step = y < 22 ? -7 : y > iconList.height - 22 ? 7 : 0
                                if (step) {
                                    iconList.contentY = systray.clamp(iconList.contentY + step, iconList.originY,
                                        iconList.originY + iconList.contentHeight - iconList.height)
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: popup.iconCount === 0
                            text: systray.dragging ? ColorSchemes.translate("systray.dropHere") : ColorSchemes.translate("systray.noHiddenIcons")
                            color: systray.settings.popupTertiaryTextColor
                            font: systray.settings.popupSmallFont
                        }

                        GridView {
                            id: iconList

                            anchors.fill: parent
                            clip: true
                            cellWidth: Math.max(1, Math.floor((width - (popup.scrollable ? 9 : 0)) / popup.columns))
                            cellHeight: popup.rowPitch
                            boundsBehavior: Flickable.StopAtBounds
                            model: tray.unpinnedIcons
                            ScrollBar.vertical: ScrollBar {}

                            delegate: TrayButton {
                                width: iconList.cellWidth - (systray.showBlocks ? 4 : 0)
                                height: systray.showBlocks ? systray.settings.blockHeight : systray.settings.rowHeight
                                listRow: !systray.showBlocks
                                blockTile: systray.showBlocks
                                dropArea: unpinnedDrop
                            }
                        }
                    }
                }
            }
        }
    }
}
