pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../themes/ColorSchemes"
import "../../components"
import "ForecastMath.js" as ForecastMath

Item {
    id: weather

    component PopupIcons: QtObject {
        property string refresh
    }

    component Settings: QtObject {
        required property Theme theme

        // Widgets with the same id show the same saved place; give a widget its own id for another place
        property string locationId: "weather"
        // metric or imperial
        property string units: ColorSchemes.options.weatherUnits
        // Days in the popup, 1 to 14
        property int forecastDays: 7
        // How often the forecast is fetched, in milliseconds, from 60000 to 86400000
        property int updateInterval: 3600000
        // Whether temperatures are rounded to whole degrees
        property bool hideDecimal: true
        // 24h or 12h
        property string timeFormat: "24h"
        // Label placeholders: {temp}, {feelslike}, {min_temp}, {max_temp}, {humidity}, {pressure}, {precipitation},
        // {precipitation_probability}, {rain_chance}, {snow_chance}, {wind}, {wind_dir}, {cloud}, {uv}, {location},
        // {condition_text}, {is_day}, {sunrise} and {sunset}; empty shows only the picture
        property string label: "{temp}"
        property string alternateLabel: ColorSchemes.translate("weather.alternateLabel")
        property string noLocationLabel: ColorSchemes.translate("weather.setLocation")
        // The place, the sky and today's temperatures when the pointer rests on the widget
        property bool tooltip: true
        // The picture, or glyph, in front of the label
        property bool showIcon: true
        property int iconSize: theme.bar.iconFont.pixelSize
        // Pictures by condition in place of YASB's own SVGs, such as ({ sunnyDay: "sun.png", default: "sky.svg" });
        // a condition left out keeps YASB's. The conditions: sunnyDay, clearNight, cloudyDay, cloudyNight, foggyDay,
        // foggyNight, drizzleDay, drizzleNight, rainyDay, rainyNight, snowyDay, snowyNight, thunderstormDay,
        // thunderstormNight and default
        property var pictures: ({})
        property var glyphs: ({
            sunnyDay: "\ue518", clearNight: "\ue51c",
            cloudyDay: "\uf172", cloudyNight: "\uf174",
            foggyDay: "\ue818", foggyNight: "\ue818",
            drizzleDay: "\uf176", drizzleNight: "\uf176",
            rainyDay: "\uf176", rainyNight: "\uf176",
            snowyDay: "\ue2cd", snowyNight: "\ue2cd",
            thunderstormDay: "\uebdb", thunderstormNight: "\uebdb",
            default: "\uf15c"
        })
        // Hotkey that opens the popup, such as "alt+shift+w"
        property string hotkey: ""
        property int popupWidth: 360
        readonly property int panelInset: 12
        // Left/right align to the widget; center aligns to the bar.
        property string popupAlignment: "center"
        property bool showHourly: true
        // The narrowest an hour gets; the hours share out the rest of the width
        property int hourWidth: 54
        property int maxListHeight: 390
        // The days' temperature bars run from cold to warm across the week's coldest and warmest; the hourly graph is cold
        property color coldColor: theme.colors.accent
        property color warmColor: theme.colors.warning
        // Chances of rain and snow
        property color rainColor: theme.colors.accent
        property color errorColor: theme.colors.critical
        property color textColor: theme.colors.accent
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The mark of the temperature now on today's bar
        property color markerColor: theme.popup.background
        property color popupColor: theme.popup.background
        property color currentWeatherColor: (theme as Themes.FelidbarTheme)?.weatherAccent ?? theme.colors.accent
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property real popupRadius: 28
        property real popupGap: theme.popup.gap
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        readonly property PopupIcons popupIcons: PopupIcons {
            refresh: "\ue5d5"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        // The right-click menu of the place search: the theme's, unless set here
        property int menuWidth: 200
        property color menuColor: theme.menu.background
        property color menuTextColor: theme.colors.text
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
        property color popupCardColor: Qt.tint(popupColor, Qt.alpha(theme.colors.accent, 0.10))
        property color popupTonalColor: Qt.tint(popupColor, Qt.alpha(theme.colors.accent, 0.20))
        property color accentColor: theme.colors.accent
        property color onAccentColor: theme.colors.textOnAccent
        property color moistureColor: theme.colors.success
        property color heatColor: theme.colors.critical
        property color popupDividerColor: theme.colors.divider
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 27
        popupTitleFont.weight: Font.Bold
        // The temperature now at the top; the sky, each day's name and temperatures and each hour's value; each
        // reading's value; each hour's time, and the hour now
        property font temperatureFont
        temperatureFont.family: theme.popup.font.family
        temperatureFont.pixelSize: 58
        temperatureFont.weight: Font.DemiBold
        property font forecastFont
        forecastFont.family: theme.popup.font.family
        forecastFont.pixelSize: 14
        property font readingFont
        readingFont.family: theme.popup.font.family
        readingFont.pixelSize: 20
        readingFont.weight: Font.DemiBold
        property font hourFont
        hourFont.family: theme.popup.font.family
        hourFont.pixelSize: 12
        property font nowFont
        nowFont.family: theme.popup.font.family
        nowFont.pixelSize: 12
        nowFont.weight: 600
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: weather.theme
    }

    property bool showAlternate: false

    readonly property string edge: bar.edge
    // YASB's own picture for each condition, where settings.pictures has none
    readonly property var builtinPictures: ({
        sunnyDay: Qt.resolvedUrl("icons/sunny-day.svg"),
        clearNight: Qt.resolvedUrl("icons/clear-night.svg"),
        cloudyDay: Qt.resolvedUrl("icons/cloudy-day.svg"),
        cloudyNight: Qt.resolvedUrl("icons/cloudy-night.svg"),
        foggyDay: Qt.resolvedUrl("icons/foggy.svg"),
        foggyNight: Qt.resolvedUrl("icons/foggy.svg"),
        drizzleDay: Qt.resolvedUrl("icons/drizzle.svg"),
        drizzleNight: Qt.resolvedUrl("icons/drizzle.svg"),
        rainyDay: Qt.resolvedUrl("icons/rainy-day.svg"),
        rainyNight: Qt.resolvedUrl("icons/rainy-night.svg"),
        snowyDay: Qt.resolvedUrl("icons/snowy.svg"),
        snowyNight: Qt.resolvedUrl("icons/snowy.svg"),
        thunderstormDay: Qt.resolvedUrl("icons/thunderstorm.svg"),
        thunderstormNight: Qt.resolvedUrl("icons/thunderstorm.svg"),
        default: Qt.resolvedUrl("icons/sunny-day.svg")
    })

    readonly property var values: forecast.values
    readonly property var allHours: [].concat(...forecast.hours)
    readonly property int currentHourIndex: {
        const hourKey = (forecast.current.time ?? "").slice(0, 13)
        return allHours.findIndex(hour => hour.time.slice(0, 13) === hourKey)
    }
    readonly property var upcomingHours: currentHourIndex >= 0
        ? allHours.slice(currentHourIndex, currentHourIndex + 48) : forecast.upcoming
    readonly property var currentHour: upcomingHours[0] ?? ({})
    readonly property string glyph: settings.glyphs[forecast.condition] ?? settings.glyphs["default"] ?? ""
    readonly property string text: forecast.hasLocation ? format(showAlternate ? settings.alternateLabel : settings.label) : settings.noLocationLabel
    // When the forecast was fetched: the time today, the day and time before
    readonly property string updated: {
        const at = forecast.updated
        if (!(at instanceof Date) || isNaN(at))
            return ""
        const time = Qt.formatTime(at, settings.timeFormat === "12h" ? "h:mm AP" : "HH:mm")
        return at.toDateString() === new Date().toDateString() ? time
            : `${ColorSchemes.locale.dayName(at.getDay(), Locale.ShortFormat)} ${time}`
    }

    function format(template: string): string {
        return template.replace(/\{(\w+)\}/g, (match, key) => weather.values[key] ?? match)
    }

    function conditionName(condition = forecast.condition): string {
        return ({
            sunnyDay: ColorSchemes.translate("weather.sunny"), clearNight: ColorSchemes.translate("weather.clear"),
            cloudyDay: ColorSchemes.translate("weather.cloudy"), cloudyNight: ColorSchemes.translate("weather.cloudy"),
            foggyDay: ColorSchemes.translate("weather.fog"), foggyNight: ColorSchemes.translate("weather.fog"),
            drizzleDay: ColorSchemes.translate("weather.drizzle"), drizzleNight: ColorSchemes.translate("weather.drizzle"),
            rainyDay: ColorSchemes.translate("weather.rainShowers"), rainyNight: ColorSchemes.translate("weather.rainShowers"),
            snowyDay: ColorSchemes.translate("weather.snow"), snowyNight: ColorSchemes.translate("weather.snow"),
            thunderstormDay: ColorSchemes.translate("weather.thunderstorm"), thunderstormNight: ColorSchemes.translate("weather.thunderstorm")
        })[condition] ?? (condition === forecast.condition ? weather.values.condition_text : "")
    }

    function conditionDescription(data: var): string {
        const key = ({
            0: "clear", 1: "mostlyClear", 2: "partlyCloudy", 3: "overcast", 45: "fog", 48: "rimeFog",
            51: "lightDrizzle", 53: "drizzle", 55: "heavyDrizzle", 56: "freezingDrizzle", 57: "freezingDrizzle",
            61: "lightRain", 63: "rain", 65: "heavyRain", 66: "freezingRain", 67: "freezingRain",
            71: "lightSnow", 73: "snow", 75: "heavySnow", 77: "snowGrains",
            80: "rainShowers", 81: "rainShowers", 82: "heavyRainShowers", 85: "snowShowers", 86: "snowShowers",
            95: "thunderstorm", 96: "thunderstormWithHail", 99: "thunderstormWithHail"
        })[data?.weatherCode]
        return key ? ColorSchemes.translate("weather." + key) : data?.text || conditionName(data?.condition)
    }

    // A chance of rain or snow, empty when Open-Meteo has none
    function chance(value: var): string {
        return Number.isFinite(value) ? `${Math.round(value)}%` : ""
    }

    // A temperature in whole degrees, for the hours and days: 12°
    function whole(value: var): string {
        return Number.isFinite(value) ? `${Math.round(value)}°` : "--"
    }

    function measure(value: var, unit: string, decimals: int): string {
        if (!Number.isFinite(value))
            return "—"
        const rounded = Number(value.toFixed(decimals))
        const number = rounded.toLocaleString(ColorSchemes.locale, "f", Number.isInteger(rounded) ? 0 : decimals)
        return unit === "%" ? number + "%" : unit === "" ? number : `${number} ${unit}`
    }

    function direction(value: var): string {
        const keys = [
            "weather.compassN", "weather.compassNNE", "weather.compassNE", "weather.compassENE",
            "weather.compassE", "weather.compassESE", "weather.compassSE", "weather.compassSSE",
            "weather.compassS", "weather.compassSSW", "weather.compassSW", "weather.compassWSW",
            "weather.compassW", "weather.compassWNW", "weather.compassNW", "weather.compassNNW"
        ]
        return Number.isFinite(value) ? ColorSchemes.translate(keys[(Math.round(value / 22.5) + 16) % 16]) : ""
    }

    function uvLevel(value: var): string {
        if (!Number.isFinite(value))
            return ""
        return value < 3 ? ColorSchemes.translate("weather.low") : value < 6 ? ColorSchemes.translate("weather.uvModerate") : value < 8 ? ColorSchemes.translate("weather.high")
            : value < 11 ? ColorSchemes.translate("weather.veryHigh") : ColorSchemes.translate("weather.extreme")
    }

    function duration(seconds: var): string {
        if (!Number.isFinite(seconds))
            return "—"
        const minutes = Math.round(seconds / 60)
        return ColorSchemes.translate("format.hoursMinutes").arg(Math.floor(minutes / 60)).arg(minutes % 60)
    }

    function pressureTrend(): string {
        const now = currentHour.pressure
        const previous = allHours[currentHourIndex - 3]?.pressure
        if (!Number.isFinite(now) || !Number.isFinite(previous))
            return ColorSchemes.translate("weather.atSeaLevel")
        const delta = now - previous
        if (Math.abs(delta) < 0.5)
            return ColorSchemes.translate("weather.steadyOverTheLast3H")
        return ColorSchemes.translate("weather.in3H").arg(delta > 0 ? "+" : "−")
            .arg(measure(Math.abs(delta), forecast.unitLabels.pressure ?? "hPa", 1))
    }

    function visibilityDistance(): string {
        const distance = currentHour.visibility
        const feet = forecast.unitLabels.visibility === "ft"
        return measure(Number.isFinite(distance) ? distance / (feet ? 5280 : 1000) : null, feet ? "mi" : "km", 1)
    }

    function picture(condition: string): url {
        return settings.pictures[condition] ?? builtinPictures[condition] ?? settings.pictures["default"]
            ?? builtinPictures["default"]
    }

    function dayName(index: int, weekday: int, format: int): string {
        return index === 0 ? ColorSchemes.translate("common.today") : ColorSchemes.locale.dayName(weekday, format)
    }

    // A colour from coldColor at 0 to warmColor at 1, through the hues between them
    function warmth(position: real): color {
        return Qt.tint(settings.coldColor, Qt.alpha(settings.warmColor, position))
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const center = bar.mapToGlobal(bar.width / 2, bar.height / 2)
        const alignment = bar.vertical ? "center" : settings.popupAlignment
        const alignToWidget = alignment === "left" || alignment === "right"
        // Only centered popups use the center of the bar instead of the widget.
        popup.horizontalOffset = bar.vertical || alignToWidget ? 0 : center.x - start.x - width / 2
        popup.verticalOffset = bar.vertical ? center.y - start.y - height / 2 : 0
        popup.place(weather, edge, settings.popupGap, alignment)
    }

    function togglePopup() {
        popup.hoverPreview?.dismissForClick(popup)
        if (popup.visible) {
            popup.close()
            return
        }
        openPopup()
    }

    function openPopup(preview = false) {
        popup.day = 0
        popup.choosing = false
        hourlyFlick.contentX = 0
        forecastScroll.contentY = 0
        placePopup()
        // BackdropPopup.open() requests focus, which passive previews cannot accept.
        if (preview) {
            popup.window.show()
            popup.enter.restart()
        } else {
            popup.open()
        }
        if (popup.picking)
            chooseLocation(false)
    }

    function chooseLocation(activate = true) {
        if (activate) {
            popup.hoverPreview?.dismissForClick(popup)
            if (!popup.visible) {
                placePopup()
                popup.open()
            }
        }
        popup.choosing = true
        field.text = ""
        Qt.callLater(() => field.forceActiveFocus())
    }

    function pick(place: var) {
        forecast.setLocation(place)
        popup.choosing = false
        popup.day = 0
        forecastScroll.contentY = 0
    }

    implicitWidth: row.implicitWidth
    implicitHeight: bar.vertical ? row.height + verticalTemp.implicitHeight : row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: !forecast.hasLocation ? ColorSchemes.translate("weather.weatherNoLocationSet")
        : forecast.ready ? ColorSchemes.translate("weather.conditionsLabel").arg(values.location).arg(values.temp).arg(conditionName())
        : ColorSchemes.translate("weather.locationLabel").arg(values.location)
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    WeatherForecast {
        id: forecast

        locationId: weather.settings.locationId
        units: weather.settings.units
        forecastDays: weather.settings.forecastDays
        updateInterval: weather.settings.updateInterval
        hideDecimal: weather.settings.hideDecimal
        timeFormat: weather.settings.timeFormat
    }

    AirQualityReader {
        id: airQuality
        settings: weather.settings
        key: forecast.hasLocation ? `${forecast.location.latitude},${forecast.location.longitude}` : ""
        readonly property Item card: detailSection.item?.airCard ?? null
        readonly property real cardTop: detailSection.y + (card?.y ?? 0)
        shown: popup.visible && !popup.picking && forecast.ready && card !== null
            && cardTop < forecastScroll.contentY + forecastScroll.height
            && cardTop + card.height > forecastScroll.contentY
    }

    Hotkey {
        keys: weather.settings.hotkey
        onActivated: weather.togglePopup()
    }

    Connections {
        target: weather.Window.window

        function onVisibleChanged() {
            if (!weather.Window.window?.visible)
                popup.hide()
        }

        function onXChanged() {
            if (popup.visible)
                weather.placePopup()
        }

        function onYChanged() {
            if (popup.visible)
                weather.placePopup()
        }
    }

    // Keep the popup anchored when its height changes
    Connections {
        target: popup

        function onHeightChanged() {
            if (popup.visible)
                weather.placePopup()
        }
    }

    // An item of the place search context menu.
    component FieldMenuItem: MenuItem {
        id: action

        implicitHeight: 34
        leftPadding: 12
        rightPadding: 12
        contentItem: PopupText {
            text: action.text
            muted: !action.enabled
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 10
            color: action.highlighted ? weather.settings.popupTonalColor : "transparent"
        }
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: weather.settings.iconFont.family
        font.weight: weather.settings.iconFont.weight
        font.variableAxes: weather.settings.iconFont.variableAxes
    }

    component Picture: Image {
        property string condition

        source: weather.picture(condition)
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
    }

    component ConditionIcon: Item {
        id: conditionIcon

        required property string condition
        readonly property string symbol: weather.settings.glyphs[condition] ?? weather.settings.glyphs["default"] ?? ""
        readonly property bool usePicture: Boolean(weather.settings.pictures[condition]) || symbol === ""

        Picture {
            anchors.fill: parent
            condition: conditionIcon.condition
            visible: conditionIcon.usePicture
            source: conditionIcon.usePicture ? weather.picture(condition) : ""
        }
        Glyph {
            anchors.fill: parent
            visible: !conditionIcon.usePicture
            text: conditionIcon.symbol
            font.pixelSize: Math.max(1, Math.min(width, height))
            color: conditionIcon.condition === "sunnyDay" ? weather.settings.warmColor : weather.settings.currentWeatherColor
        }
    }

    // A chance of rain or snow behind a drop
    component Chance: Row {
        id: chanceRow

        property var value

        spacing: 2
        visible: Number.isFinite(value)

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            width: 9
            height: 9
            text: "\ue798"
            font.pixelSize: 9
            color: weather.settings.rainColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: weather.chance(chanceRow.value)
            color: weather.settings.rainColor
            font: weather.settings.popupSmallFont
        }
    }

    // Text in the popup: plain, in its ink or muted colour, cut short with an ellipsis
    component PopupText: Text {
        property bool muted: false

        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: muted ? weather.settings.popupTertiaryTextColor : weather.settings.popupTextColor
        font: weather.settings.popupFont
    }

    component Card: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: weather.settings.panelInset
        Layout.rightMargin: weather.settings.panelInset
        radius: 20
        color: weather.settings.popupCardColor
    }

    Connections {
        target: weather.bar

        function onWidthChanged() { if (popup.visible) weather.placePopup() }
        function onHeightChanged() { if (popup.visible) weather.placePopup() }
    }

    component ActionButton: Button {
        id: action
        property bool emphasized: false

        implicitHeight: 36
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0
        font: weather.settings.popupFont
        HoverHandler { cursorShape: Qt.PointingHandCursor }

        contentItem: PopupText {
            text: action.text
            color: !action.enabled ? weather.settings.popupTertiaryTextColor
                : action.emphasized ? weather.settings.onAccentColor : weather.settings.popupTextColor
            font: action.font
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
        }
        background: Rectangle {
            radius: action.down ? 10 : height / 2
            color: !action.enabled ? weather.settings.popupCardColor : action.emphasized ? weather.settings.accentColor
                : action.down ? weather.theme.colors.controlPressed
                : action.hovered ? weather.theme.colors.controlHover : weather.settings.popupTonalColor
            border.width: action.visualFocus ? 2 : 0
            border.color: action.emphasized ? weather.settings.onAccentColor : weather.settings.accentColor
            Behavior on radius { NumberAnimation { duration: 140 } }
        }
    }

    component AirCard: Card {

        implicitHeight: qualityBody.implicitHeight + 24
        color: Qt.tint(weather.settings.popupColor, Qt.alpha(airQuality.tone, 0.12))

        ColumnLayout {
            id: qualityBody
            anchors.fill: parent
            anchors.margins: 12
            spacing: 5

            RowLayout {
                Text {
                    text: "\uea35"
                    font.family: weather.settings.popupIconFont.family
                    font.pixelSize: 20
                    color: airQuality.tone
                    Accessible.ignored: true
                }
                PopupText {
                    text: ColorSchemes.translate("weather.airQuality")
                    font: weather.settings.forecastFont
                }
            }
            PopupText {
                Layout.fillWidth: true
                text: ColorSchemes.translate(airQuality.brazilian ? "weather.iqarTitle" : "weather.usAqiTitle")
                font: weather.settings.forecastFont
            }
            Chip {
                visible: airQuality.index !== null
                text: (airQuality.brazilian && airQuality.index > 400 ? ">400"
                    : weather.measure(airQuality.index, "", 0)) + " · " + airQuality.level
            }
            PopupText {
                Layout.fillWidth: true
                visible: airQuality.index === null
                text: ColorSchemes.translate(airQuality.request ? "weather.loadingIndex" : "weather.airQualityUnavailable")
                wrapMode: Text.Wrap
            }
            PopupText {
                Layout.fillWidth: true
                visible: airQuality.index !== null
                text: {
                    if (airQuality.index === null)
                        return ""
                    const reading = airQuality.current
                    const civil = new Date(reading.sampledAt + reading.offset * 1000).toISOString()
                    const reference = airQuality.brazilian ? reading.brazil.date : civil.slice(0, 10)
                    const dateFormat = ColorSchemes.locale.dateFormat(Locale.ShortFormat)
                    const date = ColorSchemes.locale.toString(new Date(reference + "T12:00:00"), dateFormat)
                    const fetched = new Date(reading.receivedAt)
                    const localFormat = weather.settings.timeFormat === "12h" ? "h:mm AP" : "HH:mm"
                    return (airQuality.brazilian ? ColorSchemes.translate("weather.airDay").arg(date)
                        : ColorSchemes.translate("weather.airReading").arg(date).arg(civil.slice(11, 16)))
                        + " · " + ColorSchemes.translate("weather.airRetrieved").arg(ColorSchemes.locale.toString(fetched, dateFormat))
                            .arg(Qt.formatTime(fetched, localFormat))
                }
                wrapMode: Text.Wrap
                font: weather.settings.popupSmallFont
                color: weather.settings.popupSecondaryTextColor
            }
            PopupText {
                Layout.fillWidth: true
                visible: airQuality.brazilian && airQuality.index !== null
                text: visible ? ColorSchemes.translate("weather.iqarDominant").arg(
                    airQuality.current.brazil.dominant.map(key => ColorSchemes.translate("weather.iqar_" + key)).join(", ")) : ""
                wrapMode: Text.Wrap
                font: weather.settings.popupSmallFont
                color: weather.settings.popupSecondaryTextColor
            }
            PopupText {
                Layout.fillWidth: true
                visible: airQuality.usable && (Number.isFinite(airQuality.current?.pm25) || Number.isFinite(airQuality.current?.pm10))
                text: ColorSchemes.translate("weather.pm25").arg(weather.measure(airQuality.current?.pm25, "µg/m³", 1))
                    + " · " + ColorSchemes.translate("weather.pm10").arg(weather.measure(airQuality.current?.pm10, "µg/m³", 1))
                wrapMode: Text.Wrap
                font: weather.settings.popupSmallFont
                color: weather.settings.popupSecondaryTextColor
            }
            PopupText {
                Layout.fillWidth: true
                text: "Open-Meteo (CAMS)" + (airQuality.index !== null && (airQuality.stale || airQuality.failed)
                    ? " · " + ColorSchemes.translate("weather.airCached") : "")
                wrapMode: Text.Wrap
                font: weather.settings.popupSmallFont
                color: weather.settings.popupSecondaryTextColor
            }
        }
    }

    component SectionTitle: PopupText {
        Layout.fillWidth: true
        Layout.leftMargin: weather.settings.panelInset + 2
        Layout.rightMargin: weather.settings.panelInset
        Layout.topMargin: 3
        font.family: weather.settings.forecastFont.family
        font.pixelSize: weather.settings.forecastFont.pixelSize
        color: weather.settings.popupTextColor
        font.weight: Font.DemiBold
    }

    component Chip: Rectangle {
        property alias text: chipText.text
        implicitWidth: chipText.implicitWidth + 18
        implicitHeight: 30
        radius: height / 2
        color: weather.settings.popupTonalColor
        PopupText {
            id: chipText
            anchors.centerIn: parent
            font: weather.settings.popupSmallFont
        }
    }

    component MetricTile: Rectangle {
        id: tile
        required property var metric
        property string symbol: metric[4] ?? ""
        readonly property color tone: metric[3] ?? weather.settings.accentColor
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: readings.implicitHeight + 16
        radius: 16
        color: Qt.tint(weather.settings.popupColor, Qt.alpha(tone, 0.15))
        Accessible.role: Accessible.StaticText
        Accessible.name: metric.slice(0, 3).filter(part => part).join(", ")

        ColumnLayout {
            id: readings
            anchors.fill: parent
            anchors.margins: 8
            anchors.leftMargin: tile.symbol ? 31 : 10
            anchors.rightMargin: 8
            spacing: 1

            PopupText {
                Layout.fillWidth: true
                text: tile.metric[0]
                color: weather.settings.popupSecondaryTextColor
                font: weather.settings.popupSmallFont
            }
            PopupText {
                Layout.fillWidth: true
                text: tile.metric[1]
                color: weather.settings.popupTextColor
                font: weather.settings.readingFont
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 16
            }
            PopupText {
                Layout.fillWidth: true
                text: tile.metric[2]
                wrapMode: Text.Wrap
                color: weather.settings.popupSecondaryTextColor
                font: weather.settings.popupSmallFont
            }
        }

        Text {
            x: 8
            y: 11
            visible: tile.symbol !== ""
            text: tile.symbol
            font.family: weather.settings.popupIconFont.family
            font.pixelSize: 18
            color: tile.tone
            Accessible.ignored: true
        }
    }

    Row {
        id: row

        anchors.horizontalCenter: weather.bar.vertical ? parent.horizontalCenter : undefined
        height: weather.bar.vertical ? (weather.settings.showIcon ? weather.settings.iconSize : 0) : parent.height
        spacing: 6

        Picture {
            objectName: "picture"
            y: Math.round((parent.height - height) / 2)
            width: weather.settings.iconSize
            height: weather.settings.iconSize
            visible: weather.settings.showIcon && weather.glyph === ""
            condition: forecast.condition
            opacity: (forecast.ready ? 1 : 0.55) * (area.containsMouse ? 0.78 : 1)

            Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        }

        Glyph {
            objectName: "glyph"
            y: Math.round((parent.height - height) / 2)
            width: weather.settings.iconSize
            height: weather.settings.iconSize
            visible: weather.settings.showIcon && weather.glyph !== ""
            text: weather.glyph
            color: weatherHover.color
            opacity: forecast.ready ? 1 : 0.55
            font.pixelSize: weather.settings.iconSize

            BarIconHover {
                id: weatherHover
                theme: weather.theme
                baseColor: weather.settings.textColor
                hovered: area.containsMouse
            }
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: !weather.bar.vertical && (!weather.settings.showIcon
                || (weather.bar.widgetText.Weather && !weather.bar.iconsOnlyWeather)) && text !== ""
            text: weather.text
            textFormat: Text.PlainText
            color: weatherHover.color
            font: weather.settings.font
        }
    }

    SideBarLabel {
        id: verticalTemp
        text: weather.bar.vertical && (weather.bar.widgetText.Weather || !weather.settings.showIcon)
            ? weather.text.replace(/[CF]$/, "") : ""
        sideways: weather.showAlternate || !forecast.hasLocation
        labelFont: weather.settings.font
        ink: weatherHover.color
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                weather.togglePopup()
            else
                weather.showAlternate = !weather.showAlternate
        }
    }

    ToolTip {
        id: weatherTip

        property double openedAt: Date.now()
        readonly property bool ready: forecast.hasLocation && forecast.ready
        readonly property bool cached: ready && (forecast.error !== ""
            || openedAt - forecast.updated?.getTime() > 2 * forecast.updateInterval)
        readonly property bool showStatus: forecast.hasLocation && (!ready || cached)
        readonly property real cornerRadius: (weather.theme as Themes.FelidbarTheme)?.popupCornerRadius
            ?? weather.settings.popupRadius
        readonly property int gap: 6

        objectName: "weatherPreview"
        parent: weather.bar
        popupType: Popup.Window
        visible: ColorSchemes.options.barTooltips && weather.settings.tooltip && area.containsMouse && !area.pressed && !popup.visible
        delay: 400
        padding: 10
        topInset: 0
        bottomInset: 0
        leftInset: 0
        rightInset: 0
        width: Math.min(264, weather.Screen.width - 16)
        font: weather.settings.popupFont
        text: !forecast.hasLocation ? ColorSchemes.translate("weather.chooseAForecastLocation")
            : weather.values.location || forecast.location.name
        onAboutToShow: openedAt = Date.now()

        x: weather.edge === "left" ? weather.bar.width + gap
            : weather.edge === "right" ? -width - gap : Math.round((weather.bar.width - width) / 2)
        y: weather.edge === "bottom" ? -height - gap
            : weather.bar.vertical ? Math.round((weather.bar.height - height) / 2) : weather.bar.height + gap

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 90; easing.type: Easing.InCubic }
        }

        background: Rectangle {
            radius: Math.min(width / 2, height / 2, weatherTip.cornerRadius)
            color: ColorSchemes.popupSurface(weather.settings.popupColor)
            border.width: (weather.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: ColorSchemes.popupSurface(weather.theme.popup.border)
        }

        contentItem: ColumnLayout {
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: weatherTip.text
                textFormat: Text.PlainText
                wrapMode: forecast.hasLocation ? Text.NoWrap : Text.Wrap
                elide: forecast.hasLocation ? Text.ElideRight : Text.ElideNone
                color: weather.settings.popupSecondaryTextColor
            }

            BarInfoBadge {
                theme: weather.theme
                visible: weatherTip.showStatus
                glyph: weatherTip.cached ? "\ue8b5" : forecast.error ? "\ue002" : "\ue5d5"
                tone: weatherTip.cached ? weather.theme.colors.warning
                    : forecast.error ? weather.theme.colors.critical : weather.settings.currentWeatherColor
                text: weatherTip.cached ? (weather.updated
                    ? ColorSchemes.translate("weather.savedForecastAt").arg(weather.updated)
                    : ColorSchemes.translate("weather.savedForecast"))
                    : ColorSchemes.translate(forecast.error ? "weather.forecastUnavailable" : "weather.loadingForecast")
            }

            Label {
                Layout.fillWidth: true
                visible: forecast.hasLocation && !weatherTip.ready && forecast.error !== ""
                text: forecast.error
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: 11
                color: weather.settings.popupSecondaryTextColor
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: currentConditions.implicitHeight + 16
                visible: weatherTip.ready
                radius: Math.min(16, weatherTip.cornerRadius)
                color: Qt.tint(weather.theme.colors.backgroundSecondary, Qt.alpha(weather.settings.currentWeatherColor, 0.20))

                RowLayout {
                    id: currentConditions

                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Label {
                                text: weather.values.temp ?? ""
                                textFormat: Text.PlainText
                                font.pixelSize: 26
                                font.weight: Font.DemiBold
                                color: weather.settings.popupTextColor
                            }

                            Chip {
                                Layout.preferredHeight: 20
                                text: ColorSchemes.translate("weather.feelsLikeTemperature").arg(weather.values.feelslike ?? "—")
                                color: Qt.alpha(weather.settings.popupTextColor, 0.13)
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: weather.conditionDescription(forecast.current)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: weather.settings.popupSecondaryTextColor
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: Math.min(width / 2, weatherTip.cornerRadius)
                        color: Qt.alpha(weather.settings.currentWeatherColor, 0.17)

                        ConditionIcon {
                            anchors.centerIn: parent
                            width: 26
                            height: width
                            condition: forecast.condition
                        }
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                visible: weatherTip.ready
                text: [
                    `${ColorSchemes.translate("weather.humidity")} ${weather.values.humidity ?? "—"}`,
                    `${ColorSchemes.translate("weather.wind")} ${weather.measure(forecast.current.windSpeed, forecast.unitLabels.windSpeed ?? "", 1)}`
                ].join(" · ") + "\n"
                    + ColorSchemes.translate("weather.lowHigh").arg(weather.values.min_temp ?? "—").arg(weather.values.max_temp ?? "—")
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: 11
                color: weather.settings.popupSecondaryTextColor
            }
        }
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading
        property Layouts.PopupHoverPreview hoverPreview
        Component.onCompleted: Qt.callLater(() => {
            hoverPreview = (weather.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => weather.openPopup(true),
                () => !weather.settings.tooltip && triggerHover.hovered, () => panelHover.hovered, null) ?? null
        })

        property real reveal: 0
        readonly property string section: forecastScroll.contentY + 12 >= detailSection.y ? "details"
            : forecastScroll.contentY + 12 >= forecastStart.y ? "forecast" : "now"
        // The day whose hours the graph shows
        property int day: 0
        // While a new place is being searched for
        property bool choosing: false
        readonly property bool picking: choosing || !forecast.hasLocation
        readonly property string error: picking ? forecast.searchError : forecast.error
        readonly property var today: forecast.days[0] ?? ({})
        readonly property var rainHours: weather.upcomingHours.slice(0, 12)
        readonly property var overviewMetrics: [
            [ColorSchemes.translate("weather.wind"), weather.measure(forecast.current.windSpeed, forecast.unitLabels.windSpeed ?? "", 1),
                [weather.direction(forecast.current.windDirection),
                ColorSchemes.translate("weather.gusts").arg(weather.measure(forecast.current.windGusts, forecast.unitLabels.windSpeed ?? "", 0))]
                .filter(part => part).join(" · "), weather.settings.currentWeatherColor, "\uefd8"],
            [ColorSchemes.translate("weather.humidity"), weather.values.humidity, ColorSchemes.translate("weather.dewPoint")
                .arg(weather.measure(weather.currentHour.dewPoint, forecast.unitLabels.temperature ?? "", 1)), weather.settings.moistureColor, "\ue798"],
            [ColorSchemes.translate("weather.precipitationToday"), weather.values.precipitation_probability,
                ColorSchemes.translate("weather.highestHourlyChance"), weather.settings.rainColor, "\uf176"],
            [ColorSchemes.translate("weather.uvToday"), weather.measure(today.uvIndex, "", 1),
                weather.uvLevel(today.uvIndex), weather.settings.warmColor, "\ue518"]
        ]
        readonly property var details: [
            [ColorSchemes.translate("weather.uvIndex"), weather.measure(weather.currentHour.uvIndex, "", 1),
                weather.uvLevel(weather.currentHour.uvIndex), weather.settings.warmColor, "\ue518"],
            [ColorSchemes.translate("weather.feelsLikeTitle"), weather.values.feelslike, ColorSchemes.translate("weather.actual").arg(weather.values.temp), weather.settings.heatColor, "\ue846"],
            [ColorSchemes.translate("weather.pressure"), weather.measure(forecast.current.pressure, forecast.unitLabels.pressure ?? "hPa", 1),
                weather.pressureTrend(), weather.settings.accentColor, "\ue9e4"],
            [ColorSchemes.translate("weather.visibility"), weather.visibilityDistance(),
                ColorSchemes.translate("weather.thisHour"), weather.settings.accentColor, "\ue8f4"],
            [ColorSchemes.translate("weather.next24Hours"), weather.measure(ForecastMath.nextDayPrecipitation(weather.upcomingHours), forecast.unitLabels.precipitation ?? "", 1),
                ColorSchemes.translate("weather.expectedPrecipitation"), weather.settings.accentColor, "\uf176"],
            [ColorSchemes.translate("weather.cloudiness"), weather.values.cloud, ColorSchemes.translate("weather.cloudCover"), weather.settings.accentColor, "\ue2bd"],
            [ColorSchemes.translate("weather.todaysTotal"), weather.measure(today.precipitation, forecast.unitLabels.precipitation ?? "", 1),
                ColorSchemes.translate("weather.expectedPrecipitation")],
            [ColorSchemes.translate("weather.daylight"), weather.duration(today.daylight), ColorSchemes.translate("weather.fromSunriseToSunset"), weather.settings.warmColor],
            [ColorSchemes.translate("weather.wetBulbTemperature"), weather.measure(ForecastMath.wetBulb(forecast.current.temperature,
                forecast.current.humidity, weather.settings.units === "imperial"), forecast.unitLabels.temperature ?? "", 1),
                ColorSchemes.translate("weather.estimate"), weather.settings.moistureColor],
            [ColorSchemes.translate("weather.currentPrecipitation"), weather.measure(forecast.current.precipitation, forecast.unitLabels.precipitation ?? "", 1),
                ColorSchemes.translate("weather.latestReading")]
        ]

        objectName: "popup"
        title: ColorSchemes.translate("weather.title")
        width: Math.min(weather.settings.popupWidth, weather.Screen.width - 16)
        // Never taller than the screen; the days scroll instead
        height: Math.min(popupContent.implicitHeight, weather.Screen.desktopAvailableHeight - 52)
        anchor: weather
        font: weather.settings.popupFont
        theme: weather.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: weather.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: weather.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                fieldMenu.close()
            }
        }
        onDayChanged: hourlyFlick.contentX = 0

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }

            anchors.fill: parent
            radius: (weather.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? weather.settings.popupRadius
            border.width: (weather.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: weather.theme.popup.border
            color: ColorSchemes.popupSurface(weather.settings.popupColor)
            opacity: popup.reveal
            scale: 0.95 + popup.reveal * 0.05
            transformOrigin: weather.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                anchors.fill: parent
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: weather.settings.panelInset + 2
                    Layout.rightMargin: weather.settings.panelInset
                    Layout.topMargin: 16
                    Layout.bottomMargin: 10
                    spacing: 8

                    Column {
                        Layout.fillWidth: true
                        spacing: 3

                        PopupText {
                            width: parent.width
                            text: ColorSchemes.translate("weather.heading")
                            color: weather.settings.accentColor
                            font: weather.settings.nowFont
                        }

                        PopupText {
                            id: panelHeading
                            width: parent.width
                            text: popup.picking ? ColorSchemes.translate("weather.chooseALocation") : forecast.location.name ?? ""
                            font: weather.settings.popupTitleFont
                        }

                        PopupText {
                            width: parent.width
                            visible: !popup.picking && text !== ""
                            text: forecast.location.region ?? ""
                            muted: true
                            font: weather.settings.popupSmallFont
                        }
                    }

                    ActionButton {
                        objectName: "refresh"
                        visible: !popup.picking
                        enabled: !forecast.loading
                        text: weather.settings.popupIcons.refresh
                        font.family: weather.settings.popupIconFont.family
                        font.pixelSize: 16
                        Accessible.name: ColorSchemes.translate("weather.refresh")
                        onClicked: {
                            forecast.refresh()
                            if (airQuality.shown)
                                airQuality.fetch(true)
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: weather.settings.panelInset
                    Layout.rightMargin: weather.settings.panelInset
                    Layout.topMargin: 5
                    Layout.bottomMargin: 12
                    spacing: 5
                    uniformCellSizes: true
                    visible: !popup.picking && forecast.ready

                    Repeater {
                        model: [["now", ColorSchemes.translate("common.now")], ["forecast", ColorSchemes.translate("weather.forecast")], ["details", ColorSchemes.translate("weather.details")]]
                        delegate: ActionButton {
                            required property var modelData
                            Layout.fillWidth: true
                            text: modelData[1]
                            emphasized: popup.section === modelData[0]
                            Accessible.checkable: true
                            Accessible.checked: emphasized
                            onClicked: {
                                const y = modelData[0] === "details" ? detailSection.y
                                    : modelData[0] === "forecast" ? forecastStart.y : 0
                                forecastScroll.contentY = Math.min(y, Math.max(0, forecastScroll.contentHeight - forecastScroll.height))
                            }
                        }
                    }
                }

                // The header's bottom line, which the loading bar runs along
                LoadingLine {
                    Layout.fillWidth: true
                    running: popup.visible && (popup.picking ? forecast.searching : forecast.loading)
                    trackColor: weather.settings.popupDividerColor
                }

                PopupText {
                    objectName: "error"
                    Layout.fillWidth: true
                    Layout.leftMargin: weather.settings.panelInset
                    Layout.rightMargin: weather.settings.panelInset
                    Layout.topMargin: 6
                    visible: popup.error !== ""
                    text: popup.error
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    color: weather.settings.errorColor
                    font: weather.settings.popupSmallFont
                }

                PopupText {
                    objectName: "placeholder"
                    Layout.fillWidth: true
                    Layout.topMargin: 24
                    Layout.bottomMargin: 24
                    visible: !popup.picking && !forecast.ready
                        text: forecast.loading ? ColorSchemes.translate("weather.loadingForecast") : ColorSchemes.translate("weather.forecastUnavailable")
                    horizontalAlignment: Text.AlignHCenter
                    muted: true
                }

                Flickable {
                    id: forecastScroll
                    objectName: "forecast"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    // Open on complete cards, with the next section just below the viewport.
                    Layout.preferredHeight: Math.min(contentHeight, weather.settings.maxListHeight,
                        overviewGrid.y + overviewGrid.implicitHeight + 4)
                    Layout.minimumHeight: 0
                    visible: !popup.picking && forecast.ready
                    clip: true
                    contentWidth: width
                    contentHeight: forecastColumn.implicitHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ThemedScrollBar { ink: weather.settings.popupSecondaryTextColor }

                    ColumnLayout {
                        id: forecastColumn
                        width: forecastScroll.width
                        spacing: 10

                        Card {
                            implicitHeight: hero.implicitHeight + 26
                            radius: 24
                            color: Qt.tint(weather.theme.colors.backgroundSecondary, Qt.alpha(weather.settings.currentWeatherColor, 0.20))

                            ColumnLayout {
                                id: hero
                                anchors.fill: parent
                                anchors.margins: 13
                                spacing: 4

                                PopupText {
                                    Layout.fillWidth: true
                                    text: weather.conditionName()
                                    color: weather.settings.popupTextColor
                                    font: weather.settings.forecastFont
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    PopupText {
                                        objectName: "temperature"
                                        Layout.fillWidth: true
                                    text: weather.measure(forecast.current.temperature, forecast.unitLabels.temperature ?? "°",
                                        weather.settings.hideDecimal ? 0 : 1)
                                        color: weather.settings.popupTextColor
                                        font: weather.settings.temperatureFont
                                        fontSizeMode: Text.HorizontalFit
                                        minimumPixelSize: 40
                                    }

                                    Item {
                                        Layout.preferredWidth: 80
                                        Layout.preferredHeight: 76
                                        Shape {
                                            anchors.centerIn: parent
                                            width: 96
                                            height: 96
                                            scale: 0.79
                                            preferredRendererType: Shape.CurveRenderer
                                            ShapePath {
                                                strokeWidth: 0
                                                strokeColor: "transparent"
                                                fillColor: Qt.alpha(weather.settings.currentWeatherColor, 0.17)
                                                PathSvg {
                                                    path: "M48 3 C59 3 63 13 73 15 C90 16 83 30 91 38 C100 48 89 56 88 64 C89 80 76 79 66 86 C55 96 48 91 39 89 C23 94 20 81 13 75 C2 69 8 58 4 48 C1 37 12 33 15 24 C19 10 30 15 39 7 C42 4 45 3 48 3 Z"
                                                }
                                            }
                                        }
                                        ConditionIcon {
                                            anchors.centerIn: parent
                                            width: 56
                                            height: 56
                                            condition: forecast.condition
                                        }
                                    }
                                }

                                RowLayout {
                                    spacing: 6
                                    Repeater {
                                        model: [[ColorSchemes.translate("weather.feelsLikeTemperature").arg(weather.whole(forecast.current.feelsLike)), weather.settings.popupTextColor],
                                            [ColorSchemes.translate("weather.highTemperature").arg(weather.whole(popup.today.high)), weather.settings.warmColor],
                                            [ColorSchemes.translate("weather.lowTemperature").arg(weather.whole(popup.today.low)), weather.settings.accentColor]]
                                        delegate: Chip {
                                            required property var modelData
                                            text: modelData[0]
                                            color: Qt.alpha(modelData[1], 0.16)
                                        }
                                    }
                                }

                                PopupText {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 5
                                     visible: weather.conditionName(popup.today.condition ?? "") !== ""
                                     text: ColorSchemes.translate("weather.todayCondition")
                                         .arg(weather.conditionName(popup.today.condition ?? ""))
                                    color: weather.settings.popupSecondaryTextColor
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                }
                            }
                        }

                        GridLayout {
                            id: overviewGrid
                            Layout.fillWidth: true
                            Layout.leftMargin: weather.settings.panelInset
                            Layout.rightMargin: weather.settings.panelInset
                            columns: 2
                            columnSpacing: 8
                            rowSpacing: 8
                            uniformCellWidths: true
                            Repeater {
                                model: popup.overviewMetrics
                                delegate: MetricTile {
                                    required property var modelData
                                    metric: modelData
                                }
                            }
                        }

                        Card {
                            visible: popup.rainHours.some(hour => Number.isFinite(hour.precipitationChance))
                            implicitHeight: rainColumn.implicitHeight + 28

                            ColumnLayout {
                                id: rainColumn
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 7

                                PopupText {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("weather.chanceOfPrecipitation")
                                    color: weather.settings.accentColor
                                    font: weather.settings.forecastFont
                                }

                                PopupText {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("weather.hourlyForecastNextH").arg(popup.rainHours.length)
                                    color: weather.settings.popupSecondaryTextColor
                                    font: weather.settings.popupSmallFont
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    uniformCellSizes: true
                                    spacing: 4

                                    Repeater {
                                        model: popup.visible ? popup.rainHours : []
                                        delegate: Rectangle {
                                            id: barTrack
                                            required property var modelData
                                            readonly property bool available: Number.isFinite(modelData.precipitationChance)
                                            Layout.fillWidth: true
                                            implicitHeight: 46
                                            radius: 6
                                            color: weather.settings.popupTonalColor
                                            Accessible.role: Accessible.StaticText
                                            Accessible.name: `${modelData.timeText}: ${weather.chance(modelData.precipitationChance) || "—"}`

                                            Rectangle {
                                                anchors.bottom: parent.bottom
                                                width: parent.width
                                                height: barTrack.available
                                                    ? parent.height * Math.max(0, Math.min(100, barTrack.modelData.precipitationChance)) / 100 : 0
                                                radius: Math.min(height / 2, 6)
                                                color: weather.settings.rainColor
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    PopupText {
                                        Layout.fillWidth: true
                                        text: popup.rainHours[0]?.now ? ColorSchemes.translate("common.now") : popup.rainHours[0]?.timeText ?? ""
                                        muted: true
                                    }
                                    PopupText {
                                        text: popup.rainHours[popup.rainHours.length - 1]?.timeText ?? ""
                                        muted: true
                                    }
                                }
                            }
                        }

                        Component {
                            id: detailContent

                            ColumnLayout {
                                property alias airCard: detailAir

                                spacing: 10

                                SectionTitle { text: ColorSchemes.translate("weather.weatherDetails") }

                                GridLayout {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: weather.settings.panelInset
                                    Layout.rightMargin: weather.settings.panelInset
                                    columns: 2
                                    columnSpacing: 8
                                    rowSpacing: 8
                                    uniformCellWidths: true
                                    Repeater {
                                        model: popup.details
                                        delegate: MetricTile {
                                            required property var modelData
                                            metric: modelData
                                        }
                                    }
                                }

                        Card {
                            implicitHeight: sunColumn.implicitHeight + 28
                            color: Qt.tint(weather.settings.popupColor, Qt.alpha(weather.settings.warmColor, 0.12))
                            ColumnLayout {
                                id: sunColumn
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 8
                                PopupText {
                                    text: ColorSchemes.translate("weather.sun")
                                    color: weather.settings.warmColor
                                    font: weather.settings.forecastFont
                                }
                                Item {
                                    id: solarArc

                                    readonly property real progress: ForecastMath.solarProgress(forecast.current.time,
                                        popup.today.sunrise, popup.today.sunset)
                                    visible: Number.isFinite(popup.today.daylight) && popup.today.daylight > 0
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 54

                                    Shape {
                                        anchors.fill: parent
                                        preferredRendererType: Shape.CurveRenderer
                                        ShapePath {
                                            strokeColor: weather.settings.warmColor
                                            strokeWidth: 2
                                            capStyle: ShapePath.RoundCap
                                            fillColor: "transparent"
                                            startX: 6
                                            startY: 47
                                            PathQuad {
                                                controlX: solarArc.width / 2
                                                controlY: -27
                                                x: solarArc.width - 6
                                                y: 47
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: solarArc.progress >= 0
                                        width: 12
                                        height: width
                                        radius: width / 2
                                        x: (solarArc.width - width) * solarArc.progress
                                        y: 41 - 148 * solarArc.progress * (1 - solarArc.progress)
                                        color: weather.settings.warmColor
                                    }
                                }
                                 RowLayout {
                                     Layout.fillWidth: true
                                     Chip { text: ColorSchemes.translate("weather.sunrise").arg(popup.today.sunriseText ?? "—") }
                                     Chip { text: ColorSchemes.translate("weather.sunset").arg(popup.today.sunsetText ?? "—") }
                                 }
                                 PopupText {
                                     Layout.fillWidth: true
                                     wrapMode: Text.Wrap
                                     font: weather.settings.popupSmallFont
                                     muted: true
                                     text: ColorSchemes.translate("weather.solarReading")
                                 }
                            }
                        }

                                AirCard { id: detailAir }
                            }
                        }

                    SectionTitle {
                        id: forecastStart
                        text: ColorSchemes.translate("weather.nextDays").arg(forecast.days.length)
                    }

                    Card {
                        id: dayList

                        readonly property bool compact: width < 300
                        // The coldest and warmest of the days, which every bar is measured against
                        readonly property real low: Math.min(...forecast.days.map(day => day.low).filter(Number.isFinite))
                        readonly property real high: Math.max(...forecast.days.map(day => day.high).filter(Number.isFinite))

                        function position(value: real): real {
                            return high > low ? Math.max(0, Math.min((value - low) / (high - low), 1)) : 0.5
                        }

                        implicitHeight: dayColumn.implicitHeight + 12

                        Column {
                            id: dayColumn

                            x: 6
                            y: 6
                            width: parent.width - 12

                            Repeater {
                                objectName: "days"
                                model: popup.visible ? forecast.days : []

                                delegate: Item {
                                    id: dayRow

                                    required property var modelData
                                    required property int index
                                    // A later day whose hours show; today's show without it being picked
                                    readonly property bool selected: weather.settings.showHourly && popup.day === index

                                     width: dayColumn.width
                                     height: 38
                                     activeFocusOnTab: weather.settings.showHourly
                                    Accessible.role: Accessible.Button
                                    Accessible.name: `${weather.dayName(index, modelData.weekday, Locale.LongFormat)}, `
                                        + ColorSchemes.translate("weather.highLow").arg(modelData.highText).arg(modelData.lowText)
                                     Accessible.onPressAction: popup.day = index
                                     Keys.onReturnPressed: popup.day = index
                                     Keys.onSpacePressed: popup.day = index
                                    ToolTip.visible: dayArea.containsMouse
                                    ToolTip.delay: 500
                                     ToolTip.text: weather.conditionDescription(modelData)

                                    Rectangle {
                                        anchors.fill: parent
                                         radius: 12
                                         border.width: dayRow.activeFocus ? 1 : 0
                                         border.color: weather.settings.accentColor
                                        color: dayRow.selected ? weather.settings.popupTonalColor
                                            : dayArea.containsMouse && weather.settings.showHourly ? weather.settings.popupHoverColor : "transparent"
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: dayList.compact ? 8 : 12
                                        anchors.rightMargin: anchors.leftMargin
                                        spacing: dayList.compact ? 5 : 7

                                        PopupText {
                                            Layout.preferredWidth: dayList.compact ? 40 : 52
                                            text: weather.dayName(dayRow.index, dayRow.modelData.weekday, Locale.ShortFormat)
                                            font: weather.settings.forecastFont
                                        }

                                        ConditionIcon {
                                            Layout.preferredWidth: 20
                                            Layout.preferredHeight: 20
                                            condition: dayRow.modelData.condition
                                        }

                                        Item {
                                            Layout.preferredWidth: 44
                                            Layout.fillHeight: true

                                            Chance {
                                                anchors.verticalCenter: parent.verticalCenter
                                                value: dayRow.modelData.precipitationChance
                                            }
                                        }

                                        PopupText {
                                            Layout.preferredWidth: 34
                                            horizontalAlignment: Text.AlignRight
                                            text: weather.whole(dayRow.modelData.low)
                                            color: weather.settings.popupSecondaryTextColor
                                            font: weather.settings.forecastFont
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: dayList.compact ? 24 : 0
                                            Layout.preferredHeight: 4

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 2
                                                color: Qt.alpha(weather.settings.popupTextColor, 0.1)
                                            }

                                            Rectangle {
                                                id: span

                                                readonly property real from: dayList.position(dayRow.modelData.low)
                                                readonly property real to: dayList.position(dayRow.modelData.high)

                                                x: from * parent.width
                                                width: Math.max(height, (to - from) * parent.width)
                                                height: parent.height
                                                radius: 2
                                                visible: Number.isFinite(dayRow.modelData.low) && Number.isFinite(dayRow.modelData.high)
                                                // The day's stretch of the week's cold to warm
                                                gradient: Gradient {
                                                    orientation: Gradient.Horizontal

                                                    GradientStop { position: 0; color: weather.warmth(span.from) }
                                                    GradientStop { position: 1; color: weather.warmth(span.to) }
                                                }
                                            }

                                            // The temperature now, on today's bar
                                            Rectangle {
                                                x: dayList.position(forecast.current.temperature) * parent.width - width / 2
                                                y: (parent.height - height) / 2
                                                width: 8
                                                height: 8
                                                radius: 4
                                                visible: dayRow.index === 0 && Number.isFinite(forecast.current.temperature)
                                                color: weather.settings.markerColor
                                                border.width: 2
                                                border.color: weather.settings.popupTextColor
                                            }
                                        }

                                        PopupText {
                                            Layout.preferredWidth: 34
                                            horizontalAlignment: Text.AlignRight
                                            text: weather.whole(dayRow.modelData.high)
                                            font: weather.settings.forecastFont
                                        }
                                    }

                                    MouseArea {
                                        id: dayArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: weather.settings.showHourly ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (weather.settings.showHourly)
                                                popup.day = dayRow.index
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SectionTitle {
                        visible: hourly.visible
                        text: popup.day === 0 ? ColorSchemes.translate("weather.nextHoursCount").arg(hourly.hours.length)
                            : ColorSchemes.translate("weather.hourly").arg(weather.dayName(popup.day, forecast.days[popup.day]?.weekday ?? 0, Locale.LongFormat))
                    }

                    // The hours over a graph of the temperature, or of the chance of rain or snow: each value just above
                    // its point on the line, and under the graph each hour's picture, other value and time in rows
                    Item {
                        id: hourly

                        // What the graph shows: temperature, rain or snow
                        property string metric: "temperature"
                        readonly property bool chances: metric !== "temperature"
                        // From the hour under way today, all of another day
                        readonly property var hours: popup.visible && weather.settings.showHourly
                            ? (popup.day === 0 ? weather.upcomingHours : forecast.hours[popup.day] ?? [])
                                .filter(hour => Number.isFinite(hour.temperature)) : []
                        // As many whole hours as fit, sharing the width
                        readonly property real hourWidth: {
                            const width = hourlyFlick.width
                            return width / Math.max(1, Math.floor(width / weather.settings.hourWidth))
                        }
                        readonly property real contentWidth: hours.length * hourWidth
                        readonly property var temperatures: hours.map(hour => hour.temperature)
                        readonly property var values: metric === "rain" ? hours.map(hour => hour.rainChance)
                            : metric === "snow" ? hours.map(hour => hour.snowChance) : temperatures
                        // Temperatures fill the graph's height; chances keep to 0 to 100%
                        readonly property real low: chances ? 0 : Math.min(...values)
                        readonly property real high: chances ? 100 : Math.max(...values)
                        // The line runs between these heights, the highest value highest, and its fill fades out
                        // above the pictures
                        readonly property real graphTop: 38
                        readonly property real graphBottom: 67
                        readonly property real fillBottom: 80
                        readonly property var points: values.map((value, index) => Number.isFinite(value) ? Qt.point(
                            (index + 0.5) * hourWidth,
                            graphBottom - (high > low ? (value - low) / (high - low) : 0.5) * (graphBottom - graphTop)) : null)
                        readonly property var paths: ForecastMath.graphPaths(points, hourWidth, fillBottom)
                        // Wheel turns not yet worth a whole hour
                        property real wheelRest: 0

                        // Scrolls whole hours, so the first and last in view are never cut
                        function scrollTo(index: real) {
                            const end = Math.max(0, hourlyFlick.contentWidth - hourlyFlick.width)
                            hourlyFlick.contentX = Math.max(0, Math.min(Math.round(index) * hourWidth, end))
                        }

                        objectName: "hourly"
                        Layout.fillWidth: true
                        Layout.leftMargin: weather.settings.panelInset
                        Layout.rightMargin: weather.settings.panelInset
                        Layout.topMargin: 18
                        Layout.bottomMargin: 10
                        implicitHeight: metrics.y + metrics.height + hourlyCaption.implicitHeight + 10 + 149
                        visible: weather.settings.showHourly && hours.length > 0

                        PopupText {
                            id: hourlyCaption
                            anchors.top: metrics.bottom
                            anchors.topMargin: 4
                            width: parent.width
                            wrapMode: Text.Wrap
                            text: ColorSchemes.translate(hourly.metric === "temperature" ? "weather.hourlyPrecipitationLegend"
                                : hourly.metric === "rain" ? "weather.hourlyRainLegend" : "weather.hourlySnowLegend")
                            font: weather.settings.popupSmallFont
                            color: weather.settings.popupSecondaryTextColor
                        }

                        Row {
                            id: metrics

                            anchors.right: parent.right
                            y: width + hourNavigation.width + 4 > parent.width ? hourNavigation.height + 4 : 0
                            spacing: 4

                            Repeater {
                                model: [["temperature", ColorSchemes.translate("weather.temperature")], ["rain", ColorSchemes.translate("weather.rain")], ["snow", ColorSchemes.translate("weather.snow")]]

                                delegate: ActionButton {

                                    required property var modelData
                                    readonly property bool chosen: hourly.metric === modelData[0]

                                    text: modelData[1]
                                    implicitHeight: 30
                                    emphasized: chosen
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.checked: chosen
                                    Accessible.onPressAction: hourly.metric = modelData[0]
                                    onClicked: hourly.metric = modelData[0]
                                }
                            }
                        }

                        Row {
                            id: hourNavigation

                            spacing: 4

                            ActionButton {
                                text: "\ue5cb"
                                font.family: weather.settings.popupIconFont.family
                                implicitHeight: 30
                                enabled: hourlyFlick.contentX > 0
                                Accessible.name: ColorSchemes.translate("weather.previousHours")
                                onClicked: hourly.scrollTo((hourlyFlick.contentX - hourlyFlick.width) / hourly.hourWidth)
                            }
                            ActionButton {
                                text: "\ue5cc"
                                font.family: weather.settings.popupIconFont.family
                                implicitHeight: 30
                                enabled: hourlyFlick.contentX + hourlyFlick.width < hourlyFlick.contentWidth - 1
                                Accessible.name: ColorSchemes.translate("weather.nextHours")
                                onClicked: hourly.scrollTo((hourlyFlick.contentX + hourlyFlick.width) / hourly.hourWidth)
                            }
                        }

                        Rectangle {
                            anchors.fill: hourlyFlick
                            radius: 16
                            color: weather.settings.popupCardColor
                        }

                        Flickable {
                            id: hourlyFlick

                            anchors.top: hourlyCaption.bottom
                            anchors.topMargin: 6
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            contentWidth: hourly.contentWidth
                            contentHeight: height
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true
                            onMovementEnded: hourly.scrollTo(contentX / hourly.hourWidth)

                            Shape {
                                width: hourly.contentWidth
                                height: hourlyFlick.height
                                preferredRendererType: Shape.CurveRenderer

                                // In the cold blue of the days' bars: the fill fading out, the line a little brighter
                                ShapePath {
                                    strokeColor: "transparent"
                                    fillGradient: LinearGradient {
                                        y1: hourly.graphTop
                                        y2: hourly.fillBottom

                                        GradientStop { position: 0; color: Qt.alpha(weather.settings.coldColor, 0.45) }
                                        GradientStop { position: 1; color: Qt.alpha(weather.settings.coldColor, 0) }
                                    }

                                     PathSvg { path: hourly.paths.area }
                                }

                                ShapePath {
                                    fillColor: "transparent"
                                    strokeColor: Qt.alpha(weather.settings.coldColor, 0.75)
                                    strokeWidth: 1.5

                                     PathSvg { path: hourly.paths.line }
                                }
                            }

                            Repeater {
                                model: hourly.hours

                                delegate: Item {
                                    id: hour

                                    required property var modelData
                                    required property int index
                                     readonly property real lineY: hourly.points[index]?.y ?? hourly.graphBottom
                                     readonly property string dateKey: modelData.time.slice(0, 10)
                                     readonly property bool dayStart: index === 0
                                         || hourly.hours[index - 1].time.slice(0, 10) !== dateKey

                                    x: index * hourly.hourWidth
                                    width: hourly.hourWidth
                                    height: hourlyFlick.height
                                    Accessible.role: Accessible.StaticText
                                     Accessible.name: [modelData.now ? ColorSchemes.translate("common.now") : modelData.timeText, weather.conditionDescription(modelData),
                                         modelData.temperatureText, hourly.chances
                                             ? (weather.chance(hourly.values[index]) || ColorSchemes.translate("weather.noHourlyData"))
                                             : weather.chance(modelData.precipitationChance)]
                                         .filter(part => part).join(", ")

                                     Rectangle {
                                         visible: hour.dayStart && hour.index > 0
                                         width: 1
                                         height: parent.height - 12
                                         y: 5
                                         color: weather.settings.popupDividerColor
                                     }
                                     PopupText {
                                         visible: hour.dayStart || hour.index === Math.floor((hourlyFlick.contentX + 0.5) / hourly.hourWidth)
                                         width: parent.width
                                         y: 3
                                         horizontalAlignment: Text.AlignHCenter
                                         text: ColorSchemes.locale.toString(new Date(hour.dateKey + "T12:00:00"), "dd MMM")
                                         font: weather.settings.hourFont
                                     }

                                    PopupText {
                                        width: parent.width
                                        y: hour.lineY - height - 3
                                        horizontalAlignment: Text.AlignHCenter
                                         text: hourly.chances ? (weather.chance(hourly.values[hour.index]) || "—")
                                             : weather.whole(hour.modelData.temperature)
                                        font: weather.settings.forecastFont
                                    }

                                    ConditionIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                         y: 81
                                        width: 24
                                        height: 24
                                        condition: hour.modelData.condition
                                    }

                                    // The chance of rain or snow under the temperatures, the temperature under the chances
                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                         y: 107
                                        width: hourly.chances ? hourTemperature.implicitWidth : hourChance.width
                                        height: 14

                                        Chance {
                                            id: hourChance

                                            anchors.centerIn: parent
                                            visible: !hourly.chances && Number.isFinite(value)
                                            value: hour.modelData.precipitationChance
                                        }

                                        PopupText {
                                            id: hourTemperature

                                            anchors.centerIn: parent
                                            visible: hourly.chances
                                            text: weather.whole(hour.modelData.temperature)
                                            muted: true
                                            font: weather.settings.popupSmallFont
                                        }
                                    }

                                    PopupText {
                                        width: parent.width
                                         y: 123
                                        horizontalAlignment: Text.AlignHCenter
                            text: hour.modelData.now ? ColorSchemes.translate("common.now") : hour.modelData.timeText
                                        muted: !hour.modelData.now
                                        font: hour.modelData.now ? weather.settings.nowFont : weather.settings.hourFont
                                    }
                                }
                            }
                        }

                        // Shift+wheel pages sideways; plain wheel scrolls the weather dashboard.
                        MouseArea {
                            anchors.fill: hourlyFlick
                            acceptedButtons: Qt.NoButton
                            onWheel: wheel => {
                                if (!(wheel.modifiers & Qt.ShiftModifier) || wheel.angleDelta.y === 0) {
                                    wheel.accepted = false
                                    return
                                }
                                hourly.wheelRest += wheel.angleDelta.y
                                const notches = Math.trunc(hourly.wheelRest / 120)
                                if (notches === 0)
                                    return
                                hourly.wheelRest -= notches * 120
                                hourly.scrollTo(Math.round(hourlyFlick.contentX / hourly.hourWidth) - notches)
                            }
                        }
                    }

                    Loader {
                        id: detailSection
                        active: popup.visible && forecast.ready
                        Layout.fillWidth: true
                        sourceComponent: detailContent
                    }
                    }
                }

                ColumnLayout {
                    objectName: "search"
                    Layout.fillWidth: true
                    visible: popup.picking
                    spacing: 0

                    FieldMenu {
                        id: fieldMenu
                        settings: weather.settings
                        outlined: (weather.theme as Themes.FelidbarTheme)?.popupOutline ?? false
                        outlineColor: weather.theme.colors.cardBorder
                        padding: 6
                        spacing: 2

                        FieldMenuItem {
                            text: ColorSchemes.translate("common.undo")
                            enabled: fieldMenu.editor?.canUndo ?? false
                            onTriggered: fieldMenu.editor.undo()
                        }
                        FieldMenuItem {
                            text: ColorSchemes.translate("common.redo")
                            enabled: fieldMenu.editor?.canRedo ?? false
                            onTriggered: fieldMenu.editor.redo()
                        }
                        MenuSeparator {}
                        FieldMenuItem {
                            text: ColorSchemes.translate("common.cut")
                            enabled: fieldMenu.editable && fieldMenu.selected
                            onTriggered: fieldMenu.editor.cut()
                        }
                        FieldMenuItem {
                            text: ColorSchemes.translate("common.copy")
                            enabled: fieldMenu.selected
                            onTriggered: fieldMenu.editor.copy()
                        }
                        FieldMenuItem {
                            text: ColorSchemes.translate("common.paste")
                            enabled: fieldMenu.editable && (fieldMenu.editor?.canPaste ?? false)
                            onTriggered: fieldMenu.editor.paste()
                        }
                        FieldMenuItem {
                            text: ColorSchemes.translate("common.delete")
                            enabled: fieldMenu.editable && fieldMenu.selected
                            onTriggered: fieldMenu.editor.remove(fieldMenu.editor.selectionStart, fieldMenu.editor.selectionEnd)
                        }
                        MenuSeparator {}
                        FieldMenuItem {
                            text: ColorSchemes.translate("common.selectAll")
                            onTriggered: fieldMenu.editor.selectAll()
                        }
                    }

                    TextField {
                        id: field

                        // Qt's own text menu is replaced by fieldMenu, which the right button opens
                        ContextMenu.menu: null

                        // A right-click opens the menu at the mouse cursor, on press or release as Windows sets it
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onPressedChanged: {
                                if (pressed === (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press))
                                    fieldMenu.popup(field)
                            }
                        }

                        objectName: "field"
                        Layout.fillWidth: true
                        Layout.leftMargin: weather.settings.panelInset
                        Layout.rightMargin: weather.settings.panelInset
                        Layout.topMargin: 12
                        Layout.preferredHeight: 46
                        leftPadding: 14
                        rightPadding: 14
                        placeholderText: ColorSchemes.translate("weather.searchCity")
                        // The popup follows the bar's theme, which can differ from the system's
                        color: weather.settings.popupTextColor
                        placeholderTextColor: weather.settings.popupTertiaryTextColor
                        font: weather.settings.popupFont
                        renderType: TextInput.NativeRendering
                        selectionColor: weather.settings.accentColor
                        selectedTextColor: weather.settings.onAccentColor
                        background: Rectangle {
                            radius: 16
                            color: weather.settings.popupCardColor
                            border.width: field.activeFocus ? 1 : 0
                            border.color: weather.settings.accentColor
                        }
                        Accessible.name: ColorSchemes.translate("weather.searchCity")
                        onTextChanged: forecast.search(text)
                        Keys.onReturnPressed: {
                            if (forecast.searchResults.length > 0)
                                weather.pick(forecast.searchResults[0])
                        }
                    }

                    PopupText {
                        objectName: "hint"
                        Layout.fillWidth: true
                        Layout.margins: 16
                        visible: places.count === 0 && text !== ""
                        text: field.text.split(",")[0].trim().length < 2
                            ? ColorSchemes.translate("weather.enterACityYouCanAdd")
                            : forecast.searching ? ColorSchemes.translate("weather.searching") : forecast.searchError !== "" ? "" : ColorSchemes.translate("weather.noLocationsFound")
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        muted: true
                        font: weather.settings.popupSmallFont
                    }

                    Flickable {
                        id: results

                        objectName: "results"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        Layout.preferredHeight: Math.min(contentHeight, 250)
                        Layout.leftMargin: weather.settings.panelInset
                        Layout.rightMargin: weather.settings.panelInset
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        visible: places.count > 0
                        clip: true
                        contentHeight: resultColumn.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ThemedScrollBar { ink: weather.settings.popupSecondaryTextColor }

                        Column {
                            id: resultColumn

                            width: results.width
                            spacing: 2

                            Repeater {
                                id: places

                                model: forecast.searchResults

                                delegate: Item {
                                    id: place

                                    required property var modelData

                                     width: resultColumn.width
                                     height: 44
                                     activeFocusOnTab: true
                                     Accessible.role: Accessible.Button
                                     Accessible.name: [modelData.name, modelData.region].filter(part => part).join(", ")
                                     Accessible.onPressAction: weather.pick(modelData)
                                     Keys.onReturnPressed: weather.pick(modelData)
                                     Keys.onSpacePressed: weather.pick(modelData)
                                     onActiveFocusChanged: {
                                         if (activeFocus)
                                             results.contentY = Math.max(y + height - results.height, Math.min(y, results.contentY))
                                     }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 12
                                         color: place.activeFocus || placeArea.containsMouse ? weather.settings.popupHoverColor : "transparent"
                                         border.width: place.activeFocus ? 1 : 0
                                         border.color: weather.settings.accentColor
                                    }

                                    Column {
                                        x: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                         width: parent.width - 34

                                        PopupText {
                                            width: parent.width
                                            text: place.modelData.name
                                        }

                                        PopupText {
                                            width: parent.width
                                            visible: text !== ""
                                            text: place.modelData.region
                                            muted: true
                                            font: weather.settings.popupSmallFont
                                        }
                                    }

                                    MouseArea {
                                        id: placeArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: weather.pick(place.modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                 RowLayout {
                     Layout.fillWidth: true
                     Layout.topMargin: 10
                     Layout.leftMargin: weather.settings.panelInset
                     Layout.rightMargin: weather.settings.panelInset
                     Layout.bottomMargin: 14
                     spacing: 8

                     ActionButton {
                         objectName: "changeLocation"
                         visible: !popup.picking || forecast.hasLocation
                         text: popup.picking ? ColorSchemes.translate("common.cancel") : ColorSchemes.translate("weather.changeLocation")
                        onClicked: {
                            if (popup.picking)
                                popup.choosing = false
                            else
                                weather.chooseLocation()
                        }
                    }

                     PopupText {
                         objectName: "updated"
                         Layout.fillWidth: true
                         horizontalAlignment: Text.AlignRight
                         visible: !popup.picking && weather.updated !== ""
                         text: ColorSchemes.translate("weather.updatedAt").arg(weather.updated)
                        muted: true
                        font: weather.settings.popupSmallFont
                    }
                }
            }
        }
    }
}
