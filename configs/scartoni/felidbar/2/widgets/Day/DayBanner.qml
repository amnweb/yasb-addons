pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "../../themes/ColorSchemes"

Button {
    id: card
    required property var forecast
    required property var settings
    required property string description
    property bool overview: true
    readonly property var values: forecast.values
    readonly property var today: forecast.days[0] ?? ({})
    readonly property string condition: forecast.condition ?? ""
    readonly property bool night: condition.endsWith("Night")
    readonly property bool wet: /rain|drizzle|thunder|snow/i.test(condition)
    readonly property bool twilight: {
        const at = forecast.current.time ?? ""
        const minutes = value => Number(value.slice(11, 13)) * 60 + Number(value.slice(14, 16))
        return at.length >= 16 && [today.sunrise, today.sunset].some(value =>
            typeof value === "string" && value.length >= 16 && Math.abs(minutes(at) - minutes(value)) < 65)
    }
    readonly property color base: Qt.tint(settings.popupColor, Qt.alpha(settings.currentWeatherColor, 0.19))
    readonly property color ink: settings.popupTextColor
    implicitHeight: 94
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    enabled: overview
    Accessible.name: [location.text, temperature.text, range.text, summary.text, link.text].filter(Boolean).join(", ")
    HoverHandler { cursorShape: card.overview ? Qt.PointingHandCursor : Qt.ArrowCursor }

    background: Canvas {
        readonly property color surface: card.base
        readonly property string sky: card.condition + (card.twilight ? "twilight" : "")
        onSurfaceChanged: requestPaint()
        onSkyChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.beginPath()
            ctx.roundedRect(0, 0, width, height, 18, 18)
            ctx.clip()
            ctx.scale(width / 336, height / 94)
            const warm = card.twilight && !card.wet
            const horizon = warm ? "#f39880" : card.night ? "#59548c" : card.wet ? "#879baa" : "#9acbe9"
            const gradient = ctx.createLinearGradient(0, 0, 0, 90)
            gradient.addColorStop(0, card.night ? "#202447" : warm ? "#455887" : "#446994")
            gradient.addColorStop(0.74, horizon)
            gradient.addColorStop(1, surface)
            ctx.fillStyle = gradient
            ctx.fillRect(0, 0, 336, 94)
            function disc(x, y, radius, color) {
                ctx.beginPath()
                ctx.arc(x, y, radius, 0, Math.PI * 2)
                ctx.fillStyle = color
                ctx.fill()
            }
            if (card.night) {
                for (let i = 0; i < 14; ++i)
                    disc(178 + i * 37 % 150, 7 + i * 19 % 43, i % 2 ? 1 : 0.6, "#dce3fc")
            }
            if (!card.wet && card.condition !== "") {
                const y = warm ? 49 : 32
                const light = card.night ? "#e0e7ff" : "#ffe1a9"
                disc(256, y, 42, Qt.alpha(light, 0.13))
                disc(256, y, 33, Qt.alpha(light, 0.24))
                disc(256, y, warm ? 26 : 19, light)
            }
            if (card.wet || /cloud|fog/i.test(card.condition)) {
                ctx.lineCap = "round"
                ctx.strokeStyle = card.wet ? "#ced8eb" : "#ffe4cf"
                ctx.lineWidth = card.wet ? 7 : 3
                for (const line of [[195, 25, 232], [278, 37, 316], [213, 43, 242], [264, 20, 293]]) {
                    ctx.beginPath()
                    ctx.moveTo(line[0], line[1])
                    ctx.lineTo(line[2], line[1])
                    ctx.stroke()
                }
                if (card.wet) {
                    ctx.lineWidth = 1.5
                    for (let i = 0; i < 13; ++i) {
                        const x = 208 + i * 9, y = 44 + i * 11 % 14
                        ctx.beginPath()
                        ctx.moveTo(x, y)
                        ctx.lineTo(x - 3, y + 6)
                        ctx.stroke()
                    }
                }
            }
            for (let i = 0; i < 4; ++i) {
                ctx.beginPath()
                ctx.moveTo(0, 94)
                for (let x = 0; x <= 336; x += 4)
                    ctx.lineTo(x, 60 + i * 8 + 6 * Math.sin(x / 21 + i * 2) + 4 * Math.cos(x / 36 + i) - Math.max(x - 290, 0) * 0.24)
                ctx.lineTo(336, 94)
                ctx.fillStyle = Qt.tint(horizon, Qt.alpha(surface, 0.37 + i * 0.20))
                ctx.fill()
            }
            const fade = ctx.createLinearGradient(135, 0, 228, 0)
            fade.addColorStop(0, surface)
            fade.addColorStop(1, Qt.alpha(surface, 0))
            ctx.fillStyle = fade
            ctx.fillRect(0, 0, 336, 94)
            const bottom = ctx.createLinearGradient(0, 48, 0, 84)
            bottom.addColorStop(0, Qt.alpha(surface, 0))
            bottom.addColorStop(1, Qt.alpha(surface, 0.94))
            ctx.fillStyle = bottom
            ctx.fillRect(0, 0, 336, 94)
        }
    }
    contentItem: Item {
        component Caption: Text {
            textFormat: Text.PlainText
            font: card.settings.popupFont
            color: card.ink
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            height: 20
        }
        Caption {
            x: 14; y: 10
            visible: card.overview
            text: "\uf1db"
            font.family: card.settings.popupIconFont.family
            font.pixelSize: 16
        }
        Caption {
            id: location
            x: card.overview ? 34 : 15
            y: 10
            width: parent.width * 0.61 - x
            text: card.overview ? card.forecast.location.name || ColorSchemes.translate("weather.title")
                : ColorSchemes.translate("weather.feelsLikeTemperature").arg(card.values.feelslike ?? "—")
            font.weight: Font.DemiBold
        }
        Caption {
            id: temperature
            x: 14; y: 27; height: 42
            text: card.forecast.ready ? (card.values.temp ?? "—").replace(/[FC]$/, "") : ""
            font.pixelSize: 34
            font.weight: Font.DemiBold
        }
        Caption {
            id: range
            x: temperature.x + temperature.width + 12
            y: 39
            text: card.forecast.ready ? "↑ " + (card.values.max_temp ?? "—").replace(/[FC]$/, "")
                + "   ↓ " + (card.values.min_temp ?? "—").replace(/[FC]$/, "") : ""
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            width: Math.max(0, parent.width * 0.62 - x)
        }
        Caption {
            id: summary
            x: 15; y: 66
            width: parent.width - 36 - (link.visible ? link.width : 0)
            text: card.forecast.ready ? card.description : !card.forecast.hasLocation ? ""
                : ColorSchemes.translate(card.forecast.loading ? "weather.loadingForecast" : "weather.forecastUnavailable")
        }
        Caption {
            id: link
            anchors.right: parent.right
            anchors.rightMargin: 15
            y: 66
            visible: card.overview
            text: visible ? ColorSchemes.translate(card.forecast.hasLocation ? "day.viewForecast" : "weather.setLocation") : ""
            font.weight: Font.DemiBold
            font.underline: card.hovered || card.visualFocus
        }
    }
}
