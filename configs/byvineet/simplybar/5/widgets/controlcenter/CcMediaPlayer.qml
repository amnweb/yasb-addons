pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Yasb.Themes
import "../bus"

// Control Center now-playing card, in three styles: "compact", "card" and "cover".
Item {
    id: player

    required property Theme theme
    required property var media      // the NowPlaying source
    required property bool hasTrack
    required property color textColor
    required property color mutedColor
    required property color trackColor
    required property color baseAccent

    readonly property var prefs: ControlBus.prefs
    readonly property string style: prefs.ccMediaStyle
    readonly property bool compact: style === "compact"
    readonly property bool cover: style === "cover" && prefs.ccMediaArtwork && artReady
    readonly property bool artReady: art.status === Image.Ready && (media.thumbnail || "") !== ""
    readonly property color accent: prefs.ccMediaAccent && ControlBus.hasMediaAccent ? ControlBus.mediaAccent : baseAccent
    readonly property color onAccent: 0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b > 0.6 ? "#0F172A" : "#FFFFFF"
    // Text over a darkened cover is always light
    readonly property color titleColor: cover ? "#FFFFFF" : textColor
    readonly property color subColor: cover ? Qt.alpha("#FFFFFF", 0.78) : mutedColor
    readonly property bool hasLength: hasTrack && media.duration > 0

    implicitHeight: body.implicitHeight + (cover ? 24 : 0)

    function timeText(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const hours = Math.floor(total / 3600)
        const mins = Math.floor(total / 60) % 60
        const secs = String(total % 60).padStart(2, "0")
        return hours > 0 ? `${hours}:${String(mins).padStart(2, "0")}:${secs}` : `${mins}:${secs}`
    }

    component RoundedArt: Item {
        id: rounded
        property real corner: 18
        required property Item source
        Rectangle { id: mask; anchors.fill: parent; radius: rounded.corner; visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: parent; source: rounded.source; maskEnabled: true; maskSource: mask }
    }

    component ControlButton: Rectangle {
        id: control
        property string glyph
        property string label
        property bool primary: false
        signal clicked()

        implicitWidth: primary ? 36 : 30
        implicitHeight: implicitWidth
        radius: width / 2
        color: primary ? player.accent
            : controlMouse.containsMouse ? Qt.alpha(player.titleColor, 0.12) : "transparent"
        scale: controlMouse.pressed ? 0.91 : 1
        activeFocusOnTab: true
        border.width: activeFocus ? 2 : 0
        border.color: player.titleColor
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: control.clicked()
        Keys.onSpacePressed: control.clicked()
        Keys.onReturnPressed: control.clicked()
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(100) } }

        SbGlyph {
            theme: player.theme
            anchors.centerIn: parent
            text: control.glyph
            font.pixelSize: control.primary ? 21 : 19
            color: control.primary ? player.onAccent : player.titleColor
        }
        MouseArea {
            id: controlMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: control.clicked()
        }
        SbToolTip { theme: player.theme; title: control.label; visible: controlMouse.containsMouse }
    }

    component Transport: RowLayout {
        spacing: player.compact ? 3 : 12
        ControlButton { glyph: "skip_previous"; label: qsTr("Previous"); onClicked: player.media.previous() }
        ControlButton {
            primary: true
            glyph: player.media.playing ? "pause" : "play_arrow"
            label: player.media.playing ? qsTr("Pause") : qsTr("Play")
            onClicked: player.media.playPause()
        }
        ControlButton { glyph: "skip_next"; label: qsTr("Next"); onClicked: player.media.next() }
    }

    // Source image, drawn through the rounded masks
    Image {
        id: art
        width: 400
        height: player.cover ? Math.max(1, Math.round(400 * player.height / Math.max(1, player.width))) : 400
        visible: false
        layer.enabled: true
        source: player.media.thumbnail || ""
        sourceSize: Qt.size(400, 400)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    RoundedArt { anchors.fill: parent; source: art; visible: player.cover; corner: 16 }
    Rectangle { anchors.fill: parent; visible: player.cover; radius: 16; color: Qt.alpha("#000000", 0.58) }

    ColumnLayout {
        id: body
        x: player.cover ? 12 : 0
        y: player.cover ? 12 : 0
        width: player.width - 2 * x
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Item {
                visible: player.prefs.ccMediaArtwork && !player.cover
                Layout.preferredWidth: player.compact ? 52 : 64
                Layout.preferredHeight: Layout.preferredWidth

                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    visible: !player.artReady
                    color: player.trackColor
                    SbGlyph { theme: player.theme; anchors.centerIn: parent; text: "music_note"; font.pixelSize: 22; color: player.mutedColor }
                }
                RoundedArt { anchors.fill: parent; source: art; visible: player.artReady }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: player.compact ? Qt.AlignTop : Qt.AlignVCenter
                Layout.topMargin: player.compact ? 2 : 0
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: player.hasTrack ? player.media.title : qsTr("Nothing playing")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: player.hasTrack ? player.titleColor : player.subColor
                    font.family: player.theme.popup.font.family
                    font.pixelSize: ControlBus.fs(player.compact ? 13 : 14)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    visible: player.prefs.ccMediaArtist && player.hasTrack && (player.media.artist || "").trim() !== ""
                    text: player.media.artist || ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: player.subColor
                    font.family: player.theme.popup.font.family
                    font.pixelSize: ControlBus.fs(11)
                }
            }

            Transport {
                visible: player.compact && player.prefs.ccMediaControls && player.hasTrack
                Layout.alignment: Qt.AlignTop
            }
        }

        // Progress: click or drag to seek
        Item {
            id: seek
            property real dragged: -1
            readonly property real fraction: dragged >= 0 ? dragged
                : player.hasLength ? Math.max(0, Math.min(1, player.media.position / player.media.duration)) : 0

            visible: player.prefs.ccMediaProgress && player.hasLength
            Layout.fillWidth: true
            Layout.preferredHeight: 10
            // Compact: tuck the line beside the artwork, under the title and buttons
            readonly property bool beside: player.compact && player.prefs.ccMediaArtwork && !player.cover
            Layout.leftMargin: beside ? 62 : 0
            Layout.topMargin: beside ? -18 : 0

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: seekMouse.containsMouse || seekMouse.pressed ? 8 : 5
                Behavior on height { NumberAnimation { duration: ControlBus.ms(180); easing.type: Easing.OutBack } }
                radius: height / 2
                color: player.cover ? Qt.alpha("#FFFFFF", 0.28) : player.trackColor
                Rectangle { width: parent.width * seek.fraction; height: parent.height; radius: height / 2; color: player.accent }
            }
            MouseArea {
                id: seekMouse
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                function at(px: real): real { return Math.max(0, Math.min(1, px / width)) }
                onPressed: mouse => seek.dragged = at(mouse.x)
                onPositionChanged: mouse => { if (pressed) seek.dragged = at(mouse.x) }
                onReleased: {
                    if (player.hasLength)
                        player.media.seek(seek.dragged * player.media.duration)
                    seek.dragged = -1
                }
                onCanceled: seek.dragged = -1
            }
        }

        RowLayout {
            visible: !player.compact && player.prefs.ccMediaTimes && player.hasLength
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: player.timeText(seek.fraction * player.media.duration)
                color: player.subColor
                font.family: player.theme.popup.font.family
                font.pixelSize: ControlBus.fs(10)
            }
            Text {
                text: player.timeText(player.media.duration)
                color: player.subColor
                font.family: player.theme.popup.font.family
                font.pixelSize: ControlBus.fs(10)
            }
        }

        Transport {
            visible: !player.compact && player.prefs.ccMediaControls && player.hasTrack
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
