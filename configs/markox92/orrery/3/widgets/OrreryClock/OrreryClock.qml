pragma ComponentBehavior: Bound

// Orrery clock: the hours stacked over the minutes, then the weekday and the day of the month, on a bar at the left
// or right edge; one line on a bar at the top or bottom. A click opens a calendar with the time to the second.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Icons: QtObject {
        property string previous
        property string next
    }

    component Settings: QtObject {
        required property Theme theme

        // 24-hour clock, or 12-hour with AM and PM in the calendar
        property bool use24h: true
        // Shows the weekday and day under the time
        property bool showDate: true
        // Patterns of Qt.formatDateTime for the date under the time, and for the calendar's heading
        property string weekdayFormat: "ddd"
        property string dayFormat: "dd"
        property string longDateFormat: "dddd, d MMMM yyyy"
        // The calendar's language and first day of the week, such as "en_GB" or "de_DE"; "" for Windows' own
        property string locale: ""
        // Keys that open the calendar, such as "alt+shift+c"; "" for none
        property string hotkey: ""
        property color hourColor: theme.colors.text
        property color minuteColor: theme.colors.accent
        property color dateColor: theme.colors.textTertiary
        property color dividerColor: theme.colors.divider
        property int timeSize: 19
        property int timeWeight: 650
        property int dateSize: 10
        property font iconFont
        iconFont.family: theme.popup.iconFont.family
        iconFont.weight: theme.popup.iconFont.weight
        iconFont.variableAxes: theme.popup.iconFont.variableAxes
        readonly property Icons icons: Icons {
            previous: "\ue76b"
            next: "\ue76c"
        }
        // The calendar popup: the theme's, unless set here
        property int popupWidth: 300
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color popupAccentColor: theme.colors.accent
        property color popupOnAccentColor: theme.colors.textOnAccent
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupTimeFont
        popupTimeFont.family: theme.popup.font.family
        popupTimeFont.pixelSize: 40
        popupTimeFont.weight: 300
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 14
        popupTitleFont.weight: 600
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property string edge: bar.edge
    readonly property bool vertical: bar.vertical

    property date now: new Date()
    readonly property string hours: Qt.formatDateTime(now, settings.use24h ? "HH" : "hh")
    readonly property string minutes: Qt.formatDateTime(now, "mm")

    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - popup.width - gap : start.x + (width - popup.width) / 2
        let py = edge === "top" ? start.y + height + gap
            : edge === "bottom" ? start.y - popup.height - gap : start.y + (height - popup.height) / 2
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        const today = new Date()
        popup.viewMonth = today.getMonth()
        popup.viewYear = today.getFullYear()
        popup.now = today
        placePopup()
        popup.open()
    }

    function stepMonth(offset: int) {
        let m = popup.viewMonth + offset
        let y = popup.viewYear
        if (m < 0) { m = 11; y-- }
        if (m > 11) { m = 0; y++ }
        popup.viewMonth = m
        popup.viewYear = y
    }

    implicitWidth: vertical ? stack.implicitWidth : line.implicitWidth
    implicitHeight: vertical ? stack.implicitHeight : line.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Qt.formatDateTime(now, settings.longDateFormat) + " " + hours + ":" + minutes
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    // Wakes at the start of each minute
    Timer {
        id: tick

        running: true
        interval: 60000 - (Date.now() % 60000) + 20
        onTriggered: {
            root.now = new Date()
            interval = 60000 - (Date.now() % 60000) + 20
            restart()
        }
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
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

    // Stacked, for a bar at the left or right edge
    Column {
        id: stack

        anchors.centerIn: parent
        visible: root.vertical
        spacing: 0

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.hours
            textFormat: Text.PlainText
            color: root.settings.hourColor
            font.pixelSize: root.settings.timeSize
            font.weight: root.settings.timeWeight
            font.features: { "tnum": 1 }
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: -4
            text: root.minutes
            textFormat: Text.PlainText
            color: root.settings.minuteColor
            font.pixelSize: root.settings.timeSize
            font.weight: root.settings.timeWeight
            font.features: { "tnum": 1 }
        }

        Item {
            visible: root.settings.showDate
            width: 1
            height: 7
        }

        Rectangle {
            visible: root.settings.showDate
            anchors.horizontalCenter: parent.horizontalCenter
            width: 14
            height: 1
            color: root.settings.dividerColor
        }

        Item {
            visible: root.settings.showDate
            width: 1
            height: 5
        }

        Label {
            visible: root.settings.showDate
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(root.now, root.settings.weekdayFormat).toUpperCase()
            textFormat: Text.PlainText
            color: root.settings.dateColor
            font.pixelSize: root.settings.dateSize
            font.weight: 600
            font.letterSpacing: 0.8
        }

        Label {
            visible: root.settings.showDate
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(root.now, root.settings.dayFormat)
            textFormat: Text.PlainText
            color: root.settings.dateColor
            font.pixelSize: root.settings.dateSize + 1
            font.weight: 600
        }
    }

    // One line, for a bar at the top or bottom
    Row {
        id: line

        anchors.centerIn: parent
        visible: !root.vertical
        spacing: 8

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.hours
            textFormat: Text.PlainText
            color: root.settings.hourColor
            font.pixelSize: root.settings.timeSize - 3
            font.weight: root.settings.timeWeight
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: -6
            text: root.minutes
            textFormat: Text.PlainText
            color: root.settings.minuteColor
            font.pixelSize: root.settings.timeSize - 3
            font.weight: root.settings.timeWeight
        }

        Label {
            visible: root.settings.showDate
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(root.now, root.settings.weekdayFormat + " " + root.settings.dayFormat).toUpperCase()
            textFormat: Text.PlainText
            color: root.settings.dateColor
            font.pixelSize: root.settings.dateSize + 1
            font.weight: 600
            font.letterSpacing: 0.6
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    BackdropPopup {
        id: popup

        property real reveal: 0
        property int viewMonth: 0
        property int viewYear: 2026
        property date now: new Date()

        title: qsTr("Calendar")
        width: root.settings.popupWidth
        height: content.implicitHeight + 36
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        // The seconds run only while the calendar shows
        Timer {
            running: popup.visible
            repeat: true
            interval: 1000
            onTriggered: popup.now = new Date()
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            transform: Translate {
                x: root.edge === "left" ? -12 * (1 - popup.reveal) : root.edge === "right" ? 12 * (1 - popup.reveal) : 0
                y: root.edge === "top" ? -12 * (1 - popup.reveal) : root.edge === "bottom" ? 12 * (1 - popup.reveal) : 0
            }

            ColumnLayout {
                id: content

                x: 18
                y: 18
                width: parent.width - 36
                spacing: 4

                Text {
                    text: root.settings.use24h ? Qt.formatDateTime(popup.now, "HH:mm")
                        : Qt.formatDateTime(popup.now, "h:mm")
                    textFormat: Text.PlainText
                    color: root.settings.popupTextColor
                    font: root.settings.popupTimeFont

                    Text {
                        anchors.left: parent.right
                        anchors.leftMargin: 6
                        anchors.baseline: parent.baseline
                        text: Qt.formatDateTime(popup.now, "ss") + (root.settings.use24h ? "" : " " + Qt.formatDateTime(popup.now, "AP"))
                        textFormat: Text.PlainText
                        color: root.settings.popupAccentColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 16
                        font.weight: 500
                        font.features: { "tnum": 1 }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDateTime(popup.now, root.settings.longDateFormat)
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                    elide: Text.ElideRight
                }

                Item {
                    Layout.preferredHeight: 10
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: monthGrid.title
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    Repeater {
                        model: [-1, 1]

                        delegate: Rectangle {
                            id: stepButton

                            required property int modelData

                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: stepArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData < 0 ? qsTr("Previous month") : qsTr("Next month")
                            Accessible.onPressAction: root.stepMonth(modelData)

                            Text {
                                anchors.centerIn: parent
                                text: stepButton.modelData < 0 ? root.settings.icons.previous : root.settings.icons.next
                                textFormat: Text.PlainText
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.iconFont.family
                                font.weight: root.settings.iconFont.weight
                                font.variableAxes: root.settings.iconFont.variableAxes
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: stepArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.stepMonth(stepButton.modelData)
                            }
                        }
                    }
                }

                DayOfWeekRow {
                    Layout.fillWidth: true
                    locale: monthGrid.locale

                    delegate: Text {
                        required property string shortName

                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: shortName.slice(0, 2)
                        textFormat: Text.PlainText
                        color: root.settings.popupTertiaryTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 11
                        font.weight: 600
                    }
                }

                MonthGrid {
                    id: monthGrid

                    Layout.fillWidth: true
                    Layout.preferredHeight: 6 * 34
                    month: popup.viewMonth
                    year: popup.viewYear
                    locale: Qt.locale(root.settings.locale)
                    spacing: 0

                    delegate: Item {
                        id: day

                        required property var model
                        readonly property bool inMonth: model.month === monthGrid.month

                        implicitWidth: 34
                        implicitHeight: 34

                        Rectangle {
                            anchors.centerIn: parent
                            width: 30
                            height: 30
                            radius: 15
                            color: day.model.today ? root.settings.popupAccentColor
                                : dayArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                        }

                        Text {
                            anchors.centerIn: parent
                            text: day.model.day
                            textFormat: Text.PlainText
                            color: day.model.today ? root.settings.popupOnAccentColor
                                : day.inMonth ? root.settings.popupTextColor : root.settings.popupTertiaryTextColor
                            opacity: day.inMonth ? 1 : 0.45
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 12
                            font.weight: day.model.today ? 700 : 400
                        }

                        MouseArea {
                            id: dayArea

                            anchors.fill: parent
                            hoverEnabled: true
                        }
                    }
                }
            }
        }
    }
}
