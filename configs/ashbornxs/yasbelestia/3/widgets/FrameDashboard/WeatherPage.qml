pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb.Common
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../FrameWelcome"

// Weather: now with its details, the next hours as a curve, and the next days with their range
ColumnLayout {
    id: weatherTab

    // FrameDashboard, which holds the settings and services this page reads
    required property var dashboard
    readonly property var forecast: dashboard.services.forecast

    component Card: Rectangle {
        color: weatherTab.dashboard.cardColor
        radius: weatherTab.dashboard.cardRadius
    }

    component Label: Text {
        color: weatherTab.dashboard.textColor
        font.family: weatherTab.dashboard.font.family
        font.pixelSize: weatherTab.dashboard.font.pixelSize
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    // Every other hour, so the 8 columns have room
    readonly property var hours: forecast.upcoming.filter((hour, index) => index % 2 === 0).slice(0, 8)
    readonly property var temps: hours.map(hour => hour.temperature ?? 0)
    readonly property real coolest: temps.length ? Math.min(...temps) : 0
    readonly property real warmest: temps.length ? Math.max(...temps) : 0
    readonly property real weekLow: forecast.days.length ? Math.min(...forecast.days.map(day => day.low ?? 0)) : 0
    readonly property real weekHigh: forecast.days.length ? Math.max(...forecast.days.map(day => day.high ?? 0)) : 1

    spacing: dashboard.spacing

    RowLayout {
        spacing: dashboard.spacing

        // Now
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 420
            implicitHeight: nowRow.implicitHeight + 36

            RowLayout {
                id: nowRow

                anchors.fill: parent
                anchors.margins: 18
                spacing: 18

                Image {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: 96
                    Layout.preferredHeight: 96
                    source: dashboard.picture(forecast.condition)
                    sourceSize: Qt.size(96, 96)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    RowLayout {
                        visible: !placeField.visible
                        spacing: 4

                        Text {
                            text: "location_on"
                            color: dashboard.tertiaryColor
                            font.family: dashboard.iconFont.family
                            font.pixelSize: 14
                        }

                        Label {
                            Layout.maximumWidth: 240
                            text: forecast.values?.location ?? qsTr("Choose a place")
                            color: dashboard.secondaryColor
                            elide: Text.ElideRight
                        }

                        // Changes the place here, as the guide's settings do
                        Text {
                            text: "edit"
                            color: editHover.hovered ? dashboard.textColor : dashboard.tertiaryColor
                            font.family: dashboard.iconFont.family
                            font.pixelSize: 14
                            Accessible.role: Accessible.Button
                            Accessible.name: qsTr("Change the place")

                            HoverHandler {
                                id: editHover
                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: {
                                    // Pinned and focused, so the field takes the keys
                                    dashboard.open(true)
                                    placeField.text = ""
                                    placeField.visible = true
                                    placeField.forceActiveFocus()
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }

                    // Searches as the user types (the service waits for a pause); leaving it closes it
                    TextField {
                        id: placeField

                        Layout.fillWidth: true
                        visible: false
                        leftPadding: 12
                        rightPadding: 12
                        topPadding: 6
                        bottomPadding: 6
                        topInset: 0
                        bottomInset: 0
                        leftInset: 0
                        rightInset: 0
                        placeholderText: qsTr("Search a place")
                        placeholderTextColor: dashboard.tertiaryColor
                        color: dashboard.textColor
                        font.family: dashboard.font.family
                        font.pixelSize: 13
                        background: Rectangle {
                            radius: height / 2
                            color: dashboard.trackColor
                        }
                        onTextEdited: forecast.search(text)
                        onActiveFocusChanged: if (!activeFocus) visible = false
                        Keys.onEscapePressed: visible = false
                    }

                    ListView {
                        Layout.fillWidth: true
                        implicitHeight: Math.min(contentHeight, 96)
                        visible: placeField.visible && placeField.text.length >= 2
                        clip: true
                        model: forecast.searchResults ?? []

                        delegate: Rectangle {
                            id: placeResult

                            required property var modelData

                            width: ListView.view.width
                            implicitHeight: 28
                            radius: 8
                            color: placeHover.hovered ? dashboard.trackColor : "transparent"

                            Label {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: placeResult.modelData.name + " · " + placeResult.modelData.region
                                elide: Text.ElideRight
                            }
                            HoverHandler {
                                id: placeHover
                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: {
                                    forecast.setLocation(placeResult.modelData)
                                    placeField.visible = false
                                }
                            }
                        }
                    }

                    Label {
                        text: forecast.ready ? forecast.values.temp : "--"
                        font.pixelSize: 52
                        font.weight: 700
                    }

                    Label {
                        Layout.fillWidth: true
                        text: forecast.values?.condition_text ?? ""
                        font.pixelSize: 15
                        font.weight: 600
                    }

                    Label {
                        Layout.fillWidth: true
                        visible: forecast.ready
                        text: qsTr("Feels like %1 · %2 / %3").arg(forecast.values?.feelslike ?? "")
                            .arg(forecast.values?.max_temp ?? "").arg(forecast.values?.min_temp ?? "")
                        color: dashboard.tertiaryColor
                    }
                }
            }
        }

        // The details, each with its icon
        Card {
            Layout.fillHeight: true
            Layout.preferredWidth: 320
            implicitHeight: details.implicitHeight + 36

            GridLayout {
                id: details

                anchors.fill: parent
                anchors.margins: 18
                columns: 2
                rowSpacing: 12
                columnSpacing: 12

                Repeater {
                    model: forecast.ready ? [
                        { glyph: "humidity_percentage", name: qsTr("Humidity"), value: forecast.values.humidity },
                        { glyph: "air", name: qsTr("Wind"), value: forecast.values.wind },
                        { glyph: "umbrella", name: qsTr("Rain"), value: forecast.values.rain_chance },
                        { glyph: "wb_sunny", name: qsTr("UV"), value: forecast.values.uv },
                        { glyph: "wb_twilight", name: qsTr("Sunrise"), value: forecast.values.sunrise },
                        { glyph: "bedtime", name: qsTr("Sunset"), value: forecast.values.sunset }
                    ] : []

                    delegate: RowLayout {
                        id: detail

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            implicitWidth: 34
                            implicitHeight: 34
                            radius: 17
                            color: Qt.alpha(dashboard.accentColor, 0.15)

                            Text {
                                anchors.centerIn: parent
                                text: detail.modelData.glyph
                                color: dashboard.accentColor
                                font.family: dashboard.iconFont.family
                                font.pixelSize: 18
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Label {
                                Layout.fillWidth: true
                                text: detail.modelData.value ?? "--"
                                font.pixelSize: 13
                                font.weight: 600
                            }

                            Label {
                                text: detail.modelData.name
                                color: dashboard.tertiaryColor
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }
    }

    // The next 16 hours, every other one: a curve of the temperature over each hour's time, picture and value
    Card {
        Layout.fillWidth: true
        implicitHeight: hourColumn.implicitHeight + 32

        ColumnLayout {
            id: hourColumn

            anchors.fill: parent
            anchors.margins: 16
            spacing: 6

            Label {
                text: qsTr("Next hours")
                font.pixelSize: 13
                font.weight: 600
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                Repeater {
                    model: weatherTab.hours

                    delegate: ColumnLayout {
                        id: hour

                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: 2

                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: hour.modelData.temperatureText
                            font.weight: 600
                        }

                        Image {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            source: dashboard.picture(hour.modelData.condition)
                            sourceSize: Qt.size(28, 28)
                        }

                        // Filling lets the column, and so the row, stretch across the card
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: hour.index === 0 ? qsTr("Now") : hour.modelData.timeText
                            color: dashboard.tertiaryColor
                            font.pixelSize: 11
                        }
                    }
                }
            }

            // The curve runs through the middle of each hour's column
            HistoryGraph {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                values: weatherTab.temps.map(temp => temp - weatherTab.coolest + 1)
                maximum: weatherTab.warmest - weatherTab.coolest + 2
                lineColor: dashboard.accentColor
                grid: false
                transform: [
                    Scale {
                        xScale: weatherTab.hours.length > 1 ? (weatherTab.hours.length - 1) / weatherTab.hours.length : 1
                    },
                    Translate {
                        x: weatherTab.hours.length ? parent.width / weatherTab.hours.length / 2 : 0
                    }
                ]
            }
        }
    }

    // The next days, each with its range within the week's coolest and warmest
    RowLayout {
        Layout.fillWidth: true
        spacing: dashboard.spacing

        Repeater {
            model: forecast.days

            delegate: Card {
                id: day

                required property var modelData
                required property int index
                readonly property real span: Math.max(1, weatherTab.weekHigh - weatherTab.weekLow)

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: dayColumn.implicitHeight + 28
                color: index === 0 ? Qt.alpha(dashboard.accentColor, 0.12) : dashboard.cardColor

                ColumnLayout {
                    id: dayColumn

                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: day.index === 0 ? qsTr("Today")
                            : Qt.locale().standaloneDayName(day.modelData.weekday, Locale.ShortFormat)
                        color: day.index === 0 ? dashboard.accentColor : dashboard.secondaryColor
                        font.weight: 600
                    }

                    Image {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        source: dashboard.picture(day.modelData.condition)
                        sourceSize: Qt.size(40, 40)
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 6

                        Label {
                            text: day.modelData.highText
                            font.weight: 700
                        }

                        Label {
                            text: day.modelData.lowText
                            color: dashboard.tertiaryColor
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: dashboard.trackColor

                        Rectangle {
                            x: parent.width * ((day.modelData.low ?? 0) - weatherTab.weekLow) / day.span
                            width: Math.max(4, parent.width * ((day.modelData.high ?? 0) - (day.modelData.low ?? 0)) / day.span)
                            height: parent.height
                            radius: 2
                            color: dashboard.accentColor
                        }
                    }
                }
            }
        }
    }
}
