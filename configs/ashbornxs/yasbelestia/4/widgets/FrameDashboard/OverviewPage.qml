pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import "../FrameClock"
import "../FrameWelcome"
import "../FrameClock/agenda.js" as Cal

// The dashboard's first tab: a strip with you, the time and the weather, then the calendar with what's coming up, the
// system with Claude's limits, and what's playing. Dates follow Windows' language, as the calendar grid does
ColumnLayout {
    id: page

    // FrameDashboard, which holds the settings and services this page reads
    required property var dashboard
    readonly property var forecast: dashboard.services.forecast
    readonly property var power: dashboard.services.power
    readonly property var user: dashboard.services.user
    readonly property var player: dashboard.services.player
    readonly property var claudeUsage: dashboard.services.claudeUsage
    readonly property var monitors: dashboard.services.monitors
    // Changes once a minute, for what only needs the minute
    readonly property real minute: Math.floor(dashboard.now.getTime() / 60000)

    // A date in Windows' language, its first letter capital
    function localDate(day: var, format: var): string {
        const text = new Date(day).toLocaleDateString(Qt.locale(), format)
        return text.charAt(0).toUpperCase() + text.slice(1)
    }

    // Today, tomorrow or the weekday and day
    function relativeDay(key: string): string {
        const days = Math.round((Cal.fromKey(key) - Cal.fromKey(Cal.dayKey(minute * 60000))) / 86400000)
        return days === 0 ? qsTr("Today") : days === 1 ? qsTr("Tomorrow") : localDate(Cal.fromKey(key), "ddd d")
    }

    component Card: Rectangle {
        color: page.dashboard.cardColor
        radius: page.dashboard.cardRadius
    }

    component Label: Text {
        color: page.dashboard.textColor
        font.family: page.dashboard.font.family
        font.pixelSize: page.dashboard.font.pixelSize
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    // A thin line between a card's parts
    component Divider: Rectangle {
        implicitWidth: 1
        implicitHeight: 1
        color: page.dashboard.trackColor
    }

    // A small open ring like the performance tab's, its percent inside, its name in the gap and a note under it;
    // warning from 75%, critical from 90%
    component Meter: ColumnLayout {
        id: meter

        required property string name
        // 0 to 100
        required property real value
        property string note: ""
        readonly property color level: value >= 90 ? page.dashboard.theme.colors.critical
            : value >= 75 ? page.dashboard.theme.colors.warning : page.dashboard.accentColor

        spacing: 2

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 56
            implicitHeight: 56

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: page.dashboard.trackColor
                    strokeWidth: 5
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: 28
                        centerY: 28
                        radiusX: 25
                        radiusY: 25
                        startAngle: 135
                        sweepAngle: 270
                    }
                }
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: meter.level
                    strokeWidth: 5
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: 28
                        centerY: 28
                        radiusX: 25
                        radiusY: 25
                        startAngle: 135
                        sweepAngle: 270 * Math.max(0.001, Math.min(100, meter.value) / 100)

                        Behavior on sweepAngle {
                            NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                        }
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                text: `${Math.round(meter.value)}%`
                color: meter.value >= 75 ? meter.level : page.dashboard.textColor
                font.pixelSize: 13
                font.weight: 700
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -2
                text: meter.name
                color: page.dashboard.secondaryColor
                font.pixelSize: 9
                font.weight: 600
            }
        }

        Label {
            Layout.alignment: Qt.AlignHCenter
            text: meter.note || " "
            color: page.dashboard.tertiaryColor
            font.pixelSize: 10
        }
    }

    // A small pill with a glyph and a short text, for the facts under your name
    component Chip: Rectangle {
        id: chip

        required property string glyph
        required property string text

        implicitWidth: chipRow.implicitWidth + 16
        implicitHeight: 22
        radius: height / 2
        color: page.dashboard.trackColor

        Row {
            id: chipRow

            anchors.centerIn: parent
            spacing: 5

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.glyph
                color: page.dashboard.secondaryColor
                font.family: page.dashboard.iconFont.family
                font.pixelSize: 13
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.text
                color: page.dashboard.secondaryColor
                font.pixelSize: 11
            }
        }
    }

    component Control: Text {
        id: control

        signal clicked

        color: enabled ? page.dashboard.textColor : page.dashboard.tertiaryColor
        font.family: page.dashboard.iconFont.family
        font.pixelSize: 18
        padding: 4

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: control.clicked()
        }
    }

    // A picture cut to a circle or a rounded square, with a stand-in while there is none
    component Picture: Item {
        id: picture

        property url source
        property real radius: width / 2
        property string placeholder: ""
        property bool fresh: false
        signal loaded(int status)

        Rectangle {
            anchors.fill: parent
            radius: picture.radius
            color: page.dashboard.trackColor
            visible: image.status !== Image.Ready

            Label {
                anchors.centerIn: parent
                text: picture.placeholder
                color: page.dashboard.tertiaryColor
                font.family: page.dashboard.iconFont.family
                font.pixelSize: Math.min(36, parent.height / 2.5)
            }
        }

        Image {
            id: image

            anchors.fill: parent
            visible: false
            source: picture.source
            cache: !picture.fresh
            sourceSize: Qt.size(400, 400)
            fillMode: Image.PreserveAspectCrop
            onStatusChanged: picture.loaded(status)
        }

        Rectangle {
            id: mask

            anchors.fill: parent
            radius: picture.radius
            visible: false
            layer.enabled: true
        }

        MultiEffect {
            anchors.fill: parent
            source: image
            visible: image.status === Image.Ready
            maskEnabled: true
            maskSource: mask
        }
    }

    spacing: dashboard.spacing

    // You, the time and the weather, the time in the middle
    Card {
        Layout.fillWidth: true
        implicitWidth: 2 * Math.max(you.implicitWidth, weather.implicitWidth) + clock.implicitWidth + 2 * 24 + 36
        implicitHeight: 104

        // Your round picture in a thin accent ring, a greeting with your name, and the window manager and uptime
        RowLayout {
            id: you

            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14

            Item {
                implicitWidth: 64
                implicitHeight: 64

                // The ring, with a gap of the card's colour between it and the picture
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: dashboard.accentColor
                }

                Picture {
                    anchors.fill: parent
                    anchors.margins: 5
                    placeholder: "person"
                    source: user.picture
                }
            }

            ColumnLayout {
                spacing: 6

                Label {
                    Layout.maximumWidth: 220
                    text: {
                        const hour = dashboard.now.getHours()
                        const greeting = hour < 5 ? qsTr("Good night") : hour < 12 ? qsTr("Good morning")
                            : hour < 18 ? qsTr("Good afternoon") : qsTr("Good evening")
                        return user.name !== "" ? `${greeting}, ${user.name}` : greeting
                    }
                    font.pixelSize: 17
                    font.weight: 600
                }

                Row {
                    spacing: 6

                    Chip {
                        visible: dashboard.windowManager !== ""
                        glyph: "grid_view"
                        text: dashboard.windowManager
                    }
                    Chip {
                        glyph: "timer"
                        text: dashboard.uptimeText(power.uptime)
                    }
                }
            }
        }

        // The time, AM/PM beside it, and the date in Windows' language
        ColumnLayout {
            id: clock

            anchors.centerIn: parent
            spacing: 0

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6

                Label {
                    text: dashboard.use24Hour ? Qt.formatTime(dashboard.now, "HH:mm")
                        : Qt.formatTime(dashboard.now, "h:mm AP").replace(/\s*[AP]M$/i, "")
                    font.pixelSize: 40
                    font.weight: 600
                }

                Label {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 9
                    visible: !dashboard.use24Hour
                    text: Qt.formatTime(dashboard.now, "AP")
                    color: dashboard.secondaryColor
                    font.pixelSize: 12
                    font.weight: 700
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: page.localDate(page.minute * 60000, Locale.LongFormat)
                color: dashboard.secondaryColor
                font.pixelSize: 12
            }
        }

        // The weather now, today's high and low and the next hours; a click opens the weather tab
        RowLayout {
            id: weather

            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: dashboard.currentTab = 3
            }

            Image {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                source: dashboard.picture(forecast.condition)
                sourceSize: Qt.size(44, 44)
            }

            ColumnLayout {
                spacing: 0

                Label {
                    text: forecast.ready ? forecast.values.temp : "--"
                    font.pixelSize: 22
                    font.weight: 600
                }

                Label {
                    Layout.maximumWidth: 100
                    text: forecast.ready ? forecast.values.condition_text : qsTr("No weather")
                    color: dashboard.secondaryColor
                    font.pixelSize: 11
                }

                Label {
                    visible: forecast.ready
                    text: `${forecast.values?.max_temp ?? ""} / ${forecast.values?.min_temp ?? ""}`
                    color: dashboard.tertiaryColor
                    font.pixelSize: 10
                }
            }

            Divider {
                Layout.fillHeight: true
                Layout.topMargin: 6
                Layout.bottomMargin: 6
                visible: hours.count > 0
            }

            // Every third hour after this one
            Repeater {
                id: hours

                model: forecast.ready ? forecast.upcoming.filter((hour, index) => index > 0 && index % 3 === 0).slice(0, 3) : []

                delegate: ColumnLayout {
                    id: hour

                    required property var modelData

                    spacing: 1

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: hour.modelData.timeText
                        color: dashboard.tertiaryColor
                        font.pixelSize: 10
                    }

                    Image {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        source: dashboard.picture(hour.modelData.condition)
                        sourceSize: Qt.size(22, 22)
                    }

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: hour.modelData.temperatureText
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: dashboard.spacing

        // A month and what's coming up beside it: the wheel or the corner arrows change the month, its name goes back
        // to today, and a click on a day lists that day instead
        Card {
            Layout.fillHeight: true
            implicitWidth: calendarRow.implicitWidth + 28
            implicitHeight: 290

            // A month a notch; a touchpad's small steps add up to one
            WheelHandler {
                property real rest: 0

                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    rest += event.angleDelta.y
                    if (Math.abs(rest) >= 120) {
                        calendar.shift(rest > 0 ? -1 : 1)
                        rest = 0
                    }
                }
            }

            RowLayout {
                id: calendarRow

                anchors.fill: parent
                anchors.margins: 14
                spacing: 14

                ColumnLayout {
                    id: calendar

                    property int month: dashboard.now.getMonth()
                    property int year: dashboard.now.getFullYear()
                    property string selected: Cal.dayKey(Date.now())
                    readonly property string today: Cal.dayKey(page.minute * 60000)
                    readonly property bool atToday: month === dashboard.now.getMonth() && year === dashboard.now.getFullYear()
                    // The colour of the first event on each day of the grid's six weeks, by day key
                    readonly property var busy: {
                        AgendaStore.revision
                        const first = new Date(year, month, 1).getTime()
                        const days = {}
                        for (const o of AgendaStore.occurrences(Cal.addDays(first, -7), Cal.addDays(first, 42))) {
                            const key = Cal.dayKey(o.start)
                            if (!(key in days))
                                days[key] = o.color || page.dashboard.accentColor
                        }
                        return days
                    }

                    function shift(months: int) {
                        const first = new Date(year, month + months, 1)
                        month = first.getMonth()
                        year = first.getFullYear()
                    }

                    function toToday() {
                        month = dashboard.now.getMonth()
                        year = dashboard.now.getFullYear()
                        selected = Cal.dayKey(Date.now())
                    }

                    Layout.preferredWidth: 270
                    Layout.fillHeight: true
                    spacing: 4
                    Component.onCompleted: AgendaStore.start()

                    // Each opening starts on today
                    Connections {
                        target: page.dashboard.services.panel

                        function onVisibleChanged() {
                            if (page.dashboard.services.panel.visible)
                                calendar.toToday()
                        }
                    }

                    // The arrows at the corners, the month between them
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Control {
                            text: "chevron_left"
                            color: dashboard.secondaryColor
                            onClicked: calendar.shift(-1)
                        }

                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: page.localDate(new Date(calendar.year, calendar.month, 1), "MMMM yyyy")
                                + (calendar.atToday ? "" : "  ·  " + qsTr("today"))
                            color: titleHover.hovered && !calendar.atToday ? dashboard.secondaryColor : dashboard.textColor
                            font.pixelSize: 14
                            font.weight: 600

                            HoverHandler {
                                id: titleHover

                                cursorShape: calendar.atToday ? Qt.ArrowCursor : Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: calendar.toToday()
                            }
                        }

                        Control {
                            text: "chevron_right"
                            color: dashboard.secondaryColor
                            onClicked: calendar.shift(1)
                        }
                    }

                    DayOfWeekRow {
                        Layout.fillWidth: true

                        delegate: Label {
                            required property string shortName

                            text: shortName
                            color: dashboard.tertiaryColor
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    MonthGrid {
                        id: grid

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        month: calendar.month
                        year: calendar.year
                        Component.onCompleted: Holidays.load(year)
                        onYearChanged: Holidays.load(year)

                        // Today is filled and bold, the picked day ringed, and the day under the pointer lit; a dot in
                        // the event's colour marks events and a second one holidays
                        delegate: Label {
                            id: day

                            required property var model
                            readonly property bool today: model.today
                            readonly property string key: Cal.dayKey(model.date)
                            readonly property bool picked: key === calendar.selected
                            readonly property string holiday: Holidays.nameOn(model.date)
                            readonly property var busy: calendar.busy[key]

                            text: model.day
                            color: today ? dashboard.textOnAccentColor : model.month !== grid.month ? dashboard.tertiaryColor
                                : dashboard.textColor
                            font.weight: today ? 700 : holiday !== "" ? 600 : 400
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            Rectangle {
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                radius: 14
                                color: day.today ? dashboard.accentColor : dayHover.hovered ? dashboard.trackColor : "transparent"
                                border.width: day.picked && !day.today ? 1.5 : 0
                                border.color: dashboard.secondaryColor
                                z: -1
                            }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: 10
                                spacing: 3

                                Rectangle {
                                    width: 4
                                    height: 4
                                    radius: 2
                                    color: day.today ? dashboard.textOnAccentColor : day.busy ?? "transparent"
                                    visible: day.busy !== undefined
                                }
                                Rectangle {
                                    width: 4
                                    height: 4
                                    radius: 2
                                    color: day.today ? dashboard.textOnAccentColor : dashboard.secondaryColor
                                    visible: day.holiday !== ""
                                }
                            }
                            HoverHandler {
                                id: dayHover

                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: {
                                    calendar.selected = day.key
                                    if (day.model.month !== grid.month)
                                        calendar.shift(day.model.year * 12 + day.model.month > grid.year * 12 + grid.month ? 1 : -1)
                                }
                            }
                        }
                    }
                }

                Divider {
                    Layout.fillHeight: true
                    visible: agenda.visible
                }

                // The next events and holidays, or the picked day's; hidden when there are none
                ColumnLayout {
                    id: agenda

                    readonly property bool picking: calendar.selected !== calendar.today
                    // { key, title, when, color }, up to five
                    readonly property var items: {
                        AgendaStore.revision
                        const names = Holidays.names
                        const from = Cal.fromKey(picking ? calendar.selected : calendar.today).getTime()
                        const to = Cal.addDays(from, picking ? 1 : 45)
                        const list = AgendaStore.occurrences(from, to)
                            .filter(o => picking || o.end > page.minute * 60000)
                            .map(o => ({ key: Cal.dayKey(o.start), start: o.start, allDay: o.allDay, title: o.title,
                                color: o.color || page.dashboard.accentColor }))
                        for (const key of Object.keys(names)) {
                            const start = Cal.fromKey(key).getTime()
                            if (start >= from && start < to)
                                list.push({ key: key, start: start, allDay: true, title: names[key], holiday: true,
                                    color: page.dashboard.secondaryColor })
                        }
                        return list.sort((a, b) => (a.start - b.start) || (b.allDay - a.allDay)).slice(0, 5)
                    }

                    Layout.preferredWidth: 140
                    Layout.fillHeight: true
                    visible: items.length > 0
                    spacing: 10
                    // Coming up crosses into January
                    Component.onCompleted: if (dashboard.now.getMonth() === 11) Holidays.load(dashboard.now.getFullYear() + 1)

                    Label {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        text: agenda.picking ? page.localDate(Cal.fromKey(calendar.selected), "dddd, d MMM") : qsTr("Coming up")
                        color: dashboard.secondaryColor
                        font.pixelSize: 12
                        font.weight: 600
                    }

                    Repeater {
                        model: agenda.items

                        delegate: RowLayout {
                            id: entry

                            required property var modelData

                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillHeight: true
                                implicitWidth: 3
                                radius: 1.5
                                color: entry.modelData.color
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                // A title too long for the column scrolls to its end and back under the pointer
                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: title.implicitHeight
                                    clip: overflow > 0

                                    readonly property real overflow: title.implicitWidth - width

                                    HoverHandler {
                                        id: titleHover
                                    }

                                    Label {
                                        id: title

                                        width: parent.overflow > 0 && titleHover.hovered ? implicitWidth : parent.width
                                        text: entry.modelData.title
                                        font.pixelSize: 12

                                        SequentialAnimation on x {
                                            running: titleHover.hovered && title.parent.overflow > 0
                                            loops: Animation.Infinite
                                            onRunningChanged: if (!running) title.x = 0
                                            PauseAnimation { duration: 500 }
                                            NumberAnimation {
                                                to: -title.parent.overflow
                                                duration: Math.max(1, title.parent.overflow * 25)
                                            }
                                            PauseAnimation { duration: 800 }
                                            NumberAnimation {
                                                to: 0
                                                duration: Math.max(1, title.parent.overflow * 25)
                                            }
                                        }
                                    }
                                }

                                Label {
                                    Layout.fillWidth: true
                                    text: {
                                        const when = entry.modelData.holiday ? qsTr("Holiday") : entry.modelData.allDay ? qsTr("All day")
                                            : Qt.formatTime(new Date(entry.modelData.start), dashboard.use24Hour ? "HH:mm" : "h:mm AP")
                                        return agenda.picking ? when : `${page.relativeDay(entry.modelData.key)} · ${when}`
                                    }
                                    color: dashboard.tertiaryColor
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }
        }

        // The CPU, memory and GPU in rings (a click opens the performance tab), the network, and Claude's limits
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: 220
            implicitHeight: system.implicitHeight + 28

            ColumnLayout {
                id: system

                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: meters.implicitHeight + 8
                    radius: 12
                    color: metersHover.hovered ? dashboard.trackColor : "transparent"

                    HoverHandler {
                        id: metersHover

                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: dashboard.currentTab = 2
                    }

                    RowLayout {
                        id: meters

                        anchors.fill: parent
                        anchors.topMargin: 4
                        spacing: 0

                        Meter {
                            readonly property real temp: dashboard.sensors.cpu?.temp || 0

                            Layout.fillWidth: true
                            name: "CPU"
                            value: monitors.item?.cpu.data.percent.total ?? 0
                            note: temp > 0 ? `${Math.round(temp)} °C` : ""
                        }

                        Meter {
                            readonly property real used: monitors.item?.memory.data.virtual?.used ?? 0

                            Layout.fillWidth: true
                            name: "RAM"
                            value: monitors.item?.memory.data.virtual?.percent ?? 0
                            note: used > 0 ? `${dashboard.gigabytes(used)} GB` : ""
                        }

                        Meter {
                            readonly property real temp: dashboard.sensors.gpu?.temp || monitors.item?.gpu.data.temp || 0

                            Layout.fillWidth: true
                            name: "GPU"
                            value: monitors.item?.gpu.data.utilization ?? 0
                            note: temp > 0 ? `${Math.round(temp)} °C` : ""
                        }
                    }
                }

                Divider {
                    Layout.fillWidth: true
                }

                // The network now, down and up
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: [
                            { glyph: "arrow_downward", rate: monitors.item?.network.data?.downloadRate ?? 0 },
                            { glyph: "arrow_upward", rate: monitors.item?.network.data?.uploadRate ?? 0 }
                        ]

                        delegate: RowLayout {
                            id: traffic

                            required property var modelData

                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                text: traffic.modelData.glyph
                                color: dashboard.tertiaryColor
                                font.family: dashboard.iconFont.family
                                font.pixelSize: 14
                            }
                            Label {
                                Layout.fillWidth: true
                                text: dashboard.speed(traffic.modelData.rate)
                                color: dashboard.secondaryColor
                                font.pixelSize: 11
                            }
                        }
                    }
                }

                Divider {
                    Layout.fillWidth: true
                    visible: claude.visible
                }

                // Claude: each plan limit as a thin bar, with the time to its reset
                ColumnLayout {
                    id: claude

                    Layout.fillWidth: true
                    visible: dashboard.claudeLimits.length > 0
                    spacing: 8

                    Repeater {
                        model: dashboard.claudeLimits

                        delegate: ColumnLayout {
                            id: limit

                            required property var modelData

                            Layout.fillWidth: true
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "auto_awesome"
                                    color: dashboard.tertiaryColor
                                    font.family: dashboard.iconFont.family
                                    font.pixelSize: 12
                                }

                                Label {
                                    Layout.fillWidth: true
                                    text: `Claude · ${limit.modelData.name}`
                                    color: dashboard.secondaryColor
                                    font.pixelSize: 11
                                }

                                Label {
                                    text: `${Math.round(limit.modelData.percent)}%`
                                    font.pixelSize: 11
                                    font.weight: 600
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 4
                                radius: 2
                                color: dashboard.trackColor

                                Rectangle {
                                    width: parent.width * Math.min(100, limit.modelData.percent) / 100
                                    height: parent.height
                                    radius: 2
                                    color: limit.modelData.percent >= 80 ? dashboard.theme.colors.critical
                                        : dashboard.accentColor
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: dashboard.resetText(limit.modelData.resetsAt).split("\n")[0]
                                color: dashboard.tertiaryColor
                                font.pixelSize: 10
                            }
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }
            }
        }

        // What's playing: the cover filling the card, the track, a thin progress line and the controls
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: 220

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 4

                Picture {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.bottomMargin: 6
                    radius: dashboard.cardRadius - 6
                    placeholder: "music_note"
                    source: dashboard.coverBlank ? "" : player.thumbnail
                    fresh: true
                    onLoaded: status => dashboard.coverFailed(status)

                    TapHandler {
                        onTapped: dashboard.currentTab = 1
                    }
                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                }

                Label {
                    Layout.fillWidth: true
                    text: player.available ? player.title : qsTr("Nothing playing")
                    font.pixelSize: 13
                    font.weight: 600
                }

                Label {
                    Layout.fillWidth: true
                    visible: player.available
                    text: player.artist
                    color: dashboard.secondaryColor
                    font.pixelSize: 11
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    visible: player.available && player.duration > 0
                    implicitHeight: 3
                    radius: 1.5
                    color: dashboard.trackColor

                    Rectangle {
                        width: parent.width * Math.min(1, player.position / Math.max(1, player.duration))
                        height: parent.height
                        radius: 1.5
                        color: dashboard.accentColor
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: player.available

                    Label {
                        Layout.preferredWidth: 40
                        text: player.duration > 0 ? dashboard.timeText(player.position) : ""
                        color: dashboard.tertiaryColor
                        font.pixelSize: 10
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Control {
                        text: "skip_previous"
                        enabled: player.canPrevious
                        onClicked: player.previous()
                    }

                    Control {
                        text: player.playing ? "pause" : "play_arrow"
                        enabled: player.canPlayPause
                        font.pixelSize: 24
                        onClicked: player.playPause()
                    }

                    Control {
                        text: "skip_next"
                        enabled: player.canNext
                        onClicked: player.next()
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Label {
                        Layout.preferredWidth: 40
                        horizontalAlignment: Text.AlignRight
                        text: player.duration > 0 ? dashboard.timeText(player.duration) : ""
                        color: dashboard.tertiaryColor
                        font.pixelSize: 10
                    }
                }
            }
        }
    }
}
