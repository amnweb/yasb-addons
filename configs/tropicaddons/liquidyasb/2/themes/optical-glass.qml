import QtQuick
import Yasb.Themes

Theme {
    colors {
        text: "#f4f4f4"
        textSecondary: "#dedede"
        textTertiary: "#b4b4b4"
        textDisabled: "#777777"
        textOnAccent: "#191919"
        background: "#1b1b1b"
        backgroundSecondary: Qt.alpha("#0c0c0c", 0.27)
        card: Qt.alpha("#f7f7f7", 0.065)
        cardBorder: Qt.alpha("#eeeeee", 0.13)
        border: Qt.alpha("#ffffff", 0.28)
        divider: Qt.alpha("#f7f7f7", 0.12)
        hover: Qt.alpha("#f7f7f7", 0.10)
        pressed: Qt.alpha("#f7f7f7", 0.13)
        selected: Qt.alpha("#eeeeee", 0.19)
        control: Qt.alpha("#f7f7f7", 0.07)
        controlHover: Qt.alpha("#f7f7f7", 0.13)
        controlPressed: Qt.alpha("#f7f7f7", 0.17)
        controlBorder: Qt.alpha("#f7f7f7", 0.13)
        smoke: Qt.alpha("#101010", 0.26)
        accent: "#eeeeee"
        success: "#9dcaae"
        warning: "#e7ca99"
        critical: "#e9a4a3"
    }
    bar {
        background: Qt.alpha(colors.background, 0.43)
        border: colors.border
        font.family: "Segoe UI"
        font.pixelSize: 13
        font.weight: Font.Medium
        iconFont.family: "Segoe Fluent Icons"
        iconFont.pixelSize: 15
    }
    popup {
        // Let YASB's actual Windows backdrop blur be visible beneath a glass tint with a little blue.
        background: Qt.alpha("#101722", 0.34)
        border: Qt.alpha("#ffffff", 0.26)
        radius: 22
        gap: 9
        openDuration: 255
        closeDuration: 170
        font.family: "Segoe UI"
    }
    menu {
        background: Qt.alpha("#172030", 0.60)
        border: Qt.alpha("#ffffff", 0.24)
        radius: 14
        font.family: "Segoe UI"
        font.pixelSize: 13
    }
}


