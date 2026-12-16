import QtQuick
import Yasb.Widgets

// YASB's Systray at Catelier's second level. Each tray icon has its app's own tooltip. A hairline in the gap to its
// right sets the tray apart from the controls beside it, drawn outside the widget so the pill's spacing stays the same
Systray {
    id: systray

    settings {
        textColor: theme.colors.textSecondary
    }

    Rectangle {
        readonly property var purr: systray.bar.theme["purrlescence"] ?? null // qmllint disable missing-property
        // The tray's last icon sits inside its box: YASB pads it by 4 px, and the chevron glyph leaves about 2 px more.
        // The next widget's icon starts at its edge, so the line goes halfway across the gap that shows
        readonly property int trayInset: 6

        visible: systray.width > 0
        x: systray.width + Math.round(((purr?.widgetSpacing ?? 12) - trayInset) / 2)
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: Math.round(systray.height * 0.45)
        color: Qt.alpha(purr?.palette?.overlay0 ?? systray.bar.theme.colors.divider, 0.35)
    }
}
