import QtQuick
import Yasb.Common

QtObject {
    id: preview

    required property bool triggerHovered
    required property bool popupHovered
    required property bool popupVisible
    required property var openPreview
    required property var closePreview
    property var setPreviewMode: null
    property bool keepOpen: false
    property int linger: 250
    property bool openedByHover: false

    readonly property bool shouldClose: openedByHover && popupVisible
        && !keepOpen && !triggerHovered && !popupHovered

    function dismissForClick(popup: BackdropPopup) {
        if (openedByHover && popup.visible)
            popup.hide()
    }

    onOpenedByHoverChanged: setPreviewMode?.(openedByHover)
    onPopupVisibleChanged: {
        if (!popupVisible)
            openedByHover = false
    }
    onShouldCloseChanged: {
        if (shouldClose)
            closeDelay.restart()
        else
            closeDelay.stop()
    }

    onTriggerHoveredChanged: {
        if (triggerHovered && !popupVisible)
            openDelay.restart()
        else
            openDelay.stop()
    }

    property Timer openingTimer: Timer {
        id: openDelay
        interval: 150
        onTriggered: {
            if (!preview.triggerHovered || preview.popupVisible)
                return
            preview.openedByHover = true
            preview.openPreview()
            if (!preview.popupVisible)
                preview.openedByHover = false
        }
    }

    property Timer closingTimer: Timer {
        id: closeDelay
        interval: preview.linger
        onTriggered: preview.closePreview()
    }
}
