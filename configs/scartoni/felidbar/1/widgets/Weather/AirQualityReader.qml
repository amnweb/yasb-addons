pragma ComponentBehavior: Bound

import QtQuick
import "../../themes/ColorSchemes"
import "AirQuality.js" as AirQuality

QtObject {
    id: airQuality

    required property string key
    required property bool shown
    required property QtObject settings

    function aqiLevel(value: var): string {
        if (!Number.isFinite(value))
            return ""
        return value <= 50 ? ColorSchemes.translate("weather.good") : value <= 100 ? ColorSchemes.translate("weather.aqiModerate")
            : value <= 150 ? ColorSchemes.translate("weather.unhealthyForSensitiveGroups") : value <= 200 ? ColorSchemes.translate("weather.unhealthy")
            : value <= 300 ? ColorSchemes.translate("weather.veryUnhealthy") : ColorSchemes.translate("weather.hazardous")
    }

    readonly property bool brazilian: ColorSchemes.language === "pt-BR"
    readonly property bool stale: current !== null && now - current.receivedAt >= 3600000
    readonly property bool usable: current !== null && now - current.receivedAt < 21600000
        && now - current.sampledAt < 21600000
    readonly property var index: !usable ? null : brazilian ? current.brazil?.value ?? null : current.us
    readonly property string level: index === null ? "" : brazilian
        ? ColorSchemes.translate("weather." + AirQuality.brazilLevel(index)) : aqiLevel(index)
    readonly property color tone: index === null ? settings.accentColor
        : index <= (brazilian ? 40 : 50) ? settings.moistureColor
        : index <= (brazilian ? 80 : 100) ? settings.warmColor : settings.heatColor
    property double now: Date.now()
    property var current: null
    property var request: null
    property var cache: new Map()
    property double attemptedAt: 0
    property double fetchedAt: 0
    property bool failed: false

    readonly property Timer refreshTimer: Timer {
        interval: 60000
        running: airQuality.shown
        repeat: true
        onTriggered: airQuality.fetch()
    }
    readonly property Timer requestTimeout: Timer {
        interval: 15000
        onTriggered: {
            const xhr = airQuality.request
            airQuality.request = null
            xhr?.abort()
            airQuality.failed = true
        }
    }

    Component.onDestruction: {
        const pending = request
        request = null
        pending?.abort()
    }
    onShownChanged: { if (shown) fetch() }
    onKeyChanged: {
        const old = request
        request = null
        requestTimeout.stop()
        old?.abort()
        current = cache.get(key) ?? null
        attemptedAt = 0
        fetchedAt = current?.receivedAt ?? 0
        failed = false
        if (shown)
            fetch()
    }

    function fetch(force = false) {
        const now = Date.now()
        airQuality.now = now
        if (key === "" || request || (!force && (now - fetchedAt < 3600000 || now - attemptedAt < 60000)))
            return
        const coords = key.split(",")
        const xhr = new XMLHttpRequest()
        request = xhr
        attemptedAt = now
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || request !== xhr)
                return
            request = null
            requestTimeout.stop()
            if (xhr.status !== 200) {
                failed = true
                return
            }
            try {
                const result = AirQuality.fromResponse(JSON.parse(xhr.responseText), Date.now())
                if (result && (result.us !== null || result.brazil !== null)) {
                    current = result
                    fetchedAt = result.receivedAt
                    failed = false
                    cache.delete(key)
                    cache.set(key, result)
                    if (cache.size > 8)
                        cache.delete(cache.keys().next().value)
                } else {
                    failed = true
                }
            } catch (error) {
                failed = true
            }
        }
        xhr.open("GET", "https://air-quality-api.open-meteo.com/v1/air-quality"
            + `?latitude=${encodeURIComponent(coords[0])}&longitude=${encodeURIComponent(coords[1])}`
            + "&current=us_aqi,pm2_5,pm10&hourly=pm10,pm2_5,ozone,carbon_monoxide,nitrogen_dioxide,sulphur_dioxide"
            + "&past_days=2&forecast_days=1&timezone=auto")
        requestTimeout.restart()
        xhr.send()
    }
}
