import QtQuick
import "LiquidStrings.js" as Strings

// What the wheel set, in the place of the sign it was turned over, for a moment. It takes no room, so nothing moves.
Text {
    id: figure
    required property var theme
    // Only the number, where there is no room for the sign
    property bool bare: false
    property int level: 0
    property bool shown: false
    function tell(value) { level = Math.max(0, Math.min(100, Math.round(value))); shown = true; gone.restart() }
    visible: shown
    text: bare ? level : Strings.tr("%1%").arg(level)
    color: theme.colors.text
    font.family: theme.popup.font.family
    font.pixelSize: 11
    font.weight: Font.DemiBold
    font.features: ({ "tnum": 1 })
    Accessible.ignored: true
    Timer { id: gone; interval: 1200; onTriggered: figure.shown = false }
}
