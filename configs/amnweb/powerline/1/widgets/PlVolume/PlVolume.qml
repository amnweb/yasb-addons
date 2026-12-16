pragma ComponentBehavior: Bound

// The sound as a powerline segment: the volume, dimmed while muted. The wheel turns it up and down, a middle click
// mutes. A click opens a slider and the output devices to switch between.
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
        property list<string> levels
        property string muted
        property string check
        property string device
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 2
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // {volume} in percent
        property string label: "{volume}%"
        property string mutedLabel: qsTr("mute")
        // Percent the wheel changes the volume by
        property int step: 2
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            levels: ["\ue992", "\ue993", "\ue994", "\ue995"]
            muted: "\ue74f"
            check: "\ue73e"
            device: "\ue7f5"
        }
        property int popupWidth: 330
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color selectedColor: theme.colors.accent
        property color hoverColor: theme.colors.hover
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        popupIconFont.pixelSize: 13
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string glyph: {
        if (audio.muted || !audio.available)
            return settings.icons.muted
        const levels = settings.icons.levels
        return levels[Math.min(levels.length - 1, Math.floor(audio.volume / 100 * levels.length))]
    }

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    Component.onDestruction: popup.hide()

    AudioOutput {
        id: audio
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        dimmed: audio.muted || !audio.available
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        showToolTip: !popup.visible
        toolTip: audio.deviceName
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                audio.toggleMute()
            else
                popup.toggle()
        }
        onWheel: wheel => {
            const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
            audio.setVolume(Math.max(0, Math.min(100, audio.volume + (delta > 0 ? 1 : -1) * root.settings.step)))
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: audio.muted ? root.settings.mutedLabel
                : root.settings.label.replace("{volume}", String(audio.volume))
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
        glyph: root.glyph
        heading: qsTr("vol")
        detail: audio.deviceName
        popupWidth: root.settings.popupWidth

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            IconButton {
                theme: root.theme
                glyph: root.glyph
                label: audio.muted ? qsTr("Unmute") : qsTr("Mute")
                iconSize: 14
                onClicked: audio.toggleMute()
            }

            PlSlider {
                theme: root.theme
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 1
                value: audio.volume
                enabled: audio.available
                onMoved: audio.setVolume(Math.round(value))
            }

            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: `${audio.volume}%`
                textFormat: Text.PlainText
                color: root.settings.popupTextColor
                font: root.settings.popupFont
            }
        }

        Caption {
            theme: root.theme
            text: qsTr("output")
            visible: audio.devices.length > 1
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: audio.devices.length > 1
            spacing: 2

            Repeater {
                model: audio.devices

                delegate: Rectangle {
                    id: device

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 6
                    color: deviceArea.containsMouse ? root.settings.hoverColor : "transparent"
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: modelData.current

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Text {
                            text: device.modelData.current ? root.settings.icons.check : root.settings.icons.device
                            textFormat: Text.PlainText
                            color: device.modelData.current ? root.settings.selectedColor : root.settings.popupSecondaryTextColor
                            font: root.settings.popupIconFont
                        }

                        Text {
                            Layout.fillWidth: true
                            text: device.modelData.name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.settings.popupTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: root.settings.popupFont.pixelSize
                            font.weight: device.modelData.current ? Font.Bold : Font.Normal
                        }
                    }

                    MouseArea {
                        id: deviceArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: audio.setDevice(device.modelData.id)
                    }
                }
            }
        }
    }
}
