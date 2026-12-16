pragma ComponentBehavior: Bound

// The time as the last powerline segment, at the bar's end. The date slides out next to it while the pointer is on it.
// A click opens a calendar headed by the month, with the days of other months dim and today in the accent.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Icons: QtObject {
        property string clock
        property string calendar
        property string previous
        property string next
        property string today
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 0
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // Qt date and time patterns, such as "h:mm AP" or "dddd d MMMM"
        property string timeFormat: "HH:mm"
        property string dateFormat: "ddd d MMM"
        // "always", "hover" or "never"
        property string showDate: "hover"
        property bool showIcon: true
        // The language of day and month names, such as "de_DE"; "" for Windows'
        property string locale: ""
        // IANA time zone, such as "Europe/Paris"; "" for your own
        property string timeZone: ""
        // Keys that open the calendar, such as "alt+shift+t"; "" for none
        property string hotkey: ""
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            clock: "\ue823"
            calendar: "\ue787"
            previous: "\ue76b"
            next: "\ue76c"
            today: "\ue8d1"
        }
        property int popupWidth: 320
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color todayColor: theme.colors.accent
        property color todayTextColor: theme.colors.textOnAccent
        property color hoverColor: theme.colors.hover
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupBigFont
        popupBigFont.family: theme.popup.font.family
        popupBigFont.pixelSize: 26
        popupBigFont.weight: Font.Bold
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    property string time
    property string date
    property string longDate
    property string seconds
    // The month the calendar shows
    property int month: new Date().getMonth()
    property int year: new Date().getFullYear()
    readonly property bool dateShown: settings.showDate === "always" || (settings.showDate === "hover" && segment.hovered)

    function refresh() {
        time = zones.format(settings.timeZone, settings.timeFormat, settings.locale)
        date = zones.format(settings.timeZone, settings.dateFormat, settings.locale)
        if (popup.visible) {
            longDate = zones.format(settings.timeZone, "dddd d MMMM yyyy", settings.locale)
            seconds = zones.format(settings.timeZone, "HH:mm:ss", settings.locale)
        }
        // The next tick lands on the next second, or the next minute while nothing shows seconds
        const now = new Date()
        tick.interval = popup.visible || settings.timeFormat.includes("s")
            ? 1000 - now.getMilliseconds() + 5 : (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 5
        tick.restart()
    }

    function showToday() {
        const now = new Date()
        month = now.getMonth()
        year = now.getFullYear()
    }

    function step(offset: int) {
        const target = new Date(year, month + offset, 1)
        month = target.getMonth()
        year = target.getFullYear()
    }

    function togglePopup() {
        if (!popup.visible)
            showToday()
        popup.toggle()
        refresh()
    }

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    Component.onCompleted: refresh()
    Component.onDestruction: popup.hide()

    TimeZones {
        id: zones
    }

    Timer {
        id: tick

        onTriggered: root.refresh()
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        acceptedButtons: Qt.LeftButton
        onClicked: root.togglePopup()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.settings.showIcon
            text: root.settings.icons.clock
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        // The date, sliding out while shown
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: root.dateShown ? dateLabel.implicitWidth : 0
            height: dateLabel.implicitHeight
            clip: true
            visible: width > 0

            Behavior on width {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            Label {
                id: dateLabel

                text: root.date
                textFormat: Text.PlainText
                color: segment.shownInk
                opacity: 0.85
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.time
            textFormat: Text.PlainText
            color: segment.shownInk
        }
    }

    PlPopup {
        id: popup

        host: root
        bar: root.bar
        theme: root.theme
        font: root.settings.popupFont
        tone: root.settings.tone
        glyph: root.settings.icons.calendar
        heading: Qt.locale(root.settings.locale).standaloneMonthName(root.month, Locale.LongFormat).toLowerCase()
        detail: String(root.year)
        popupWidth: root.settings.popupWidth

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: root.seconds
                    textFormat: Text.PlainText
                    color: root.settings.popupTextColor
                    font: root.settings.popupBigFont
                }

                Text {
                    text: root.longDate
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }
            }

            IconButton {
                theme: root.theme
                glyph: root.settings.icons.previous
                label: qsTr("Previous month")
                iconSize: 12
                onClicked: root.step(-1)
            }

            IconButton {
                theme: root.theme
                glyph: root.settings.icons.today
                label: qsTr("Today")
                iconSize: 13
                onClicked: root.showToday()
            }

            IconButton {
                theme: root.theme
                glyph: root.settings.icons.next
                label: qsTr("Next month")
                iconSize: 12
                onClicked: root.step(1)
            }
        }

        DayOfWeekRow {
            Layout.fillWidth: true
            locale: Qt.locale(root.settings.locale)

            delegate: Text {
                required property string shortName

                text: shortName.slice(0, 2)
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: root.settings.popupSecondaryTextColor
                font: root.settings.popupFont
            }
        }

        MonthGrid {
            id: grid

            Layout.fillWidth: true
            Layout.preferredHeight: 6 * 32
            month: root.month
            year: root.year
            locale: Qt.locale(root.settings.locale)

            delegate: Item {
                id: day

                required property var model
                readonly property bool today: {
                    const now = new Date()
                    return model.day === now.getDate() && model.month === now.getMonth() && model.year === now.getFullYear()
                }
                readonly property bool inMonth: model.month === grid.month

                implicitHeight: 32

                // Today on a small segment, the rest on a circle under the pointer
                Segment {
                    anchors.centerIn: parent
                    width: 34
                    height: 26
                    inset: 0
                    padding: 0
                    interactive: false
                    animateWidth: false
                    visible: day.today
                    fill: root.settings.todayColor
                    leftEdge: "out"
                    rightEdge: "out"
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 14
                    color: root.settings.hoverColor
                    visible: dayHover.hovered && !day.today
                }

                Text {
                    anchors.centerIn: parent
                    text: day.model.day
                    textFormat: Text.PlainText
                    color: day.today ? root.settings.todayTextColor : root.settings.popupTextColor
                    opacity: day.inMonth || day.today ? 1 : 0.35
                    font.family: root.settings.popupFont.family
                    font.pixelSize: root.settings.popupFont.pixelSize
                    font.weight: day.today ? Font.Bold : Font.Normal
                }

                HoverHandler {
                    id: dayHover
                }
            }
        }
    }
}
