pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import "Sky.js" as Sky
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

// The temperature on the bar; now, the next hours and the week in its panel
Item {
    id: weather
    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property string look: Sky.look(forecast.condition, forecast.current.weatherCode)
    readonly property var today: forecast.days[0] ?? ({})
    property bool choosing: false
    readonly property bool picking: choosing || !forecast.hasLocation

    function whole(value: var): string { return Number.isFinite(value) ? `${Math.round(value)}°` : "–" }
    function skyName(code: var): string { const name = Sky.name(code); return name ? Strings.tr(name) : "" }
    readonly property alias service: forecast
    function openPanel(from) {
        panel.stand = from ?? weather
        if (!panel.visible) { choosing = false; hours.contentX = 0 }
        panel.toggle()
        if (picking && !panel.closing) choose()
    }
    function choose() {
        choosing = true
        field.clear()
        Qt.callLater(() => field.forceActiveFocus())
    }
    function pick(place) {
        forecast.setLocation(place)
        choosing = false
    }

    WeatherForecast {
        id: forecast
        locationId: "weather"
        units: Qt.locale().measurementSystem === Locale.ImperialUSSystem ? "imperial" : "metric"
        forecastDays: 7
        hideDecimal: true
        // Under a full-screen app it keeps what it has. Afterwards an old forecast is read anew at once.
        updateInterval: weather.bar.asleep ? 86400000 : 3600000
        timeFormat: weather.bar.prefs?.clock12 ? "12h" : "24h"
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: forecast.ready ? `${Strings.tr("Weather")}, ${forecast.location.name}, ${whole(forecast.current.temperature)}, ${skyName(forecast.current.weatherCode)}` : Strings.tr("Weather")
    Accessible.onPressAction: openPanel()
    Keys.onReturnPressed: openPanel()
    Keys.onSpacePressed: openPanel()
    Component.onDestruction: panel.hide()

    Row {
        id: row
        height: parent.height
        spacing: 5
        // In the colour of the other signs of the bar. The coloured pictures are in the panel.
        Glass.Symbol { anchors.verticalCenter: parent.verticalCenter; text: Sky.glyph(forecast.ready ? weather.look : "partly-day"); size: 18; color: weather.theme.colors.text; opacity: forecast.ready ? 1 : 0.5 }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== "" && !weather.bar.vertical
            text: forecast.ready ? weather.whole(forecast.current.temperature) : ""
            color: weather.theme.colors.text
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.LeftButton ? weather.openPanel() : weather.bar.showWidgetMenu(weather, "Weather")
    }

    component Words: Glass.PanelText { theme: weather.theme }
    component Card: Rectangle {
        Layout.fillWidth: true
        radius: 16
        color: Qt.alpha("#ffffff", 0.055)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.09)
    }
    component Reading: ColumnLayout {
        id: reading
        property string glyph
        property string value
        property string text
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 1
        Glass.Symbol { Layout.alignment: Qt.AlignHCenter; text: reading.glyph; size: 18; color: weather.theme.colors.textSecondary }
        Words { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: reading.value; font.weight: Font.DemiBold }
        Words { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: reading.text; size: 11; rank: 2 }
    }

    Glass.GlassPanel {
        id: panel
        owner: weather
        title: Strings.tr("Weather")
        width: 360
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 2
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Words { Layout.fillWidth: true; text: weather.picking ? Strings.tr("Choose a place") : forecast.location.name ?? ""; size: 16; font.weight: Font.DemiBold }
                Words { Layout.fillWidth: true; visible: !weather.picking && text !== ""; text: forecast.location.region ?? ""; size: 11; rank: 2 }
            }
            Glass.SymbolButton { systemReducedMotion: weather.reducedMotion; visible: !weather.picking; enabled: !forecast.loading; glyph: "\ue5d5"; tip: Strings.tr("Refresh"); onClicked: forecast.refresh() }
            Glass.SymbolButton { systemReducedMotion: weather.reducedMotion; visible: !weather.picking; glyph: "\uf1db"; tip: Strings.tr("Change place"); onClicked: weather.choose() }
            Glass.SymbolButton { systemReducedMotion: weather.reducedMotion; visible: weather.picking && forecast.hasLocation; glyph: "\ue5cd"; tip: Strings.tr("Cancel"); onClicked: weather.choosing = false }
        }

        // The place
        ColumnLayout {
            Layout.fillWidth: true
            visible: weather.picking
            spacing: 6
            TextField {
                id: field
                property bool opticalHover: true
                property real opticalCornerRadius: 13
                Layout.fillWidth: true
                implicitHeight: 38
                leftPadding: 14
                verticalAlignment: TextInput.AlignVCenter
                color: weather.theme.colors.text
                placeholderText: Strings.tr("City or district")
                placeholderTextColor: weather.theme.colors.textTertiary
                Accessible.name: placeholderText
                background: Rectangle {
                    radius: 13
                    color: Qt.alpha("#ffffff", 0.065)
                    border.width: field.activeFocus ? 1.5 : 1
                    border.color: Qt.alpha("#ffffff", field.activeFocus ? 0.35 : 0.115)
                }
                onTextChanged: forecast.search(text)
                onAccepted: if (forecast.searchResults.length > 0) weather.pick(forecast.searchResults[0])
            }
            Repeater {
                model: field.text.trim() === "" ? [] : forecast.searchResults.slice(0, 6)
                Glass.GlassAction {
                    id: place
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    quiet: true
                    opticalCornerRadius: 13
                    systemReducedMotion: weather.reducedMotion
                    Accessible.name: [modelData.name, modelData.region].filter(part => part).join(", ")
                    onClicked: weather.pick(modelData)
                    contentItem: ColumnLayout {
                        spacing: 0
                        Words { Layout.fillWidth: true; text: place.modelData.name }
                        Words { Layout.fillWidth: true; text: place.modelData.region; size: 11; rank: 2 }
                    }
                }
            }
            Words {
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                rank: 2; size: 12
                visible: field.text.trim() === "" || forecast.searchResults.length === 0
                text: field.text.trim() === "" ? Strings.tr("Type its name and pick it from the list") : forecast.searching ? Strings.tr("Searching…")
                    : forecast.searchError !== "" ? Strings.tr("Could not search. Check the internet connection.") : Strings.tr("No place found")
            }
        }

        Words {
            Layout.fillWidth: true
            Layout.topMargin: 24
            Layout.bottomMargin: 24
            visible: !weather.picking && !forecast.ready
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            rank: 1
            text: forecast.error !== "" ? Strings.tr("Could not get the weather. Check the internet connection.") : Strings.tr("Getting the weather…")
        }

        // The forecast
        ColumnLayout {
            Layout.fillWidth: true
            visible: !weather.picking && forecast.ready
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                SkyIcon { name: weather.look; size: 72 }
                Words { text: weather.whole(forecast.current.temperature); size: 50; font.weight: Font.Light }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Words { Layout.fillWidth: true; text: weather.skyName(forecast.current.weatherCode); size: 14; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2 }
                    Words { Layout.fillWidth: true; text: `↑ ${weather.whole(weather.today.high)}   ↓ ${weather.whole(weather.today.low)}`; rank: 1 }
                    Words { Layout.fillWidth: true; text: Strings.tr("Feels like %1").arg(weather.whole(forecast.current.feelsLike)); rank: 1; size: 12 }
                }
            }
            Card {
                id: hourCard
                readonly property bool wet: forecast.upcoming.slice(0, 24).some(hour => hour.precipitationChance >= 10)
                implicitHeight: wet ? 104 : 88
                Flickable {
                    id: hours
                    anchors.fill: parent
                    anchors.margins: 1
                    contentWidth: hourRow.width + 12
                    clip: true
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    // The wheel moves the hours sideways
                    WheelHandler { onWheel: event => hours.contentX = Math.max(0, Math.min(hours.contentWidth - hours.width, hours.contentX - (event.angleDelta.y || event.angleDelta.x) * 0.9)) }
                    Row {
                        id: hourRow
                        x: 6
                        height: parent.height
                        Repeater {
                            model: forecast.upcoming.slice(0, 24)
                            Column {
                                id: hour
                                required property var modelData
                                readonly property string look: Sky.look(modelData.condition, modelData.weatherCode)
                                width: 52
                                anchors.verticalCenter: parent?.verticalCenter
                                spacing: 3
                                Words { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: hour.modelData.now ? Strings.tr("Now") : hour.modelData.timeText; size: 11; rank: hour.modelData.now ? 0 : 2 }
                                SkyIcon { anchors.horizontalCenter: parent.horizontalCenter; name: hour.look; size: 28 }
                                Words { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: weather.whole(hour.modelData.temperature); font.weight: Font.DemiBold }
                                // Kept as an empty line, so all hours stand level
                                Text { width: parent.width; visible: hourCard.wet; horizontalAlignment: Text.AlignHCenter; text: hour.modelData.precipitationChance >= 10 ? Strings.tr("%1%").arg(Math.round(hour.modelData.precipitationChance)) : " "; color: "#add5ff"; font.pixelSize: 11; font.family: weather.theme.popup.font.family }
                            }
                        }
                    }
                }
            }
            Card {
                id: week
                readonly property var lows: forecast.days.map(day => day.low).filter(Number.isFinite)
                readonly property var highs: forecast.days.map(day => day.high).filter(Number.isFinite)
                readonly property real low: Math.min(...lows)
                readonly property real span: Math.max(1, Math.max(...highs) - low)
                implicitHeight: dayColumn.implicitHeight + 16
                // "Today" is a long word in some languages
                readonly property real nameWidth: Math.max(56, Math.ceil(todayWord.advanceWidth) + 2)
                TextMetrics { id: todayWord; text: Strings.tr("Today"); font.family: weather.theme.popup.font.family; font.pixelSize: 13 }
                ColumnLayout {
                    id: dayColumn
                    x: 14; y: 8
                    width: parent.width - 28
                    spacing: 0
                    Repeater {
                        model: forecast.days
                        RowLayout {
                            id: day
                            required property var modelData
                            required property int index
                            readonly property string look: Sky.look(modelData.condition, modelData.weatherCode)
                            Layout.fillWidth: true
                            implicitHeight: 29
                            spacing: 8
                            Words { Layout.preferredWidth: week.nameWidth; text: day.index === 0 ? Strings.tr("Today") : Qt.locale().dayName(day.modelData.weekday, Locale.ShortFormat) }
                            SkyIcon { name: day.look; size: 24 }
                            Text { Layout.preferredWidth: 32; text: day.modelData.precipitationChance >= 10 ? Strings.tr("%1%").arg(Math.round(day.modelData.precipitationChance)) : ""; color: "#add5ff"; font.pixelSize: 11; font.family: weather.theme.popup.font.family }
                            Words { Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight; text: weather.whole(day.modelData.low); rank: 1 }
                            Rectangle {
                                id: rail
                                Layout.fillWidth: true
                                implicitHeight: 5
                                radius: 2.5
                                color: Qt.alpha("#ffffff", 0.10)
                                // The colours belong to the week's whole range, each day shows its part of it
                                Item {
                                    x: rail.width * (day.modelData.low - week.low) / week.span
                                    width: Math.max(5, rail.width * (day.modelData.high - day.modelData.low) / week.span)
                                    height: 5
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 2.5
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0; color: week.shade((day.modelData.low - week.low) / week.span) }
                                            GradientStop { position: 1; color: week.shade((day.modelData.high - week.low) / week.span) }
                                        }
                                    }
                                }
                            }
                            Words { Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight; text: weather.whole(day.modelData.high); font.weight: Font.DemiBold }
                        }
                    }
                }
                function shade(at: real): color {
                    const cold = Qt.color("#6db4ff"), warm = Qt.color("#ffc46b")
                    return Qt.rgba(cold.r + (warm.r - cold.r) * at, cold.g + (warm.g - cold.g) * at, cold.b + (warm.b - cold.b) * at, 1)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Reading { glyph: "\uf87e"; value: Number.isFinite(forecast.current.humidity) ? Strings.tr("%1%").arg(Math.round(forecast.current.humidity)) : "–"; text: Strings.tr("Humidity") }
                Reading { glyph: "\uefd8"; value: Number.isFinite(forecast.current.windSpeed) ? `${Math.round(forecast.current.windSpeed)} ${forecast.units === "imperial" ? "mph" : "km/h"}` : "–"; text: Strings.tr("Wind") }
                Reading { glyph: "\ue81a"; value: weather.today.sunriseText ?? "–"; text: Strings.tr("Sunrise") }
                Reading { glyph: "\ue1c6"; value: weather.today.sunsetText ?? "–"; text: Strings.tr("Sunset") }
            }
        }
    }
}
