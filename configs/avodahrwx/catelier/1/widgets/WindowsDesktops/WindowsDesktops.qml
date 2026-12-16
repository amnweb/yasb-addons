import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's virtual desktops, for the window manager pill on a PC without komorebi or GlazeWM. Styled like the workspace
// buttons: the current desktop on an accent tint, spacing from the theme's density
WindowsDesktops {
    id: desktops

    settings {
        textColor: theme.colors.text
        activeBackground: Qt.alpha(theme.colors.accent, 0.3)
        hoverColor: theme.colors.hover
        emptyOpacity: 0.55
        spacing: theme["purrlescence"]?.workspaceSpacing ?? 4 // qmllint disable missing-property
        buttonPadding: theme["purrlescence"]?.workspacePaddingX ?? 8 // qmllint disable missing-property
    }

    CatelierTooltip {
        bar: desktops.bar
        text: qsTr("Virtual desktops")
    }
}
