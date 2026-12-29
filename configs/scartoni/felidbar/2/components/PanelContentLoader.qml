import QtQuick

Loader {
    id: content

    required property bool panelVisible
    property bool retain: false
    active: false

    // Keep the view through the exit animation and quick reopenings.
    readonly property Timer unload: Timer {
        interval: 10000
        running: content.active && !content.panelVisible && !content.retain
        onTriggered: content.active = false
    }
}
