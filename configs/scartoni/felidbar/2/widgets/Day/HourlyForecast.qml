pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../themes/ColorSchemes"
import "ForecastMath.js" as ForecastMath

Item {
    id: hourly

    required property var settings
    required property var hours
    required property Component hourDelegate
    readonly property int firstVisibleHour: hourWidth > 0 ? Math.floor((hourlyFlick.contentX + 0.5) / hourWidth) : 0
    readonly property real plotHeight: hourlyFlick.height

    function resetScroll() {
        hourlyFlick.contentX = 0
        wheelRest = 0
    }

    // What the graph shows: temperature, rain or snow
    property string metric: "temperature"
    readonly property bool chances: metric !== "temperature"
    // As many whole hours as fit, sharing the width
    readonly property real hourWidth: {
        const width = hourlyFlick.width
        return width / Math.max(1, Math.floor(width / hourly.settings.hourWidth))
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
    Layout.leftMargin: hourly.settings.panelInset
    Layout.rightMargin: hourly.settings.panelInset
    Layout.topMargin: 18
    Layout.bottomMargin: 10
    implicitHeight: metrics.y + metrics.height + hourlyCaption.implicitHeight + 10 + 149
    visible: hourly.settings.showHourly && hours.length > 0

    Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        id: hourlyCaption
        anchors.top: metrics.bottom
        anchors.topMargin: 4
        width: parent.width
        wrapMode: Text.Wrap
        text: ColorSchemes.translate(hourly.metric === "temperature" ? "weather.hourlyPrecipitationLegend"
            : hourly.metric === "rain" ? "weather.hourlyRainLegend" : "weather.hourlySnowLegend")
        font: hourly.settings.popupSmallFont
        color: hourly.settings.popupSecondaryTextColor
    }

    Row {
        id: metrics

        anchors.right: parent.right
        y: width + hourNavigation.width + 4 > parent.width ? hourNavigation.height + 4 : 0
        spacing: 4

        Repeater {
            model: [["temperature", ColorSchemes.translate("weather.temperature")], ["rain", ColorSchemes.translate("weather.rain")], ["snow", ColorSchemes.translate("weather.snow")]]

            delegate: WeatherActionButton {
                settings: hourly.settings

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

        WeatherActionButton {
            settings: hourly.settings
            text: "\ue5cb"
            font.family: hourly.settings.popupIconFont.family
            implicitHeight: 30
            enabled: hourlyFlick.contentX > 0
            Accessible.name: ColorSchemes.translate("weather.previousHours")
            onClicked: hourly.scrollTo((hourlyFlick.contentX - hourlyFlick.width) / hourly.hourWidth)
        }
        WeatherActionButton {
            settings: hourly.settings
            text: "\ue5cc"
            font.family: hourly.settings.popupIconFont.family
            implicitHeight: 30
            enabled: hourlyFlick.contentX + hourlyFlick.width < hourlyFlick.contentWidth - 1
            Accessible.name: ColorSchemes.translate("weather.nextHours")
            onClicked: hourly.scrollTo((hourlyFlick.contentX + hourlyFlick.width) / hourly.hourWidth)
        }
    }

    Rectangle {
        anchors.fill: hourlyFlick
        radius: 16
        color: hourly.settings.popupCardColor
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

                    GradientStop { position: 0; color: Qt.alpha(hourly.settings.coldColor, 0.45) }
                    GradientStop { position: 1; color: Qt.alpha(hourly.settings.coldColor, 0) }
                }

                PathSvg { path: hourly.paths.area }
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(hourly.settings.coldColor, 0.75)
                strokeWidth: 1.5

                PathSvg { path: hourly.paths.line }
            }
        }

        Repeater {
            model: hourly.hours

            delegate: hourly.hourDelegate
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
