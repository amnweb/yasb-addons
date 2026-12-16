import QtQuick
import Yasb.Widgets

// YASB's NetworkTraffic at Catelier's third level. Its graph and tab colors were fixed; here they come from the
// flavor (sky down, mauve up, green for the internet) and the theme's cards. It has its own tooltip.
NetworkTraffic {
    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textTertiary
        downColor: theme["purrlescence"]?.palette?.sky ?? theme.colors.accent // qmllint disable missing-property
        upColor: theme["purrlescence"]?.palette?.mauve ?? theme.colors.accent // qmllint disable missing-property
        internetColor: theme["purrlescence"]?.palette?.green ?? theme.colors.success // qmllint disable missing-property
        tabColor: theme.colors.card
        tabBorderColor: theme.colors.cardBorder
        detailColor: theme.colors.card
        detailBorderColor: theme.colors.cardBorder
    }
}
