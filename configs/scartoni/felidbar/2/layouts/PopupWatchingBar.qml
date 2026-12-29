import QtQuick
import Yasb.Bar as YasbBar
import Yasb.Common
import "../components" as Shared

YasbBar.Bar {
    id: barRoot
    readonly property Shared.WindowToolTip barTip: Shared.WindowToolTip { bar: barRoot }
    readonly property bool openPopupsOnHover: false

    function watchPopup(popup: BackdropPopup, open: var, triggerHovered: var, popupHovered: var,
                        keepOpen: var): PopupHoverPreview {
        return watchCustomPopup(popup, {
            triggerHovered: Qt.binding(triggerHovered),
            popupHovered: Qt.binding(popupHovered),
            popupVisible: Qt.binding(() => popup.visible),
            keepOpen: Qt.binding(() => popup.pinned || (keepOpen?.() ?? false)),
            openPreview: open,
            closePreview: () => popup.close(),
            setPreviewMode: enabled => {
                const flags = popup.window.flags
                popup.window.flags = enabled ? flags | Qt.WindowDoesNotAcceptFocus
                                             : flags & ~Qt.WindowDoesNotAcceptFocus
            }
        })
    }

    function watchCustomPopup(owner: QtObject, options: var): PopupHoverPreview {
        return openPopupsOnHover ? (hoverPreview.createObject(owner, options) as PopupHoverPreview) : null
    }

    Component {
        id: hoverPreview

        PopupHoverPreview {}
    }
}
