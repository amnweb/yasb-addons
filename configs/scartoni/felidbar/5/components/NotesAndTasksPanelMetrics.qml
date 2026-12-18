import QtQuick

QtObject {
    readonly property int panelWidth: 462
    readonly property int panelHeight: 548
    readonly property int screenInset: 8
    readonly property int margin: 18
    readonly property int gap: 8
    readonly property int headerHeight: 58
    readonly property int titleSize: 28
    readonly property int controlHeight: 46
    readonly property int tabHeight: 36
    readonly property int gridCellHeight: 140
    readonly property int listRowHeight: 58
    readonly property int cardPadding: 12
    readonly property int cardRadius: 16
    readonly property int panelRadius: 24
    readonly property int scrollGutter: 12

    function place(popup, widget) {
        if (popup.pinned || popup.manuallyPositioned)
            return
        const settings = widget.settings
        popup.place(widget, widget.edge, settings.popupGap, "center")
        const screen = widget.Screen
        if (settings.popupRight >= 0)
            popup.x = Math.round(Math.max(screen.virtualX + screenInset,
                screen.virtualX + screen.width - popup.width - Math.max(settings.popupRight, screenInset)))
        if (settings.popupTop >= 0)
            popup.y = Math.round(Math.max(screen.virtualY + screenInset,
                screen.virtualY + Math.min(settings.popupTop, screen.desktopAvailableHeight - popup.height - screenInset)))
    }

    function toggle(popup, widget) {
        popup.hoverPreview?.dismissForClick(popup)
        if (popup.visible) {
            popup.close()
            return
        }
        place(popup, widget)
        popup.open()
    }

    function fitWidth(available: real, requested: real): real {
        return Math.max(1, Math.min(requested, available - 2 * screenInset))
    }

    function fitHeight(available: real, edge: string, barHeight: real, popupGap: real): real {
        const occupied = edge === "top" || edge === "bottom" ? barHeight + popupGap : 0
        return Math.max(1, Math.min(panelHeight, available - occupied - 2 * screenInset))
    }
}
