import QtQuick
import QtQuick.Controls
import Yasb.Themes
import "../themes" as Themes
import "../themes/ColorSchemes"

ToolTip {
    id: tip

    required property Theme theme
    required property bool requested
    readonly property Themes.FelidbarTheme appearance: theme as Themes.FelidbarTheme

    // Keep Qt's placement and use the declaring control's own window, including settings.
    visible: requested && parent?.visible && !!parent.Window.window?.visible
    font: theme.popup.font
    horizontalPadding: 9
    verticalPadding: 6
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0

    contentItem: Text {
        text: tip.text
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font: tip.font
        color: tip.theme.colors.text
    }
    background: Rectangle {
        radius: Math.min(width / 2, height / 2, tip.appearance?.popupCornerRadius ?? tip.theme.popup.radius)
        color: ColorSchemes.popupSurface(tip.theme.popup.background)
        border.width: tip.appearance?.popupOutline ? 1 : 0
        border.color: ColorSchemes.popupSurface(tip.theme.popup.border)
    }
}
