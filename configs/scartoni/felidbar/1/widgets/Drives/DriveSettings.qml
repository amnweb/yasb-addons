import QtQuick
import "../../themes" as Themes
import Yasb.Themes

QtObject {
    component Icons: QtObject {
        property string drive: "\ue1db"
        property string warning: "\uf083"
        property string critical: "\uf8b6"
        property string healthy: "\uf0be"
    }

    required property Theme theme

    // The volume on the bar, by its letter.
    property string barVolume: "C"
    property int updateInterval: 60000
    property int popupInterval: 5000
    // An empty URL disables the sensor requests.
    property string lhmUrl: "http://localhost:8085/data.json"
    // NVMe drives use their own temperature limits when they report them.
    property real nvmeWarnTemp: 70
    property real nvmeCritTemp: 80
    property real ssdWarnTemp: 60
    property real ssdCritTemp: 70
    property real hddWarnTemp: 50
    property real hddCritTemp: 55
    property real lifeWarn: 20
    property real lifeCrit: 10
    property real spareMargin: 10
    property real usedWarn: 90
    property real usedCrit: 95
    property color textColor: theme.colors.accent
    property color warningColor: theme.colors.warning
    property color criticalColor: theme.colors.critical
    property color usageColor: theme.colors.accent
    property color trackColor: theme.colors.divider
    property font font
    property font iconFont
    iconFont.family: theme.bar.iconFont.family
    iconFont.weight: theme.bar.iconFont.weight
    iconFont.variableAxes: theme.bar.iconFont.variableAxes
    property int iconSize: theme.bar.iconFont.pixelSize
    readonly property Icons icons: Icons {}
    property real itemRadius: 12
    property real cardRadius: 20
    property int rowSpacing: 8
    property int popupPadding: 14
    property int popupWidth: 410
    property color popupColor: theme.popup.background
    property color popupBorderColor: theme.popup.border
    property color popupTextColor: theme.colors.text
    property color popupSecondaryTextColor: theme.colors.textSecondary
    property color popupDividerColor: theme.colors.divider
    property color popupHoverColor: theme.colors.controlHover
    property color cardColor: theme.colors.card
    property real popupRadius: (theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 26
    property real popupGap: theme.popup.gap
    property int popupOpenDuration: theme.popup.openDuration
    property int popupCloseDuration: theme.popup.closeDuration
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 13
    property font popupStrongFont
    popupStrongFont.family: theme.popup.font.family
    popupStrongFont.pixelSize: 13
    popupStrongFont.weight: 600
    property font popupSmallFont
    popupSmallFont.family: theme.popup.font.family
    popupSmallFont.pixelSize: 12
    property font popupTitleFont
    popupTitleFont.family: theme.popup.font.family
    popupTitleFont.pixelSize: 21
    popupTitleFont.weight: 600
    property font popupIconFont
    popupIconFont.family: theme.popup.iconFont.family
    popupIconFont.weight: theme.popup.iconFont.weight
    popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
}
