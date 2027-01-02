pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

Item {
    // Not brightness: the id would hide DisplayBrightness's brightness property
    id: brightnessWidget
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready

    component Settings: QtObject {
        required property Theme theme

        // Label placeholder: {percent}; empty shows only the icon. A right click shows the alternate label
        property string label: ""
        property string alternateLabel: "{percent}%"
        // Percentage points per wheel step
        property int scrollStep: 1
        property bool invertWheel: false
        // Seconds between reads of external monitors, 0 for none
        property int pollInterval: 86400
        // The brightness when the pointer rests on the widget
        property bool tooltip: true
        property int popupWidth: 324
        property int iconSize: theme.bar.iconFont.pixelSize
        // One icon for every level, or several from dimmest to brightest that split 0 to 100% evenly:
        // ["\uec8a", "\ue706"] shows the first up to 50% and the second above, four icons change at 25, 50 and 75%
        property list<string> icons: ["\ue706"]
        // Sets nightLevel between nightStart and nightEnd, as hh:mm, and dayLevel otherwise
        property bool autoLight: false
        property int dayLevel: 100
        property int nightLevel: 50
        property string nightStart: "20:00"
        property string nightEnd: "06:30"
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font font
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The popup: the theme's, unless set here
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
    }

    required property BarBase bar
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: brightnessWidget.theme
        iconFont.family: useRounded ? roundedFont.name : "Segoe Fluent Icons"
        iconSize: useRounded ? 17 : 15
        icons: useRounded ? ["\ue518"] : ["\ue706"]


    }

    property bool showAlternate: false

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge

    // The display under the bar, -1 until it is read; the widget hides where it can't be controlled
    readonly property int percent: control.brightness
    readonly property string text: format(showAlternate ? settings.alternateLabel : settings.label)
    // day or night, whichever auto light set last
    property string lightMode: ""

    function format(template: string): string {
        return template.replace(/\{percent\}/g, String(percent))
    }

    function icon(value: int): string {
        if (value < 0 || settings.icons.length === 0)
            return ""
        return settings.icons[Math.min(settings.icons.length - 1, Math.floor(value * settings.icons.length / 101))]
    }

    function applyAutoLight() {
        const mode = control.isNight(settings.nightStart, settings.nightEnd) ? "night" : "day"
        if (mode !== lightMode) {
            lightMode = mode
            control.setBrightness(mode === "night" ? settings.nightLevel : settings.dayLevel)
        }
    }

    function togglePopup() {
        if (!popup.visible) control.refresh()
        popup.toggle()
    }

    implicitWidth: control.available ? row.implicitWidth : 0
    implicitHeight: control.available ? row.implicitHeight : 0
    visible: control.available
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("Brightness %1%").arg(percent)
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    DisplayBrightness {
        id: control

        window: brightnessWidget.Window.window
        pollInterval: brightnessWidget.settings.pollInterval
    }

    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: brightnessWidget.settings.autoLight && control.available && !brightnessWidget.bar.asleep
        onTriggered: brightnessWidget.applyAutoLight()
    }
    // The monitor's own buttons change it too. YASB's own way of asking cannot be stopped, so it is asked from here,
    // and not at all while it is not seen: some monitors stop the picture for a moment to answer.
    Timer {
        interval: 60000
        repeat: true
        running: brightnessWidget.visible && !brightnessWidget.bar.asleep && brightnessWidget.Window.window?.visible === true
        onTriggered: control.refresh()
    }

    Row {
        id: row
        height: parent.height
        spacing: 6

        Text {
            id: sun
            objectName: "icon"
            anchors.verticalCenter: parent.verticalCenter
            text: brightnessWidget.icon(brightnessWidget.percent)
            color: brightnessWidget.settings.textColor
            font.family: brightnessWidget.settings.iconFont.family
            font.weight: brightnessWidget.settings.iconFont.weight
            font.variableAxes: brightnessWidget.settings.iconFont.variableAxes
            font.pixelSize: brightnessWidget.settings.iconSize
            opacity: figure.shown ? 0 : 1
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: brightnessWidget.text
            textFormat: Text.PlainText
            color: brightnessWidget.settings.textColor
            font: brightnessWidget.settings.font
        }
    }

    Glass.WheelFigure { id: figure; x: row.x + sun.x + (sun.width-width)/2; anchors.verticalCenter: parent.verticalCenter; theme: brightnessWidget.theme }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                brightnessWidget.togglePopup()
            else
                brightnessWidget.bar.showWidgetMenu(brightnessWidget, "Brightness", [
                    ["\ue8f4", Strings.tr("Change display"), () => { brightnessWidget.showAlternate = !brightnessWidget.showAlternate }]
                ])
        }
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta === 0) return
            const level = Math.max(0, Math.min(100, brightnessWidget.percent + ((delta > 0) !== brightnessWidget.settings.invertWheel ? brightnessWidget.settings.scrollStep : -brightnessWidget.settings.scrollStep)))
            control.setBrightness(level)
            figure.tell(level)
        }
    }

    component Words: Glass.PanelText { theme: brightnessWidget.theme }
    component Level: Glass.GlassLevel {
        Layout.fillWidth: true
        orientation: Qt.Horizontal
        corner: 20
        glyphSize: 20
        systemReducedMotion: brightnessWidget.reducedMotion
        darkSurface: brightnessWidget.theme.dark
        words: Strings.tr("%1%").arg(Math.round(amount))
        fillInk: Qt.alpha(brightnessWidget.theme.colors.accent, 0.92)
        inkOnFill: brightnessWidget.theme.colors.textOnAccent
        inkOnPane: brightnessWidget.theme.colors.text
        font.family: brightnessWidget.settings.popupFont.family
    }

    Glass.GlassPanel {
        id: popup
        owner: brightnessWidget
        title: Strings.tr("Brightness")
        width: brightnessWidget.settings.popupWidth
        font: brightnessWidget.settings.popupFont
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: -4
            Layout.rightMargin: -6
            spacing: 2
            Words { Layout.fillWidth: true; text: Strings.tr("Brightness"); size: 16; font.weight: Font.DemiBold }
            Glass.SymbolButton {
                systemReducedMotion: brightnessWidget.reducedMotion
                textColor: brightnessWidget.theme.colors.text
                focusPolicy: Qt.StrongFocus
                glyph: "\ue8b8"
                tip: Strings.tr("Display settings")
                ToolTip.visible: hovered
                ToolTip.delay: 500
                ToolTip.text: tip
                onClicked: { Qt.openUrlExternally("ms-settings:display"); popup.close() }
            }
        }

        Repeater {
            objectName: "displays"
            model: control.displays
            delegate: ColumnLayout {
                id: display

                required property int index
                required property int monitor
                required property string name
                required property string subtitle
                required property int brightness
                required property int contrast

                Layout.fillWidth: true
                Layout.topMargin: index > 0 ? 8 : 0
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Words { Layout.fillWidth: true; text: display.name; size: 12; font.weight: Font.DemiBold }
                    Words { text: display.subtitle; size: 11; rank: 2 }
                }
                Level {
                    objectName: "brightness"
                    enabled: display.brightness >= 0
                    value: Math.max(0, display.brightness)
                    glyph: amount < 34 ? "\ue1ad" : amount < 67 ? "\ue1ae" : "\ue1ac"
                    Accessible.name: Strings.tr("Brightness of %1").arg(display.name)
                    onPicked: value => control.setDisplayBrightness(display.monitor, Math.round(value))
                }
                Level {
                    objectName: "contrast"
                    visible: display.contrast >= 0
                    implicitHeight: 40
                    corner: 16
                    glyphSize: 18
                    value: Math.max(0, display.contrast)
                    glyph: "\ueb37"
                    caption: Strings.tr("Contrast")
                    Accessible.name: Strings.tr("Contrast of %1").arg(display.name)
                    onPicked: value => control.setDisplayContrast(display.monitor, Math.round(value))
                }
            }
        }
    }
}
