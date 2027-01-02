pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import "CalendarDays.js" as Days
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../_optical" as Glass

// The chosen day of the calendar, large as on a wall calendar, with what it holds and a line to add to it
ColumnLayout {
    id: panel

    // The clock, which the panel takes its theme and time format from
    required property Item host
    required property date day
    property date today: new Date()
    property var locale: Qt.locale()
    // {event, day, days} each, shown while the day itself is empty
    property var coming: []
    property var events: []
    property string holiday: ""
    required property var colors
    readonly property var theme: host.theme
    // The event being changed, or null for a new one
    property var edited: null
    property bool yearly: false
    property int tint: 0
    readonly property bool writing: field.text.trim() !== "" || edited !== null
    readonly property var typedTime: Days.time(timeField.text)
    signal saved(var event)
    signal removed(int id)
    signal visited(date day)

    spacing: 6

    function clear() {
        edited = null
        yearly = false
        field.clear()
        timeField.clear()
    }
    function edit(event) {
        edited = event
        yearly = event.yearly
        tint = event.color
        field.text = event.title
        timeField.text = event.time
        field.forceActiveFocus()
    }
    function save() {
        const title = field.text.trim()
        if (title === "") return
        if (typedTime === null) { timeField.forceActiveFocus(); return }
        // A yearly event keeps the year it began, wherever it was opened
        saved({ id: edited?.id ?? 0, title: title, date: edited?.date ?? Days.key(day), time: typedTime, yearly: yearly, color: tint })
        clear()
    }
    onDayChanged: if (field) clear()

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Text {
            text: panel.day.getDate()
            color: panel.theme.colors.text
            font.family: panel.theme.popup.font.family
            font.pixelSize: 54
            font.weight: Font.Light
            font.features: ({ "tnum": 1 })
            lineHeightMode: Text.FixedHeight
            lineHeight: 56
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Glass.PanelText { theme: panel.theme; Layout.fillWidth: true; text: panel.locale.standaloneDayName(panel.day.getDay()); size: 16; font.weight: Font.DemiBold }
            Glass.PanelText {
                theme: panel.theme
                Layout.fillWidth: true
                readonly property int away: Math.round((new Date(panel.day.getFullYear(), panel.day.getMonth(), panel.day.getDate(), 12) - new Date(panel.today.getFullYear(), panel.today.getMonth(), panel.today.getDate(), 12)) / 86400000)
                text: away === 0 ? Strings.tr("Today") : away === 1 ? Strings.tr("Tomorrow") : away === -1 ? Strings.tr("Yesterday") : (away > 0 ? Strings.tr("In %1 days") : Strings.tr("%1 days ago")).arg(Math.abs(away))
                size: 12; rank: 1
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: panel.holiday !== ""
        spacing: 7
        Glass.Symbol { text: "\uf0c6"; size: 15; color: "#ff8f87" }
        Text {
            Layout.fillWidth: true
            text: panel.holiday
            color: panel.theme.colors.textSecondary
            font.family: panel.theme.popup.font.family
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: count > 0
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: panel.events
        delegate: Glass.GlassAction {
            id: row
            required property var modelData
            width: ListView.view?.width ?? 0
            implicitHeight: 34
            systemReducedMotion: panel.host.reducedMotion
            quiet: true
            opticalCornerRadius: 11
            opticalKind: "calendar-event"
            checked: panel.edited?.id === modelData.id
            text: modelData.title
            Accessible.name: [modelData.time, modelData.title].filter(part => part).join(" ")
            onClicked: panel.edit(modelData)
            contentItem: RowLayout {
                spacing: 8
                Rectangle { implicitWidth: 4; implicitHeight: 18; radius: 2; color: panel.colors[row.modelData.color] }
                Text {
                    Layout.fillWidth: true
                    text: row.modelData.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: panel.theme.colors.text
                    font: row.font
                }
                Glass.Symbol { visible: row.modelData.yearly; text: "\ueb7b"; size: 14; color: panel.theme.colors.textTertiary }
                Text {
                    visible: text !== ""
                    text: panel.host.eventTime(row.modelData)
                    color: panel.theme.colors.textSecondary
                    font.family: panel.theme.popup.font.family
                    font.pixelSize: 12
                }
            }
        }
    }
    // An empty day tells what comes next
    ColumnLayout {
        Layout.fillWidth: true
        visible: list.count === 0 && panel.coming.length > 0 && !panel.writing
        spacing: 2
        Glass.PanelText { theme: panel.theme; Layout.leftMargin: 9; text: Strings.tr("Coming up"); size: 11; rank: 2 }
        Repeater {
            model: panel.coming
            Glass.GlassAction {
                id: next
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 34
                systemReducedMotion: panel.host.reducedMotion
                quiet: true
                opticalCornerRadius: 11
                opticalKind: "calendar-event"
                Accessible.name: `${modelData.event.title}, ${when.text}`
                onClicked: panel.visited(modelData.day)
                contentItem: RowLayout {
                    spacing: 8
                    Rectangle { implicitWidth: 4; implicitHeight: 18; radius: 2; color: panel.colors[next.modelData.event.color] }
                    Glass.PanelText { theme: panel.theme; Layout.fillWidth: true; text: next.modelData.event.title }
                    Glass.PanelText { id: when; theme: panel.theme; text: next.modelData.days === 1 ? Strings.tr("Tomorrow") : panel.locale.toString(next.modelData.day, "d MMM"); size: 12; rank: 1 }
                }
            }
        }
    }
    Item { Layout.fillHeight: true; visible: list.count === 0 }
    component Field: TextField {
        id: entry
        property bool opticalHover: true
        property real opticalCornerRadius: 12
        property bool wrong: false
        implicitHeight: 34
        leftPadding: 12
        rightPadding: 10
        verticalAlignment: TextInput.AlignVCenter
        color: panel.theme.colors.text
        placeholderTextColor: panel.theme.colors.textTertiary
        background: Rectangle {
            radius: 12
            color: Qt.alpha("#ffffff", 0.065)
            border.width: entry.activeFocus ? 1.5 : 1
            border.color: entry.wrong ? panel.theme.colors.critical : Qt.alpha("#ffffff", entry.activeFocus ? 0.35 : 0.115)
        }
    }
    Field {
        id: field
        Layout.fillWidth: true
        maximumLength: 120
        placeholderText: Strings.tr("Add to this day")
        Accessible.name: placeholderText
        onAccepted: panel.save()
    }
    RowLayout {
        Layout.fillWidth: true
        visible: panel.writing
        spacing: 6
        Field {
            id: timeField
            Layout.preferredWidth: 74
            maximumLength: 5
            wrong: panel.typedTime === null
            placeholderText: Strings.tr("Time")
            Accessible.name: placeholderText
            onAccepted: panel.save()
        }
        Glass.SymbolButton {
            systemReducedMotion: panel.host.reducedMotion
            quiet: false
            glyph: "\ueb7b"
            tip: Strings.tr("Every year")
            ToolTip.visible: hovered
            ToolTip.delay: 400
            ToolTip.text: tip
            checked: panel.yearly
            selectedFill: Qt.alpha("#ffffff", 0.30)
            Accessible.role: Accessible.CheckBox
            onClicked: panel.yearly = !panel.yearly
        }
        Item { Layout.fillWidth: true }
        Row {
            spacing: 1
            Repeater {
                model: panel.colors
                AbstractButton {
                    id: dot
                    required property int index
                    required property string modelData
                    property real opticalCornerRadius: 10
                    implicitWidth: 20
                    implicitHeight: 20
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: `${Strings.tr("Color")} ${index + 1}`
                    onClicked: panel.tint = index
                    background: Rectangle {
                        radius: 10
                        color: "transparent"
                        border.width: panel.tint === dot.index || dot.visualFocus ? 2 : 0
                        border.color: Qt.alpha("#ffffff", 0.9)
                    }
                    contentItem: Item { Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: dot.modelData } }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: panel.writing
        spacing: 6
        Glass.GlassAction {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 34
            systemReducedMotion: panel.host.reducedMotion
            text: panel.edited ? Strings.tr("Delete") : Strings.tr("Cancel")
            onClicked: {
                if (panel.edited) panel.removed(panel.edited.id)
                panel.clear()
            }
        }
        Glass.GlassAction {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 34
            primary: true
            enabled: field.text.trim() !== "" && panel.typedTime !== null
            systemReducedMotion: panel.host.reducedMotion
            text: Strings.tr("Save")
            onClicked: panel.save()
        }
    }
}
