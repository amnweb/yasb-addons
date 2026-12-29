import QtQuick
import QtQuick.Layouts
import "../../themes/ColorSchemes"

Text {
    id: message
    required property QtObject store

    Layout.fillWidth: true
    visible: message.store.error !== "" || message.store.status !== ""
    text: message.store.error ? message.store.error + "\n" + ColorSchemes.translate("storage.retry")
        : message.store.status
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    activeFocusOnTab: message.store.error !== ""
    Accessible.name: text
    Accessible.role: message.store.error ? Accessible.Button : Accessible.StaticText
    Accessible.onPressAction: message.store.retry()
    Keys.onReturnPressed: message.store.retry()
    Keys.onSpacePressed: message.store.retry()
    TapHandler { enabled: message.store.error !== ""; onTapped: message.store.retry() }
}
