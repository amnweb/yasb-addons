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
    id: volume
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready

    component Settings: QtObject {
        required property Theme theme

        // Label placeholders: {level}, the volume as 30%, or mutedText while muted and noDeviceText without an output
        // device; {device}, the output device's name. Empty shows only the icon
        property string label: ""
        property string mutedText: Strings.tr("Muted")
        property string noDeviceText: Strings.tr("No Device")
        // Percentage points per wheel step
        property int scrollStep: 2
        property bool invertWheel: false
        // Windows' default sound when a slider is let go, to hear the new level
        property bool beepOnRelease: true
        property int popupWidth: 324
        // The speaker on the bar: the first of icons at 0%, the rest spread over 1 to 100% from quietest to loudest, the
        // last also drawn faint behind; mutedIcon while muted
        property list<string> icons: ["\ue992", "\ue993", "\ue994", "\ue995"]
        property string mutedIcon: "\ue74f"
        property int iconSize: theme.bar.iconFont.pixelSize
        // Volumes of the apps playing, under the master slider; appsExpanded opens them with the popup
        property bool showApps: true
        property bool appsExpanded: true
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font font
        // The faint full-volume waves behind the speaker's lit ones
        property color iconTrackColor: theme.colors.textDisabled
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
        property color popupTextColor: theme.colors.text
        // Text and accent in the popup
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: volume.theme
        popupWidth: 340
        iconFont.family: volume.useRounded ? roundedFont.name : theme.bar.iconFont.family
        iconSize: volume.useRounded ? 17 : 15
        icons: volume.useRounded ? ["\ue04e", "\ue04d", "\ue050", "\ue050"] : ["\ue992", "\ue993", "\ue994", "\ue995"]
        mutedIcon: volume.useRounded ? "\ue04f" : "\ue74f"
    }

    // The wheel over the record turns the app that plays. Only one that has sound in Windows' list: null if it has none.
    property var turned: ({})
    property double turnedAt: 0
    function turnApp(appId: string, process: string, step: int): var {
        if (Date.now()-turnedAt > 1500) { audio.refreshApps(); turned = {} }
        const same = (one, other) => !!one && !!other && one.toLowerCase() === other.toLowerCase()
        const all = Array.from(audio.apps), byId = all.filter(app => same(app.appId, appId)), mine = byId.length > 0 ? byId : all.filter(app => same(app.process, process))
        if (!audio.available || mine.length === 0) return null
        turnedAt = Date.now()
        // The list does not say what was set since it was read
        const level = Math.max(0, Math.min(100, (turned.level ?? Math.max(...mine.map(app => app.volume))) + step))
        turned = { level: level }
        for (const app of mine) audio.setAppVolume(app.key, level)
        return { name: mine[0].name, level: level }
    }

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge

    readonly property string text: format(settings.label)

    function format(template: string): string {
        const level = !audio.available ? settings.noDeviceText : audio.muted ? settings.mutedText : Strings.tr("%1%").arg(audio.volume)
        return template.replace(/\{level\}/g, () => level).replace(/\{device\}/g, () => audio.deviceName)
    }

    function icon(level: int, muted: bool): string {
        if (muted)
            return settings.mutedIcon
        if (level === 0 || settings.icons.length < 2)
            return settings.icons[0] ?? ""
        return settings.icons[1 + Math.min(settings.icons.length - 2, Math.floor(level * (settings.icons.length - 1) / 100))]
    }

    function deviceGlyph(name: string): string {
        return /headphone|headset|kulakl|kopfh|casque|écouteur|auricular|buds|airpods/i.test(name) ? "\uf01f"
            : /hdmi|displayport|nvidia|amd high|intel.*display|monitor/i.test(name) ? "\ue333" : "\ue32d"
    }

    function togglePopup() {
        if (!popup.visible) audio.refreshApps()
        popup.toggle()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: audio.muted ? Strings.tr("Volume, muted") : Strings.tr("Volume %1%").arg(audio.volume)
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    AudioOutput { id: audio }
    property double since: Date.now()
    Connections {
        target: audio
        function onDeviceNameChanged() {
            if (!audio.available || !audio.deviceName || Date.now()-volume.since < 4000) return
            volume.since = Date.now()-2500
            volume.bar.announce?.({ kind: "device", group: "devices", glyph: volume.deviceGlyph(audio.deviceName), title: audio.deviceName.replace(/^.*\((.+)\)\s*$/, "$1"), text: Strings.tr("Sound comes from here"), seconds: 3 })
        }
    }

    Row {
        id: row
        height: parent.height
        spacing: 6
        Item {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: levelIcon.implicitWidth
            implicitHeight: levelIcon.implicitHeight
            Glass.WheelFigure { id: figure; anchors.centerIn: parent; theme: volume.theme }

            Text {
                visible: !audio.muted && !figure.shown
                text: volume.settings.icons[volume.settings.icons.length - 1] ?? ""
                color: volume.settings.iconTrackColor
                font: levelIcon.font
            }

            Text {
                id: levelIcon
                objectName: "icon"
                opacity: figure.shown ? 0 : 1
                text: volume.icon(audio.volume, audio.muted)
                color: volume.settings.textColor
                font.family: volume.settings.iconFont.family
                font.weight: volume.settings.iconFont.weight
                font.variableAxes: volume.settings.iconFont.variableAxes
                font.pixelSize: volume.settings.iconSize
            }
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: volume.text
            textFormat: Text.PlainText
            color: volume.settings.textColor
            font: volume.settings.font
        }
        // Text {
        //     anchors.verticalCenter: parent.verticalCenter
        //     text: audio.available ? `${audio.volume}%` : "--"
        //     color: volume.settings.textColor
        //     font: volume.settings.font
        // }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                volume.togglePopup()
            else
                volume.bar.showWidgetMenu(volume, "Volume", [
                    ["\ue050", audio.muted ? Strings.tr("Unmute") : Strings.tr("Mute"), () => audio.toggleMute()]
                ])
        }
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta === 0 || !audio.available) return
            const level = Math.max(0, Math.min(100, audio.volume + ((delta > 0) !== volume.settings.invertWheel ? volume.settings.scrollStep : -volume.settings.scrollStep)))
            audio.setVolume(level)
            figure.tell(level)
        }
    }

    component Words: Glass.PanelText { theme: volume.theme }
    // The parts of a panel that belong together
    component Card: Rectangle {
        Layout.fillWidth: true
        radius: 16
        color: Qt.alpha("#ffffff", 0.045)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.075)
    }
    component Tool: Glass.SymbolButton {
        systemReducedMotion: volume.reducedMotion
        textColor: volume.settings.popupTextColor
        focusPolicy: Qt.StrongFocus
        ToolTip.visible: hovered
        ToolTip.delay: 500
        ToolTip.text: tip
    }

    Glass.GlassPanel {
        id: popup
        property bool appsOpen: volume.settings.appsExpanded
        owner: volume
        title: Strings.tr("Volume")
        width: volume.settings.popupWidth
        font: volume.settings.popupFont
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: -4
            Layout.rightMargin: -6
            spacing: 2
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Words { Layout.fillWidth: true; text: Strings.tr("Sound"); size: 16; font.weight: Font.DemiBold }
                Words { Layout.fillWidth: true; visible: audio.devices.length < 2; text: audio.deviceName || Strings.tr("No audio device"); size: 11; rank: 2 }
            }
            Tool { enabled: audio.available; checked: audio.muted; glyph: "\ue04f"; tip: audio.muted ? Strings.tr("Unmute") : Strings.tr("Mute"); onClicked: audio.toggleMute() }
            Tool { glyph: "\ue8b8"; tip: Strings.tr("Sound settings"); onClicked: { Qt.openUrlExternally("ms-settings:sound"); popup.close() } }
        }

        Glass.GlassLevel {
            objectName: "master"
            Layout.fillWidth: true
            orientation: Qt.Horizontal
            corner: 20
            glyphSize: 20
            systemReducedMotion: volume.reducedMotion
            darkSurface: volume.theme.dark
            enabled: audio.available
            value: audio.available ? audio.volume : 0
            glyph: volume.icon(Math.round(amount), audio.muted)
            words: audio.muted ? Strings.tr("Muted") : Strings.tr("%1%").arg(Math.round(amount))
            // Muted it only shows where the level was left
            fillInk: Qt.alpha(volume.settings.accentColor, audio.muted ? 0.22 : 0.92)
            inkOnFill: audio.muted ? volume.theme.colors.text : volume.theme.colors.textOnAccent
            inkOnPane: volume.theme.colors.text
            font.family: volume.settings.popupFont.family
            Accessible.name: Strings.tr("Volume")
            onPicked: value => audio.setVolume(Math.round(value))
            glyphActs: true
            onGlyphClicked: audio.toggleMute()
            onHandled: if (volume.settings.beepOnRelease) audio.beep()
        }

        Words { Layout.topMargin: 4; visible: devices.visible; text: Strings.tr("Output devices"); size: 11; rank: 1; font.weight: Font.DemiBold }
        Card {
            id: devices
            visible: audio.devices.length > 1
            implicitHeight: deviceRows.implicitHeight + 8
            Column {
                id: deviceRows
                x: 4; y: 4
                width: parent.width - 8
                Repeater {
                    model: audio.devices
                    delegate: Glass.GlassAction {
                        id: device
                        required property var modelData
                        readonly property bool current: modelData.current === true
                        // Windows writes "Speakers (Realtek Audio)"
                        readonly property var parts: /^(.+?)\s*\((.+)\)\s*$/.exec(modelData.name) ?? [modelData.name, modelData.name, ""]
                        width: deviceRows.width
                        implicitHeight: 46
                        quiet: true
                        padding: 0; leftPadding: 8; rightPadding: 12; topPadding: 0; bottomPadding: 0
                        opticalKind: "volume-device"
                        opticalCornerRadius: 12
                        systemReducedMotion: volume.reducedMotion
                        focusPolicy: Qt.StrongFocus
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData.name
                        Accessible.checked: current
                        ToolTip.visible: hovered && (deviceName.truncated || deviceMaker.truncated)
                        ToolTip.delay: 500
                        ToolTip.text: modelData.name
                        onClicked: audio.setDevice(modelData.id)
                        contentItem: RowLayout {
                            spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                radius: 15
                                color: device.current ? volume.settings.accentColor : Qt.alpha("#ffffff", 0.09)
                                Behavior on color { ColorAnimation { duration: volume.reducedMotion ? 0 : 120 } }
                                Glass.Symbol {
                                    anchors.centerIn: parent
                                    text: volume.deviceGlyph(device.modelData.name)
                                    size: 17
                                    color: device.current ? volume.theme.colors.textOnAccent : volume.theme.colors.text
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 0
                                Words { id: deviceName; Layout.fillWidth: true; text: device.parts[1]; size: 12; font.weight: device.current ? Font.DemiBold : Font.Normal }
                                Words { id: deviceMaker; Layout.fillWidth: true; visible: text !== ""; text: device.parts[2]; size: 11; rank: 1 }
                            }
                            Glass.Symbol { visible: device.current; text: "\ue5ca"; size: 17; color: volume.theme.colors.text }
                        }
                    }
                }
            }
        }

        Glass.GlassAction {
            id: appsHead
            objectName: "appsHead"
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: -6
            visible: volume.settings.showApps && audio.apps.length > 0
            Layout.leftMargin: -8
            Layout.rightMargin: -8
            implicitHeight: 28
            quiet: true
            leftPadding: 8; rightPadding: 8
            opticalKind: "volume-apps"
            opticalCornerRadius: 10
            systemReducedMotion: volume.reducedMotion
            focusPolicy: Qt.StrongFocus
            Accessible.name: popup.appsOpen ? Strings.tr("Hide app volumes") : Strings.tr("Show app volumes")
            onClicked: popup.appsOpen = !popup.appsOpen
            contentItem: RowLayout {
                Words { Layout.fillWidth: true; text: Strings.tr("Apps"); size: 11; rank: 1; font.weight: Font.DemiBold }
                Glass.Symbol { text: popup.appsOpen ? "\ue5ce" : "\ue5cf"; size: 17; color: volume.theme.colors.textSecondary }
            }
        }
        Card {
            visible: appsHead.visible && popup.appsOpen
            implicitHeight: apps.implicitHeight + 12
            Column {
                id: apps
                x: 10; y: 6
                width: parent.width - 28
                Repeater {
                    model: audio.apps
                    delegate: RowLayout {
                        id: app
                        required property var modelData
                        width: apps.width
                        height: 50
                        spacing: 10
                        Glass.GlassAction {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            quiet: true
                            padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                            opticalKind: "volume-app-icon"
                            opticalCornerRadius: 10
                            systemReducedMotion: volume.reducedMotion
                            focusPolicy: Qt.StrongFocus
                            Accessible.name: app.modelData.muted ? Strings.tr("Unmute %1").arg(app.modelData.name) : Strings.tr("Mute %1").arg(app.modelData.name)
                            ToolTip.visible: hovered
                            ToolTip.delay: 500
                            ToolTip.text: app.modelData.muted ? Strings.tr("Unmute") : Strings.tr("Mute")
                            onClicked: audio.setAppMuted(app.modelData.key, !app.modelData.muted)
                            contentItem: Item {
                                Image {
                                    anchors.centerIn: parent
                                    width: 24; height: 24
                                    source: app.modelData.icon
                                    sourceSize: Qt.size(48, 48)
                                    opacity: app.modelData.muted ? 0.4 : 1
                                }
                                Rectangle {
                                    anchors { right: parent.right; bottom: parent.bottom; margins: 1 }
                                    visible: app.modelData.muted
                                    width: 15; height: 15; radius: 7.5
                                    color: volume.theme.colors.text
                                    Glass.Symbol { anchors.centerIn: parent; text: "\ue04f"; size: 11; color: volume.theme.colors.textOnAccent }
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: -4
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Words { Layout.fillWidth: true; text: app.modelData.name; size: 12; rank: app.modelData.muted ? 2 : 0 }
                                Words { text: app.modelData.muted ? Strings.tr("Muted") : Strings.tr("%1%").arg(Math.round(appSlider.value)); size: 11; rank: app.modelData.muted ? 2 : 1 }
                            }
                            Glass.GlassSlider {
                                id: appSlider
                                Layout.fillWidth: true
                                // The rail begins and ends under the words
                                Layout.leftMargin: -11
                                Layout.rightMargin: -11
                                Layout.preferredHeight: 26
                                systemReducedMotion: volume.reducedMotion
                                accent: volume.theme.colors.accent
                                darkSurface: volume.theme.dark
                                focusPolicy: Qt.StrongFocus
                                from: 0
                                to: 100
                                value: app.modelData.volume
                                opacity: app.modelData.muted ? 0.5 : 1
                                onSteered: value => audio.setAppVolume(app.modelData.key, Math.round(value))
                                onPressedChanged: if (!pressed && volume.settings.beepOnRelease) audio.beep()
                                Accessible.name: Strings.tr("Volume of %1").arg(app.modelData.name)
                            }
                        }
                    }
                }
            }
        }
    }
}
