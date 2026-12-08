pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../layouts"
import "../bus"

// ─────────────────────────────────────────────────────────────
// Premium Weather — the bar's glyph-and-temperature pill.
//
// Hover grows a COMPACT card out of the bar in the shared popout
// panel (layouts/Popout.qml): place, glyph, temperature, what it
// feels like, humidity, wind, the day's min and max — everything at
// a glance, in the same breath of air every other widget uses.
// Reads the place saved under locationId "weather" (choose it once
// in YASB's stock Weather widget, or in the welcome guide).
// ─────────────────────────────────────────────────────────────
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // The compact popup is a rounded card aligned to the weather island.
    property real popoutConnectorGap: 9
    property real popoutCornerRadius: bar.theme.popup.radius

    // The saved place this widget reads when no custom city is set in ControlBus
    property string locationId: "weather"
    // metric or imperial
    property string units: ControlBus.weatherUnits
    property int iconSize: 16
    property bool showLocation: ControlBus.weatherShowLocation

    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color cardColor: theme.colors.card
    property color cardBorderColor: theme.colors.cardBorder

    readonly property bool useCustomCity: ControlBus.weatherCity !== ""
    property bool customReady: false
    property bool customLoading: false
    property bool customStale: false
    property string customLastUpdated: ""
    // "ok" | "loading" | "offline" | "service_error" | "idle"
    property string customState: "idle"
    property string customError: ""
    property string customCondition: "default"
    property var customValues: ({})
    property var customHourly: []
    property var customDays: []
    property var activeRequest: null

    readonly property bool isOnline: network.primary.kind !== "none" && network.primary.connectivity === "internet"
    readonly property bool effectiveHasLocation: useCustomCity || forecast.hasLocation
    readonly property bool effectiveReady: useCustomCity ? customReady : forecast.ready
    readonly property bool isOfflineState: !isOnline || (useCustomCity && customState === "offline")
    readonly property bool isServiceErrorState: isOnline && useCustomCity && customState === "service_error"
    readonly property bool isLoadingState: useCustomCity ? customLoading : (effectiveHasLocation && !forecast.ready && isOnline)
    readonly property bool isStaleData: effectiveReady && (isOfflineState || isServiceErrorState || (useCustomCity && customStale))
    readonly property string effectiveCondition: useCustomCity ? customCondition : forecast.condition
    readonly property var values: useCustomCity ? customValues : forecast.values
    // YASB's WeatherForecast exposes the next 24 hours as `upcoming`, each hour
    // with {time, timeText, condition, temperatureText}; map it to the shape
    // the hourly strip and curve read.
    readonly property var effectiveHourly: useCustomCity ? customHourly : (forecast.upcoming ?? []).map(h => ({
        temp: h.temperatureText ?? "",
        condition: h.condition ?? "default",
        time: h.timeText ?? h.time ?? ""
    }))
    readonly property var effectiveDays: useCustomCity ? customDays : forecast.days

    function formatHourLabel(raw: string, idx: int): string {
        if (idx === 0)
            return qsTr("Now")
        const s = String(raw || "").trim()
        if (s === "")
            return ""
        let hour = -1
        let min = 0
        const m24 = s.match(/^(\d{1,2}):(\d{2})$/)
        const m12 = s.match(/^(\d{1,2})(?::(\d{2}))?\s*(AM|PM)$/i)
        if (m24) {
            hour = parseInt(m24[1], 10)
            min = parseInt(m24[2], 10)
        } else if (m12) {
            hour = parseInt(m12[1], 10) % 12
            if (m12[3].toUpperCase() === "PM")
                hour += 12
            min = m12[2] ? parseInt(m12[2], 10) : 0
        } else {
            return s
        }
        if (ControlBus.clock24Hour)
            return `${hour < 10 ? "0" : ""}${hour}:${min < 10 ? "0" : ""}${min}`
        const period = hour >= 12 ? "PM" : "AM"
        const h12 = (hour % 12) === 0 ? 12 : (hour % 12)
        return min > 0 ? `${h12}:${min < 10 ? "0" : ""}${min} ${period}` : `${h12} ${period}`
    }

    function wmoToCondition(code: int, isDay: bool): string {
        if (code === 0) return isDay ? "sunnyDay" : "clearNight"
        if (code <= 3) return isDay ? "cloudyDay" : "cloudyNight"
        if (code === 45 || code === 48) return isDay ? "foggyDay" : "foggyNight"
        if (code >= 51 && code <= 57) return isDay ? "drizzleDay" : "drizzleNight"
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return isDay ? "rainyDay" : "rainyNight"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return isDay ? "snowyDay" : "snowyNight"
        if (code >= 95) return isDay ? "thunderstormDay" : "thunderstormNight"
        return "default"
    }

    function wmoToText(code: int): string {
        if (code === 0) return qsTr("Clear sky")
        if (code === 1) return qsTr("Mainly clear")
        if (code === 2) return qsTr("Partly cloudy")
        if (code === 3) return qsTr("Overcast")
        if (code === 45 || code === 48) return qsTr("Foggy")
        if (code >= 51 && code <= 57) return qsTr("Drizzle")
        if (code >= 61 && code <= 67) return qsTr("Rain")
        if (code >= 71 && code <= 77) return qsTr("Snow")
        if (code >= 80 && code <= 82) return qsTr("Rain showers")
        if (code === 85 || code === 86) return qsTr("Snow showers")
        if (code >= 95) return qsTr("Thunderstorm")
        return qsTr("Weather")
    }

    // Retry works in every state, including offline with no location
    // configured: fetchCustomWeather() re-checks connectivity itself, and
    // the stock forecast refresh is a no-op when no place is saved.
    function retryWeather() {
        if (!ControlBus.weatherEnabled)
            return
        if (useCustomCity) {
            fetchCustomWeather()
        } else {
            try {
                if (typeof forecast.refresh === "function")
                    forecast.refresh()
            } catch (e) { }
        }
    }

    function abortActiveRequest() {
        requestTimeoutTimer.stop()
        if (activeRequest) {
            try {
                activeRequest.onreadystatechange = null
                activeRequest.abort()
            } catch (e) { }
            activeRequest = null
        }
    }

    function fetchCustomWeather() {
        if (!useCustomCity || !ControlBus.weatherEnabled)
            return

        if (!isOnline) {
            abortActiveRequest()
            customLoading = false
            customState = "offline"
            customError = qsTr("An internet connection is required to retrieve weather information.")
            if (customReady)
                customStale = true
            return
        }

        abortActiveRequest()
        customLoading = true
        customState = "loading"
        customError = ""

        const tempUnit = units === "imperial" ? "fahrenheit" : "celsius"
        const windUnit = units === "imperial" ? "mph" : "kmh"
        const url = `https://api.open-meteo.com/v1/forecast?latitude=${ControlBus.weatherLat}&longitude=${ControlBus.weatherLon}`
            + `&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m`
            + `&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max`
            + `&temperature_unit=${tempUnit}&wind_speed_unit=${windUnit}&timezone=auto&forecast_days=5`

        const req = new XMLHttpRequest()
        activeRequest = req
        requestTimeoutTimer.restart()

        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE)
                return
            if (activeRequest !== req)
                return
            requestTimeoutTimer.stop()
            activeRequest = null
            customLoading = false

            if (req.status === 0) {
                customState = root.isOnline ? "service_error" : "offline"
                customError = root.isOnline
                    ? qsTr("Unable to reach the weather service.")
                    : qsTr("An internet connection is required to retrieve weather information.")
                if (customReady)
                    customStale = true
                return
            }

            if (req.status !== 200) {
                customState = "service_error"
                customError = qsTr("Weather service unavailable (HTTP %1).").arg(req.status)
                if (customReady)
                    customStale = true
                return
            }

            try {
                const data = JSON.parse(req.responseText)
                const cur = data ? data.current : null
                const daily = data ? data.daily : null
                const hourly = data ? data.hourly : null
                if (!cur || !daily || !daily.temperature_2m_min || !daily.temperature_2m_max
                    || daily.temperature_2m_min.length === 0 || daily.temperature_2m_max.length === 0) {
                    customState = "service_error"
                    customError = qsTr("Received incomplete weather data.")
                    if (customReady)
                        customStale = true
                    return
                }

                const spd = units === "imperial" ? "mph" : "km/h"
                const isDay = (cur.is_day ?? 1) === 1
                const code = cur.weather_code ?? 0

                customCondition = wmoToCondition(code, isDay)
                const fmtTime = (iso) => (iso && iso.length >= 16) ? root.formatHourLabel(iso.slice(11, 16), 1) : "—"
                customValues = {
                    location: ControlBus.weatherCity,
                    temp: `${Math.round(cur.temperature_2m)}°`,
                    feelslike: `${Math.round(cur.apparent_temperature)}°`,
                    condition_text: wmoToText(code),
                    humidity: `${Math.round(cur.relative_humidity_2m)}%`,
                    wind: `${Math.round(cur.wind_speed_10m)} ${spd}`,
                    min_temp: `${Math.round(daily.temperature_2m_min[0])}°`,
                    max_temp: `${Math.round(daily.temperature_2m_max[0])}°`,
                    chance_of_rain: daily.precipitation_probability_max ? `${daily.precipitation_probability_max[0]}%` : "—",
                    uv: daily.uv_index_max ? `${Math.round(daily.uv_index_max[0])}` : "—",
                    sunrise: daily.sunrise ? fmtTime(daily.sunrise[0]) : "—",
                    sunset: daily.sunset ? fmtTime(daily.sunset[0]) : "—"
                }

                // Next 8 hours starting from current hour
                const nowIso = (cur.time || "").slice(0, 13)
                let startIdx = 0
                if (hourly && hourly.time) {
                    for (let i = 0; i < hourly.time.length; i++) {
                        if (hourly.time[i].slice(0, 13) >= nowIso) {
                            startIdx = i
                            break
                        }
                    }
                }
                const hrs = []
                if (hourly && hourly.time) {
                    for (let i = startIdx; i < Math.min(startIdx + 8, hourly.time.length); i++) {
                        hrs.push({
                            temp: `${Math.round(hourly.temperature_2m[i])}°`,
                            condition: wmoToCondition(hourly.weather_code[i] ?? 0, (hourly.is_day ? hourly.is_day[i] === 1 : true)),
                            time: i === startIdx ? qsTr("Now") : hourly.time[i].slice(11, 16)
                        })
                    }
                }
                customHourly = hrs

                const days = []
                if (daily && daily.time) {
                    for (let i = 0; i < Math.min(5, daily.time.length); i++) {
                        days.push({
                            condition: wmoToCondition(daily.weather_code[i] ?? 0, true),
                            max_temp: daily.temperature_2m_max[i],
                            min_temp: daily.temperature_2m_min[i]
                        })
                    }
                }
                customDays = days
                customReady = true
                customStale = false
                customState = "ok"
                customError = ""
                customLastUpdated = Qt.formatTime(new Date(), ControlBus.clock24Hour ? "HH:mm" : "h:mm AP")
            } catch (e) {
                customState = "service_error"
                customError = qsTr("Failed to parse weather data.")
                if (customReady)
                    customStale = true
            }
        }
        req.open("GET", url)
        req.send()
    }

    Timer {
        id: requestTimeoutTimer
        interval: 12000
        repeat: false
        onTriggered: {
            if (root.activeRequest) {
                root.abortActiveRequest()
                root.customLoading = false
                root.customState = root.isOnline ? "service_error" : "offline"
                root.customError = root.isOnline
                    ? qsTr("Weather request timed out.")
                    : qsTr("An internet connection is required to retrieve weather information.")
                if (root.customReady)
                    root.customStale = true
            }
        }
    }

    Timer {
        id: reconnectRetryTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (root.isOnline && ControlBus.weatherEnabled && root.effectiveHasLocation)
                root.retryWeather()
        }
    }

    onIsOnlineChanged: {
        if (isOnline) {
            if (ControlBus.weatherEnabled && effectiveHasLocation && (!effectiveReady || isStaleData || customState === "offline" || customState === "service_error"))
                reconnectRetryTimer.restart()
        } else {
            abortActiveRequest()
            customLoading = false
            if (useCustomCity) {
                customState = "offline"
                customError = qsTr("An internet connection is required to retrieve weather information.")
                if (customReady)
                    customStale = true
            }
        }
    }

    Timer {
        interval: 900000
        repeat: true
        running: ControlBus.weatherEnabled && root.useCustomCity && root.isOnline
        triggeredOnStart: true
        onTriggered: root.fetchCustomWeather()
    }

    Connections {
        target: ControlBus
        function onWeatherRefreshRequested() {
            if (root.useCustomCity)
                root.fetchCustomWeather()
        }
        function onWeatherCityChanged() {
            root.customReady = false
            root.customStale = false
            root.customLastUpdated = ""
            root.customValues = ({})
            root.customHourly = []
            root.customDays = []
            if (root.useCustomCity)
                root.fetchCustomWeather()
        }
        function onWeatherUnitsChanged() {
            if (root.useCustomCity)
                root.fetchCustomWeather()
        }
    }

    // A small pill of one reading — humidity, wind, the day's low or high
    component WeatherChip: Rectangle {
        id: chip

        required property string icon
        required property string label
        required property string value

        Layout.fillWidth: true
        Layout.preferredHeight: 44
        radius: 12
        color: root.cardColor
        border.width: 1
        border.color: root.cardBorderColor

        Row {
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.icon
                textFormat: Text.PlainText
                color: root.accentColor
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 16
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.value
                textFormat: Text.PlainText
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 86)
                color: root.textColor
                font.family: root.theme.popup.font.family
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                textFormat: Text.PlainText
                color: root.tertiaryColor
                font.family: root.theme.popup.font.family
                font.pixelSize: 11
            }
        }

        Behavior on color { ColorAnimation { duration: 150 } }

    }

    // Material Symbols Rounded ligatures by condition — the theme's icon font
    readonly property var glyphs: ({
        sunnyDay: "clear_day",
        clearNight: "clear_night",
        cloudyDay: "partly_cloudy_day",
        cloudyNight: "partly_cloudy_night",
        foggyDay: "foggy",
        foggyNight: "foggy",
        drizzleDay: "rainy_light",
        drizzleNight: "rainy_light",
        rainyDay: "rainy",
        rainyNight: "rainy",
        snowyDay: "weather_snowy",
        snowyNight: "weather_snowy",
        thunderstormDay: "thunderstorm",
        thunderstormNight: "thunderstorm",
        default: "partly_cloudy_day"
    })

    function glyph(condition: string): string {
        return glyphs[condition] ?? glyphs["default"]
    }

    implicitWidth: ControlBus.weatherEnabled ? Math.round(row.implicitWidth + 16) : 0
    implicitHeight: ControlBus.weatherEnabled ? 28 : 0
    visible: ControlBus.weatherEnabled

    readonly property var popoutPanel: bar.popout ?? null
    readonly property bool suppressPopout: weatherDrawer.shown

    NetworkConnections { id: network }

    WeatherForecast {
        id: forecast
        locationId: root.locationId
        units: root.units
        hideDecimal: true
    }

    // ─────────────────────────────────────────
    // THE BAR PILL — glyph and temperature
    // ─────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "transparent"
        border.width: 0
        scale: area.pressed ? 0.96 : 1.0

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    // Offline shows even without a configured location
                    if (root.isOfflineState)
                        return "cloud_off"
                    if (!root.effectiveHasLocation)
                        return "location_searching"
                    if (root.isServiceErrorState)
                        return "error_outline"
                    if (root.effectiveReady)
                        return root.glyph(root.effectiveCondition)
                    return "cloud"
                }
                textFormat: Text.PlainText
                color: {
                    if (root.isOfflineState)
                        return root.theme.colors.warning
                    if (root.isServiceErrorState)
                        return root.theme.colors.critical
                    return root.effectiveReady ? root.textColor : root.secondaryColor
                }
                font.family: root.theme.bar.iconFont.family
                font.weight: root.theme.bar.iconFont.weight
                font.variableAxes: root.theme.bar.iconFont.variableAxes
                font.pixelSize: root.iconSize

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.showLocation && root.effectiveHasLocation && !root.isOfflineState
                text: values.location || ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 84)
                color: root.secondaryColor
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: Font.Medium
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    // Offline shows even without a configured location
                    if (root.isOfflineState)
                        return qsTr("No internet")
                    if (!root.effectiveHasLocation)
                        return qsTr("Set location")
                    if (root.isServiceErrorState && !root.effectiveReady)
                        return qsTr("Unavailable")
                    if (root.effectiveReady)
                        return values.temp || "—"
                    return "…"
                }
                textFormat: Text.PlainText
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 110)
                color: root.effectiveReady && !root.isOfflineState ? root.textColor : root.secondaryColor
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: root.effectiveReady && !root.isOfflineState ? Font.DemiBold : Font.Medium
                font.letterSpacing: root.theme.bar.font.letterSpacing

                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (weatherDrawer.shown) {
                    weatherDrawer.close()
                } else {
                    root.popoutPanel?.close()
                    weatherDrawer.open(true)
                }
            }
        }
    }

    // ─────────────────────────────────────────
    // THE POPOUT — the compact card in the bar's shared panel
    // ─────────────────────────────────────────
    property Component popout: Component {
        ColumnLayout {
            spacing: 6

            // The place, or the way to set one
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.effectiveHasLocation
                    ? (values.location || ControlBus.weatherCity || qsTr("Weather"))
                    : (root.isOfflineState ? qsTr("Weather") : qsTr("Click to choose your city"))
                color: root.secondaryColor
                font.family: root.theme.popup.font.family
                font.pixelSize: 12
            }

            // Offline / service error / loading notice when no cached data is available
            RowLayout {
                Layout.fillWidth: true
                visible: !root.effectiveReady && (root.effectiveHasLocation || root.isOfflineState)
                spacing: 10

                Text {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    text: root.isOfflineState ? "cloud_off" : (root.isServiceErrorState ? "error_outline" : "cloud")
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: root.isOfflineState ? root.theme.colors.warning
                        : (root.isServiceErrorState ? root.theme.colors.critical : root.secondaryColor)
                    font.family: root.theme.popup.iconFont.family
                    font.pixelSize: 22
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: root.isOfflineState ? qsTr("No internet")
                            : (root.isServiceErrorState ? qsTr("Weather unavailable") : qsTr("Loading weather…"))
                        color: root.textColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.maximumWidth: 220
                        wrapMode: Text.WordWrap
                        text: root.isOfflineState
                            ? qsTr("Internet connection required. Click to retry.")
                            : (root.isServiceErrorState
                                ? (root.customError || qsTr("Weather service unavailable. Click to retry."))
                                : qsTr("Retrieving latest forecast…"))
                        color: root.secondaryColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 10

                        // Clicking the notice retries — no need to open the drawer
                        MouseArea {
                            anchors.fill: parent
                            enabled: root.isOfflineState || root.isServiceErrorState
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.retryWeather()
                        }
                    }
                }
            }

            // Stale-data indicator when showing previously cached weather offline
            Text {
                Layout.fillWidth: true
                visible: root.isStaleData
                elide: Text.ElideRight
                text: root.isOfflineState
                    ? (root.customLastUpdated !== ""
                        ? qsTr("Offline · Cached from %1").arg(root.customLastUpdated)
                        : qsTr("Offline · Cached data"))
                    : qsTr("Weather service unavailable · Cached data")
                color: root.theme.colors.warning
                font.family: root.theme.popup.font.family
                font.pixelSize: 10
                font.weight: Font.Medium
            }

            // Now: glyph, temperature, condition
            RowLayout {
                Layout.fillWidth: true
                visible: root.effectiveReady
                spacing: 10

                Text {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    text: root.glyph(root.effectiveCondition)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: root.accentColor
                    font.family: root.theme.popup.iconFont.family
                    font.pixelSize: 28
                }

                ColumnLayout {
                    spacing: 0

                    Text {
                        text: values.temp || ""
                        color: root.textColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: values.condition_text || ""
                        elide: Text.ElideRight
                        color: root.secondaryColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 11
                    }
                }

                Item { Layout.fillWidth: true }

                // Feels like, kept at the card's far side
                Text {
                    visible: root.effectiveReady
                    text: qsTr("Feels %1").arg(values.feelslike || "—")
                    color: root.tertiaryColor
                    font.family: root.theme.popup.font.family
                    font.pixelSize: 11
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.effectiveReady
                text: qsTr("Humidity %1 · wind %2 · min %3 / max %4")
                    .arg(values.humidity || "—").arg(values.wind || "—").arg(values.min_temp || "—").arg(values.max_temp || "—")
                elide: Text.ElideRight
                color: root.tertiaryColor
                font.family: root.theme.popup.font.family
                font.pixelSize: 10
            }

        }
    }

    // ─────────────────────────────────────────
    // HORIZONTAL WEATHER DRAWER — compact Caelestia-style overview
    // ─────────────────────────────────────────
    YasbIslandDrawer {
        id: weatherDrawer

        bar: root.bar
        edge: root.bar.edge
        anchorItem: root
        padding: 14
        fillet: 12

        Item {
            id: drawerBody
            property bool editingCity: !root.effectiveHasLocation
            property bool searchingCity: false
            property string cityError: ""
            property var cityResults: []

            function searchCityInline(query: string) {
                const trimmed = (query || "").trim()
                if (trimmed.length < 2) {
                    cityError = qsTr("Enter at least 2 characters")
                    cityResults = []
                    return
                }
                if (!root.isOnline) {
                    cityError = qsTr("No internet connection. Reconnect to search cities.")
                    cityResults = []
                    return
                }
                searchingCity = true
                cityError = ""
                cityResults = []
                const req = new XMLHttpRequest()
                req.onreadystatechange = function() {
                    if (req.readyState !== XMLHttpRequest.DONE)
                        return
                    searchingCity = false
                    if (req.status === 0) {
                        cityError = root.isOnline
                            ? qsTr("Unable to reach location service.")
                            : qsTr("No internet connection.")
                        return
                    }
                    if (req.status !== 200) {
                        cityError = qsTr("Location service unavailable (HTTP %1)").arg(req.status)
                        return
                    }
                    try {
                        const json = JSON.parse(req.responseText)
                        const list = json && json.results ? json.results : []
                        if (list.length === 0) {
                            cityError = qsTr("No cities found for \"%1\"").arg(trimmed)
                            return
                        }
                        cityResults = list.map(item => {
                            const parts = [item.name]
                            if (item.admin1 && item.admin1 !== item.name)
                                parts.push(item.admin1)
                            if (item.country)
                                parts.push(item.country)
                            return { label: parts.join(", "), lat: item.latitude, lon: item.longitude }
                        })
                    } catch (e) {
                        cityError = qsTr("Failed to parse results")
                    }
                }
                req.open("GET", `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(trimmed)}&count=5&language=en&format=json`)
                req.send()
            }

            implicitWidth: 540
            implicitHeight: weatherCol.implicitHeight

            ColumnLayout {
                id: weatherCol
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 10

            // Location bar + inline city editor
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "location_on"
                    color: root.accentColor
                    font.family: root.theme.popup.iconFont.family
                    font.pixelSize: 16
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.effectiveHasLocation ? (values.location || qsTr("Weather")) : qsTr("No location set")
                    color: root.textColor
                    font.family: root.theme.popup.font.family
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    implicitWidth: editCityLbl.implicitWidth + 18
                    implicitHeight: 26
                    radius: 8
                    color: editCityMouse.containsMouse ? root.theme.colors.controlHover : root.theme.colors.control
                    border.width: 1
                    border.color: root.theme.colors.controlBorder

                    Text {
                        id: editCityLbl
                        anchors.centerIn: parent
                        text: drawerBody.editingCity ? qsTr("Done") : qsTr("Change City")
                        color: root.textColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: editCityMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            drawerBody.editingCity = !drawerBody.editingCity
                            drawerBody.cityError = ""
                            drawerBody.cityResults = []
                        }
                    }
                }
            }

            // Inline city search panel
            Rectangle {
                visible: drawerBody.editingCity
                Layout.fillWidth: true
                implicitHeight: citySearchCol.implicitHeight + 18
                radius: 12
                color: root.cardColor
                border.width: 1
                border.color: root.cardBorderColor

                ColumnLayout {
                    id: citySearchCol
                    anchors.fill: parent
                    anchors.margins: 9
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 8
                            color: root.theme.colors.control
                            border.width: 1
                            border.color: inlineCityInput.activeFocus ? root.accentColor : root.theme.colors.controlBorder

                            TextField {
                                id: inlineCityInput
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                background: null
                                placeholderText: qsTr("Search city (e.g. London, Tokyo)…")
                                placeholderTextColor: root.tertiaryColor
                                color: root.textColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 12
                                onAccepted: drawerBody.searchCityInline(text)
                            }
                        }

                        Rectangle {
                            implicitWidth: 68
                            implicitHeight: 30
                            radius: 8
                            color: root.accentColor

                            Text {
                                anchors.centerIn: parent
                                text: drawerBody.searchingCity ? "…" : qsTr("Search")
                                color: root.theme.colors.textOnAccent
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: drawerBody.searchCityInline(inlineCityInput.text)
                            }
                        }
                    }

                    Text {
                        visible: drawerBody.cityError !== ""
                        text: drawerBody.cityError
                        color: root.theme.colors.warning
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 11
                    }

                    Repeater {
                        model: drawerBody.cityResults
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 7
                            color: crMouse.containsMouse ? root.theme.colors.controlHover : "transparent"

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 8
                                text: modelData.label
                                color: root.textColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: crMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ControlBus.setWeatherLocation(modelData.label, modelData.lat, modelData.lon)
                                    drawerBody.editingCity = false
                                    drawerBody.cityResults = []
                                }
                            }
                        }
                    }
                }
            }

            // Stale data / offline / service-error banner (when cached data is shown, or when offline/errored)
            Rectangle {
                visible: (root.isStaleData || !root.effectiveReady)
                    && (root.effectiveHasLocation || root.isOfflineState)
                Layout.fillWidth: true
                implicitHeight: stateBannerCol.implicitHeight + 20
                radius: 14
                color: root.cardColor
                border.width: 1
                border.color: root.isOfflineState
                    ? Qt.alpha(root.theme.colors.warning, 0.45)
                    : (root.isServiceErrorState ? Qt.alpha(root.theme.colors.critical, 0.45) : root.cardBorderColor)

                RowLayout {
                    id: stateBannerCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 18
                        color: Qt.alpha(
                            root.isOfflineState ? root.theme.colors.warning
                            : (root.isServiceErrorState ? root.theme.colors.critical : root.accentColor),
                            0.14
                        )

                        Text {
                            anchors.centerIn: parent
                            text: root.isOfflineState ? "cloud_off"
                                : (root.isServiceErrorState ? "error_outline" : "sync")
                            color: root.isOfflineState ? root.theme.colors.warning
                                : (root.isServiceErrorState ? root.theme.colors.critical : root.accentColor)
                            font.family: root.theme.popup.iconFont.family
                            font.pixelSize: 20
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: {
                                if (root.isOfflineState) {
                                    return root.effectiveReady
                                        ? (root.customLastUpdated !== ""
                                            ? qsTr("Offline — showing cached data from %1").arg(root.customLastUpdated)
                                            : qsTr("Offline — showing cached data"))
                                        : qsTr("No internet connection")
                                }
                                if (root.isServiceErrorState) {
                                    return root.effectiveReady
                                        ? qsTr("Weather service unavailable — showing cached data")
                                        : qsTr("Weather service unavailable")
                                }
                                return qsTr("Loading weather…")
                            }
                            color: root.textColor
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: {
                                if (root.isOfflineState)
                                    return qsTr("An internet connection is required to retrieve weather information.")
                                if (root.isServiceErrorState)
                                    return root.customError !== "" ? root.customError : qsTr("Unable to fetch forecast right now. Try again shortly.")
                                return qsTr("Fetching the latest forecast for %1…").arg(values.location || ControlBus.weatherCity || qsTr("your location"))
                            }
                            color: root.secondaryColor
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 11
                        }
                    }

                    Rectangle {
                        visible: !root.isLoadingState
                        implicitWidth: retryLbl.implicitWidth + 20
                        implicitHeight: 28
                        radius: 8
                        color: retryMouse.containsMouse ? Qt.alpha(root.accentColor, 0.92) : root.accentColor

                        Text {
                            id: retryLbl
                            anchors.centerIn: parent
                            text: qsTr("Retry")
                            color: root.theme.colors.textOnAccent
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: retryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.retryWeather()
                        }
                    }
                }
            }

            // Empty state when no location is configured yet
            // (hidden while offline — the offline banner takes priority)
            Rectangle {
                visible: !root.effectiveHasLocation && !root.isOfflineState
                Layout.fillWidth: true
                implicitHeight: 64
                radius: 14
                color: root.cardColor
                border.width: 1
                border.color: root.cardBorderColor

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        text: "location_searching"
                        color: root.accentColor
                        font.family: root.theme.popup.iconFont.family
                        font.pixelSize: 22
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: qsTr("No weather location configured. Search and select your city above to load the forecast.")
                        color: root.secondaryColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 11
                    }
                }
            }

            // Top row: Hero card (left) + 2x3 Metrics card (right)
            RowLayout {
                visible: root.effectiveReady
                Layout.fillWidth: true
                spacing: 10

                // Hero current weather card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1.05
                    Layout.preferredHeight: 112
                    radius: 14
                    color: root.cardColor
                    border.width: 1
                    border.color: root.cardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        Text {
                            Layout.preferredWidth: 46
                            Layout.preferredHeight: 46
                            text: root.effectiveReady ? root.glyph(root.effectiveCondition) : "cloud"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: root.accentColor
                            font.family: root.theme.popup.iconFont.family
                            font.pixelSize: 42
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: root.effectiveReady ? (values.temp || "—") : (root.effectiveHasLocation ? "…" : qsTr("Set location"))
                                color: root.textColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 26
                                font.weight: Font.DemiBold
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                visible: root.effectiveReady
                                text: values.condition_text || ""
                                color: root.textColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                visible: root.effectiveReady
                                text: qsTr("Feels %1 · %2 / %3").arg(values.feelslike || "—").arg(values.max_temp || "—").arg(values.min_temp || "—")
                                color: root.tertiaryColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 10
                            }
                        }
                    }
                }

                // Right metrics card (2x3 circular icon chips)
                Rectangle {
                    visible: root.effectiveReady
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1.15
                    Layout.preferredHeight: 112
                    radius: 14
                    color: root.cardColor
                    border.width: 1
                    border.color: root.cardBorderColor

                    GridLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 6

                        Repeater {
                            model: [
                                { icon: "humidity_percentage", val: values.humidity || "—", lbl: qsTr("Humidity") },
                                { icon: "air", val: values.wind || "—", lbl: qsTr("Wind") },
                                { icon: "water_drop", val: values.chance_of_rain ?? values.rain_chance ?? values.precipitation_probability ?? "—", lbl: qsTr("Rain") },
                                { icon: "wb_sunny", val: values.uv ?? values.pressure ?? "—", lbl: values.uv !== undefined ? qsTr("UV") : qsTr("Pressure") },
                                { icon: "wb_twilight", val: values.sunrise ?? values.min_temp ?? "—", lbl: values.sunrise !== undefined ? qsTr("Sunrise") : qsTr("Low") },
                                { icon: "bedtime", val: values.sunset ?? values.max_temp ?? "—", lbl: values.sunset !== undefined ? qsTr("Sunset") : qsTr("High") }
                            ]

                            delegate: RowLayout {
                                id: metricItem
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 7

                                Rectangle {
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 24
                                    radius: 12
                                    color: Qt.alpha(root.accentColor, 0.14)

                                    Text {
                                        anchors.centerIn: parent
                                        text: metricItem.modelData.icon
                                        color: root.accentColor
                                        font.family: root.theme.popup.iconFont.family
                                        font.pixelSize: 13
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: -1

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: String(metricItem.modelData.val)
                                        color: root.textColor
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: metricItem.modelData.lbl
                                        color: root.tertiaryColor
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: 9
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Middle: "Next hours" with hourly strip + smooth gradient curve
            Rectangle {
                id: hourlyCard
                readonly property var hoursList: root.effectiveHourly.slice(0, 8)
                visible: root.effectiveReady && hoursList.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 118
                radius: 14
                color: root.cardColor
                border.width: 1
                border.color: root.cardBorderColor

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Text {
                        text: qsTr("Next hours")
                        color: root.textColor
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: hourlyCard.hoursList

                            delegate: Column {
                                id: hourCol
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 2

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: String(hourCol.modelData.temp ?? hourCol.modelData.temperature ?? "")
                                    color: root.textColor
                                    font.family: root.theme.popup.font.family
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.glyph(hourCol.modelData.condition ?? "default")
                                    color: root.accentColor
                                    font.family: root.theme.popup.iconFont.family
                                    font.pixelSize: 15
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.formatHourLabel(String(hourCol.modelData.time ?? hourCol.modelData.hour ?? hourCol.modelData.label ?? ""), hourCol.index)
                                    color: root.tertiaryColor
                                    font.family: root.theme.popup.font.family
                                    font.pixelSize: 9
                                }
                            }
                        }
                    }

                    Canvas {
                        id: hourCurve
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        onWidthChanged: requestPaint()
                        Connections {
                            target: forecast
                            function onReadyChanged() { hourCurve.requestPaint() }
                        }
                        Connections {
                            target: root
                            function onCustomReadyChanged() { hourCurve.requestPaint() }
                        }

                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            const list = hourlyCard.hoursList
                            if (!list || list.length < 2) return
                            const temps = list.map(h => parseFloat(String(h.temp ?? h.temperature ?? "0").replace(/[^0-9.-]/g, "")) || 0)
                            const minT = Math.min(...temps)
                            const maxT = Math.max(...temps)
                            const span = Math.max(1, maxT - minT)
                            const padY = 4
                            const pts = temps.map((t, i) => ({
                                x: (i / (temps.length - 1)) * width,
                                y: padY + (1 - (t - minT) / span) * (height - padY * 2)
                            }))

                            ctx.beginPath()
                            ctx.moveTo(pts[0].x, pts[0].y)
                            for (let i = 0; i < pts.length - 1; i++) {
                                const mx = (pts[i].x + pts[i + 1].x) / 2
                                const my = (pts[i].y + pts[i + 1].y) / 2
                                ctx.quadraticCurveTo(pts[i].x, pts[i].y, mx, my)
                            }
                            ctx.lineTo(pts[pts.length - 1].x, pts[pts.length - 1].y)

                            ctx.strokeStyle = root.textColor
                            ctx.lineWidth = 1.6
                            ctx.stroke()

                            ctx.lineTo(width, height)
                            ctx.lineTo(0, height)
                            ctx.closePath()
                            const grad = ctx.createLinearGradient(0, 0, 0, height)
                            grad.addColorStop(0, Qt.alpha(root.accentColor, 0.32))
                            grad.addColorStop(1, "transparent")
                            ctx.fillStyle = grad
                            ctx.fill()
                        }
                    }
                }
            }

            // Bottom: Horizontal 5-day forecast strip with range bars
            RowLayout {
                id: forecastRow
                readonly property var daysList: root.effectiveDays.slice(0, 5)
                visible: root.effectiveReady && daysList.length > 0
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: forecastRow.daysList

                    delegate: Rectangle {
                        id: dayCard
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 82
                        radius: 12
                        color: root.cardColor
                        border.width: 1
                        border.color: root.cardBorderColor

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 14
                            spacing: 4

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: {
                                    if (dayCard.index === 0)
                                        return qsTr("Today")
                                    if (dayCard.index === 1)
                                        return qsTr("Tomorrow")
                                    const dt = new Date(Date.now() + dayCard.index * 86400000)
                                    return Qt.formatDate(dt, "ddd, d")
                                }
                                color: root.secondaryColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.glyph(dayCard.modelData.condition ?? "default")
                                color: root.accentColor
                                font.family: root.theme.popup.iconFont.family
                                font.pixelSize: 18
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: {
                                    const hi = parseFloat(String(dayCard.modelData.max_temp ?? dayCard.modelData.high ?? "0"))
                                    const lo = parseFloat(String(dayCard.modelData.min_temp ?? dayCard.modelData.low ?? "0"))
                                    return `${Math.round(hi)}° / ${Math.round(lo)}°`
                                }
                                color: root.textColor
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                            Rectangle {
                                width: parent.width
                                height: 3
                                radius: 1.5
                                color: Qt.alpha(root.textColor, 0.14)

                                Rectangle {
                                    x: parent.width * 0.15
                                    width: parent.width * 0.65
                                    height: parent.height
                                    radius: 1.5
                                    color: root.accentColor
                                }
                            }
                        }
                    }
                }
            }
        }
        }
    }
}
