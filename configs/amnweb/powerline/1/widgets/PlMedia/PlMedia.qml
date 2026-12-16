pragma ComponentBehavior: Bound

// What's playing as a powerline segment, pointed at both ends in the middle of the bar, with a thin progress line under
// the track. It hides while nothing plays. A click opens the player: cover, track, position and controls. A middle
// click plays or pauses, a right click skips to the next track.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Icons: QtObject {
        property string music
        property string play
        property string pause
        property string previous
        property string next
        property string shuffle
        property string repeatAll
        property string repeatOne
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 6
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // {title}, {artist} and {album}; parts left empty by the player are dropped with the text around them
        property string label: "{title} — {artist}"
        // The widest the track's text gets on the bar, in pixels
        property int maxWidth: 280
        // The progress line under the track
        property bool showProgress: true
        // Keeps the segment while a track is paused
        property bool showPaused: true
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: 13
        readonly property Icons icons: Icons {
            music: "\uec4f"
            play: "\uf5b0"
            pause: "\uf8ae"
            previous: "\uf8ac"
            next: "\uf8ad"
            shuffle: "\ue8b1"
            repeatAll: "\ue8ee"
            repeatOne: "\ue8ed"
        }
        property int popupWidth: 360
        property int coverSize: 76
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color coverColor: theme.colors.card
        property color activeColor: theme.colors.accent
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 14
        popupTitleFont.weight: Font.Bold
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property bool active: player.available && player.title !== "" && (player.playing || settings.showPaused)
    readonly property string text: {
        let value = settings.label
        for (const [key, part] of [["title", player.title], ["artist", player.artist], ["album", player.albumTitle]]) {
            value = part !== "" ? value.replace(`{${key}}`, part)
                : value.replace(new RegExp(`\\s*\\S?\\s*\\{${key}\\}|\\{${key}\\}\\s*\\S?\\s*`), "")
        }
        return value.trim()
    }
    readonly property real progress: player.duration > 0 ? player.position / player.duration : 0

    function clock(seconds: real): string {
        const whole = Math.max(0, Math.floor(seconds))
        return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`
    }

    visible: active
    implicitWidth: active ? segment.implicitWidth : 0
    implicitHeight: segment.implicitHeight

    // Brings the player's app to the front and closes the popup
    function openPlayer() {
        player.openApp()
        popup.close()
    }

    Component.onDestruction: popup.hide()

    NowPlaying {
        id: player

        positionInterval: popup.visible ? 500 : 1000
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        dimmed: !player.playing
        showToolTip: !popup.visible
        toolTip: player.appName
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                player.playPause()
            else if (mouse.button === Qt.RightButton)
                player.next()
            else
                popup.toggle()
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: player.playing ? root.settings.icons.play : root.settings.icons.pause
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Label {
                width: Math.min(implicitWidth, root.settings.maxWidth)
                text: root.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: segment.shownInk
            }

            Meter {
                visible: root.settings.showProgress && player.duration > 0
                width: parent.width
                height: 2
                value: root.progress
                fillColor: segment.shownInk
                trackColor: Qt.alpha(segment.shownInk, 0.25)
            }
        }
    }

    PlPopup {
        id: popup

        host: root
        bar: root.bar
        theme: root.theme
        font: root.settings.popupFont
        tone: root.settings.tone
        glyph: root.settings.icons.music
        heading: qsTr("media")
        detail: player.appName
        detailClickable: player.available
        popupWidth: root.settings.popupWidth
        onDetailClicked: root.openPlayer()

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Item {
                implicitWidth: root.settings.coverSize
                implicitHeight: root.settings.coverSize

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: root.settings.coverColor

                    Text {
                        anchors.centerIn: parent
                        text: root.settings.icons.music
                        textFormat: Text.PlainText
                        color: root.settings.popupSecondaryTextColor
                        font.family: root.settings.iconFont.family
                        font.pixelSize: 26
                    }
                }

                Image {
                    id: cover

                    anchors.fill: parent
                    source: player.thumbnail
                    sourceSize: Qt.size(root.settings.coverSize * 2, root.settings.coverSize * 2)
                    fillMode: Image.PreserveAspectCrop
                    mipmap: true
                    visible: false
                }

                MultiEffect {
                    anchors.fill: cover
                    source: cover
                    visible: player.thumbnail !== "" && cover.status === Image.Ready
                    maskEnabled: true
                    maskSource: coverMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

                Item {
                    id: coverMask

                    anchors.fill: parent
                    layer.enabled: true
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: "black"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: player.available
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openPlayer()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: player.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: root.settings.popupTextColor
                    font: root.settings.popupTitleFont
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: player.artist
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: player.albumTitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupSecondaryTextColor
                    opacity: 0.8
                    font: root.settings.popupFont
                }
            }
        }

        // The position, which a drag moves where the player allows it
        ColumnLayout {
            Layout.fillWidth: true
            visible: player.duration > 0
            spacing: 0

            PlSlider {
                id: seek

                theme: root.theme
                Layout.fillWidth: true
                from: 0
                to: player.duration
                value: player.position
                enabled: player.canSeek
                onMoved: player.seek(value)
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: root.clock(seek.pressed ? seek.value : player.position)
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: root.clock(player.duration)
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            IconButton {
                theme: root.theme
                glyph: root.settings.icons.shuffle
                label: qsTr("Shuffle")
                iconSize: 13
                visible: player.canShuffle
                color: player.shuffle ? root.settings.activeColor : root.settings.popupSecondaryTextColor
                onClicked: player.toggleShuffle()
            }

            IconButton {
                theme: root.theme
                glyph: root.settings.icons.previous
                label: qsTr("Previous")
                enabled: player.canPrevious
                onClicked: player.previous()
            }

            IconButton {
                theme: root.theme
                size: 42
                iconSize: 17
                highlighted: true
                glyph: player.playing ? root.settings.icons.pause : root.settings.icons.play
                label: player.playing ? qsTr("Pause") : qsTr("Play")
                enabled: player.canPlayPause
                onClicked: player.playPause()
            }

            IconButton {
                theme: root.theme
                glyph: root.settings.icons.next
                label: qsTr("Next")
                enabled: player.canNext
                onClicked: player.next()
            }

            IconButton {
                theme: root.theme
                glyph: player.repeat === "track" ? root.settings.icons.repeatOne : root.settings.icons.repeatAll
                label: qsTr("Repeat")
                iconSize: 13
                visible: player.canRepeat
                color: player.repeat !== "none" ? root.settings.activeColor : root.settings.popupSecondaryTextColor
                onClicked: player.cycleRepeat()
            }
        }
    }
}
