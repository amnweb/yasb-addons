pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../BrutKit"

// A clock whose popup stacks three cards: a large time with an analog face, the weather, and a calendar.
Label {
    id: root

    component Settings: QtObject {
        required property Theme theme

        property string format: "HH:mm"
        property string dateFormat: "dddd, MMM d"
        // "" for Windows' language
        property string locale: ""
        // The same id as YASB's Weather widget, so both show one place
        property string locationId: "weather"
        // metric or imperial
        property string units: "metric"
        property int hours: 5
        property int cardWidth: 344
        property int shadow: 6
        property color barTextColor: theme.colors.textOnAccent
        property color faceColor: theme.colors.card
        property color insetColor: theme.colors.backgroundSecondary
        property color inkColor: theme.popup.border
        property color textColor: theme.colors.text
        property color secondaryColor: theme.colors.textSecondary
        property color tertiaryColor: theme.colors.textTertiary
        property color accentColor: theme.colors.accent
        property color handColor: theme.colors.critical
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 62
        timeFont.weight: 800
        property font temperatureFont
        temperatureFont.family: theme.popup.font.family
        temperatureFont.pixelSize: 42
        temperatureFont.weight: 800
        property font titleFont
        titleFont.family: theme.popup.font.family
        titleFont.pixelSize: 17
        titleFont.weight: 800
        property font strongFont
        strongFont.family: theme.popup.font.family
        strongFont.pixelSize: 13
        strongFont.weight: 700
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 11
        smallFont.weight: 600
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property Look look: Look {
        theme: root.theme
    }

    property date now: new Date()
    readonly property var shownLocale: settings.locale ? Qt.locale(settings.locale) : Qt.locale()

    function stamp(pattern: string): string {
        return now.toLocaleString(shownLocale, pattern)
    }

    function greeting(): string {
        const hour = now.getHours()
        if (hour < 5)
            return qsTr("Good night")
        if (hour < 12)
            return qsTr("Good morning")
        if (hour < 18)
            return qsTr("Good afternoon")
        return qsTr("Good evening")
    }

    // The ISO week: the one that holds this week's Thursday
    function weekNumber(date: date): int {
        const day = new Date(date.getFullYear(), date.getMonth(), date.getDate())
        day.setDate(day.getDate() + 3 - (day.getDay() + 6) % 7)
        const first = new Date(day.getFullYear(), 0, 4)
        return 1 + Math.round(((day - first) / 86400000 - 3 + (first.getDay() + 6) % 7) / 7)
    }

    function picture(condition: string): url {
        const files = {
            sunnyDay: "sunny-day", clearNight: "clear-night", cloudyDay: "cloudy-day", cloudyNight: "cloudy-night",
            foggyDay: "foggy", foggyNight: "foggy", drizzleDay: "drizzle", drizzleNight: "drizzle",
            rainyDay: "rainy-day", rainyNight: "rainy-night", snowyDay: "snowy", snowyNight: "snowy",
            thunderstormDay: "thunderstorm", thunderstormNight: "thunderstorm"
        }
        return Qt.resolvedUrl(`icons/${files[condition] ?? "sunny-day"}.svg`)
    }

    function placePopup() {
        popup.place(root, bar.edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        now = new Date()
        popup.month = now.getMonth()
        popup.year = now.getFullYear()
        popup.picking = false
        placePopup()
        popup.open()
    }

    text: stamp(settings.format)
    color: settings.barTextColor
    verticalAlignment: Text.AlignVCenter

    Component.onDestruction: popup.hide()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    WeatherForecast {
        id: forecast

        locationId: root.settings.locationId
        units: root.settings.units
        hideDecimal: true
    }

    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    BackdropPopup {
        id: popup

        property real reveal: 0
        property int month: 0
        property int year: 2000
        // Whether the weather card shows the search for a place
        property bool picking: false
        readonly property bool searching: picking || !forecast.hasLocation

        function showMonth(offset: int) {
            const shown = new Date(year, month + offset, 1)
            month = shown.getMonth()
            year = shown.getFullYear()
        }

        width: root.settings.cardWidth + root.settings.shadow
        height: cards.implicitHeight + root.settings.shadow
        anchor: root
        theme: root.theme
        font: root.settings.popupFont
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

        Item {
            id: surface

            anchors.fill: parent
            opacity: popup.reveal
            transform: Translate { y: (1 - popup.reveal) * -10 }

            Column {
                id: cards

                width: root.settings.cardWidth
                spacing: 14

                // The time
                Card {
                    look: root.look
                    width: cards.width

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: root.greeting()
                                font: root.settings.strongFont
                                color: root.settings.secondaryColor
                            }

                            Text {
                                text: root.stamp(root.settings.format)
                                font: root.settings.timeFont
                                color: root.settings.textColor
                            }

                            Text {
                                text: root.stamp(root.settings.dateFormat)
                                font: root.settings.strongFont
                                color: root.settings.textColor
                            }

                            Tag {
                                Layout.topMargin: 6
                                look: root.look
                                fill: root.settings.accentColor
                                label: qsTr("Week %1").arg(root.weekNumber(root.now))
                            }
                        }

                        // The analog face
                        Item {
                            id: face

                            Layout.alignment: Qt.AlignTop
                            implicitWidth: 92
                            implicitHeight: 92

                            Rectangle {
                                x: 4
                                y: 4
                                width: parent.width
                                height: parent.height
                                radius: width / 2
                                color: root.settings.inkColor
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: root.settings.faceColor
                                border.width: 3
                                border.color: root.settings.inkColor
                            }

                            Repeater {
                                model: 12

                                delegate: Item {
                                    required property int index

                                    anchors.fill: parent
                                    rotation: index * 30

                                    Rectangle {
                                        x: (parent.width - width) / 2
                                        y: 7
                                        width: parent.index % 3 === 0 ? 4 : 2
                                        height: parent.index % 3 === 0 ? 8 : 4
                                        radius: width / 2
                                        color: root.settings.textColor
                                    }
                                }
                            }

                            Repeater {
                                model: [
                                    { angle: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30, length: 24, thickness: 5, second: false },
                                    { angle: root.now.getMinutes() * 6, length: 33, thickness: 3, second: false },
                                    { angle: root.now.getSeconds() * 6, length: 36, thickness: 2, second: true }
                                ]

                                delegate: Item {
                                    id: hand

                                    required property var modelData

                                    anchors.fill: parent
                                    rotation: modelData.angle

                                    Rectangle {
                                        x: (parent.width - width) / 2
                                        y: parent.height / 2 - height
                                        width: hand.modelData.thickness
                                        height: hand.modelData.length
                                        radius: width / 2
                                        antialiasing: true
                                        color: hand.modelData.second ? root.settings.handColor : root.settings.textColor
                                    }
                                }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 10
                                height: 10
                                radius: 5
                                color: root.settings.handColor
                                border.width: 2
                                border.color: root.settings.inkColor
                            }
                        }
                    }
                }

                // The weather, or the search for its place
                Card {
                    look: root.look
                    width: cards.width

                    Column {
                        width: parent.width
                        spacing: 12

                        Column {
                            visible: popup.searching
                            width: parent.width
                            spacing: 10

                            RowLayout {
                                width: parent.width

                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Weather for which city?")
                                    font: root.settings.titleFont
                                    color: root.settings.textColor
                                }

                                Raised {
                                    visible: forecast.hasLocation
                                    look: root.look
                                    glyph: "\ue711"
                                                                        onClicked: popup.picking = false
                                }
                            }

                            Rectangle {
                                width: parent.width - 3
                                height: 34
                                radius: 8
                                color: root.settings.faceColor
                                border.width: 2
                                border.color: root.settings.inkColor

                                TextInput {
                                    id: query

                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    clip: true
                                    font: root.settings.strongFont
                                    color: root.settings.textColor
                                    selectionColor: root.settings.accentColor
                                    selectedTextColor: root.settings.textColor
                                    onTextChanged: forecast.search(text)

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: query.text === ""
                                        text: qsTr("Type a city name")
                                        font: root.settings.strongFont
                                        color: root.settings.tertiaryColor
                                    }
                                }
                            }

                            Text {
                                visible: text !== ""
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: forecast.searching ? qsTr("Searching...") : forecast.searchError
                                font: root.settings.smallFont
                                color: root.settings.secondaryColor
                            }

                            Repeater {
                                model: forecast.searchResults.slice(0, 4)

                                delegate: Raised {
                                    required property var modelData

                                    look: root.look
                                    width: parent.width - 3
                                    label: {
                                        const full = modelData.country ? `${modelData.name}, ${modelData.country}` : modelData.name
                                        return full.length > 34 ? `${full.slice(0, 33)}…` : full
                                    }
                                    onClicked: {
                                        forecast.setLocation(modelData)
                                        popup.picking = false
                                        query.text = ""
                                    }
                                }
                            }
                        }

                        Column {
                            visible: !popup.searching
                            width: parent.width
                            spacing: 12

                            RowLayout {
                                width: parent.width
                                spacing: 10

                                Image {
                                    Layout.preferredWidth: 58
                                    Layout.preferredHeight: 58
                                    sourceSize: Qt.size(116, 116)
                                    source: root.picture(forecast.condition)
                                }

                                Text {
                                    text: forecast.values.temp
                                    font: root.settings.temperatureFont
                                    color: root.settings.textColor
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideRight
                                        text: forecast.values.condition_text
                                        font: root.settings.strongFont
                                        color: root.settings.textColor
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignRight
                                        text: `H ${forecast.values.max_temp}  L ${forecast.values.min_temp}`
                                        font: root.settings.smallFont
                                        color: root.settings.secondaryColor
                                    }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 8

                                Tag {
                                    look: root.look
                                    label: qsTr("Humidity %1").arg(forecast.values.humidity)
                                }

                                Tag {
                                    look: root.look
                                    label: qsTr("Wind %1").arg(forecast.values.wind)
                                }

                                Item {
                                    Layout.fillWidth: true
                                }
                            }

                            // The next hours, in a sunken box
                            Rectangle {
                                width: parent.width
                                height: 88
                                radius: 10
                                color: root.settings.insetColor
                                border.width: 2
                                border.color: root.settings.inkColor

                                Row {
                                    anchors.fill: parent
                                    anchors.margins: 6

                                    Repeater {
                                        model: forecast.upcoming.slice(0, root.settings.hours)

                                        delegate: Column {
                                            id: hour

                                            required property var modelData

                                            width: parent.width / root.settings.hours
                                            spacing: 3

                                            Text {
                                                width: parent.width
                                                horizontalAlignment: Text.AlignHCenter
                                                text: hour.modelData.now ? qsTr("Now") : hour.modelData.timeText
                                                font: root.settings.smallFont
                                                color: root.settings.secondaryColor
                                            }

                                            Image {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 30
                                                height: 30
                                                sourceSize: Qt.size(60, 60)
                                                source: root.picture(hour.modelData.condition)
                                            }

                                            Text {
                                                width: parent.width
                                                horizontalAlignment: Text.AlignHCenter
                                                text: hour.modelData.temperatureText
                                                font: root.settings.strongFont
                                                color: root.settings.textColor
                                            }
                                        }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - 16
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    visible: !forecast.ready
                                    text: forecast.error || qsTr("Loading the forecast...")
                                    font: root.settings.smallFont
                                    color: root.settings.secondaryColor
                                }
                            }

                            Raised {
                                look: root.look
                                width: parent.width - 3
                                label: forecast.location.name ?? ""
                                onClicked: {
                                    popup.picking = true
                                    query.forceActiveFocus()
                                }
                            }
                        }
                    }
                }

                // The calendar
                Card {
                    look: root.look
                    width: cards.width

                    Column {
                        width: parent.width
                        spacing: 10

                        RowLayout {
                            width: parent.width - 3
                            spacing: 10

                            Text {
                                Layout.fillWidth: true
                                text: `${root.shownLocale.standaloneMonthName(popup.month)} ${popup.year}`
                                font: root.settings.titleFont
                                color: root.settings.textColor
                            }

                            Raised {
                                look: root.look
                                glyph: "\ue76b"
                                                                onClicked: popup.showMonth(-1)
                            }

                            Raised {
                                look: root.look
                                glyph: "\ue76c"
                                                                onClicked: popup.showMonth(1)
                            }
                        }

                        DayOfWeekRow {
                            width: parent.width
                            locale: root.shownLocale

                            delegate: Text {
                                required property string shortName

                                text: shortName
                                font: root.settings.smallFont
                                color: root.settings.tertiaryColor
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        MonthGrid {
                            id: grid

                            width: parent.width
                            height: 6 * 30
                            month: popup.month
                            year: popup.year
                            locale: root.shownLocale

                            delegate: Item {
                                id: day

                                required property var model
                                readonly property bool today: model.date.getDate() === root.now.getDate()
                                    && model.date.getMonth() === root.now.getMonth()
                                    && model.date.getFullYear() === root.now.getFullYear()

                                Rectangle {
                                    x: number.x + 3
                                    y: number.y + 3
                                    width: number.width
                                    height: number.height
                                    radius: number.radius
                                    visible: day.today
                                    color: root.settings.inkColor
                                }

                                Rectangle {
                                    id: number

                                    anchors.centerIn: parent
                                    width: 28
                                    height: 28
                                    radius: 8
                                    color: day.today ? root.settings.accentColor : "transparent"
                                    border.width: day.today ? 2 : 0
                                    border.color: root.settings.inkColor

                                    Text {
                                        anchors.centerIn: parent
                                        text: day.model.day
                                        font: root.settings.strongFont
                                        color: day.today ? root.look.onFill : day.model.month === grid.month ? root.settings.textColor : root.settings.tertiaryColor
                                        opacity: day.model.month === grid.month ? 1 : 0.55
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
