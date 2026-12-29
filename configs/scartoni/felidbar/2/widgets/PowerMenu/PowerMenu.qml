pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"

Item {
    id: powerMenu

    component Settings: QtObject {
        required property Theme theme

        property string icon: "\uf8c7"
        property int iconSize: theme.bar.iconFont.pixelSize
        property color textColor: theme.colors.critical
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Layouts.TopBarServices services: bar as Layouts.TopBarServices
    readonly property bool panelOpen: services?.powerPanel?.opened ?? false
    readonly property bool triggerHighlighted: powerButton.containsMouse || panelOpen
    readonly property Settings settings: Settings {
        theme: powerMenu.theme
    }

    implicitWidth: Math.max(34, settings.iconSize)
    implicitHeight: settings.iconSize
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("power.powerMenu")
    Accessible.expanded: panelOpen
    Accessible.onPressAction: open(true)
    Keys.onReturnPressed: open(true)
    Keys.onEnterPressed: open(true)
    Keys.onSpacePressed: open(true)

    function open(keyboard: bool) {
        services?.togglePowerMenu(powerMenu, keyboard)
    }

    PowerSession {
        id: power
    }

    BarEndBackground {
        bar: powerMenu.bar
        tone: powerMenu.settings.textColor
        highlighted: powerMenu.triggerHighlighted
    }

    Text {
        id: powerIcon

        anchors.centerIn: parent
        text: powerMenu.settings.icon
        color: powerMenu.triggerHighlighted
            ? ((powerMenu.theme as Themes.FelidbarTheme)?.contrastingText(powerMenu.settings.textColor)
                ?? powerMenu.theme.colors.textOnAccent)
            : powerMenu.settings.textColor
        font.family: powerMenu.settings.iconFont.family
        font.weight: powerMenu.settings.iconFont.weight
        font.variableAxes: powerMenu.settings.iconFont.variableAxes
        font.pixelSize: powerMenu.settings.iconSize

        Behavior on color { ColorAnimation { duration: 125 } }
    }

    MouseArea {
        id: powerButton
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: powerMenu.open(false)
    }

    BarInfoToolTip {
        bar: powerMenu.bar
        anchorItem: powerIcon
        hoverRequested: powerButton.containsMouse && !powerButton.pressed && !powerMenu.panelOpen
        tonalDetail: true
        onAboutToShow: power.refresh()
        text: ColorSchemes.translate("power.powerMenu")
        detail: powerMenu.services?.powerUptimeText(power.uptime) ?? ""
    }
}
