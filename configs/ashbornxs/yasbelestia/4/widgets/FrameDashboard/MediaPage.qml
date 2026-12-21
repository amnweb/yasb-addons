pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Yasb

// Media: the cover as a turning record ringed by the music's bands, the track, a wavy line to seek and the controls;
// the lyrics beside it
Item {
    id: page

    // FrameDashboard, which holds the settings and services this page reads
    required property var dashboard
    readonly property var player: dashboard.services.player
    readonly property var panel: dashboard.services.panel
    readonly property bool shown: panel.visible && dashboard.currentTab === 1
    // The accent a little toward the card, so a near-white scheme doesn't glare
    readonly property color softAccent: Qt.tint(dashboard.accentColor, Qt.alpha(dashboard.cardColor, 0.3))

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

    // A Material Symbols glyph, outlined as the rest of the theme's controls; lit in the accent while `on`
    component IconButton: Text {
        id: button

        property bool on: false
        property alias glyph: button.text
        property real glyphSize: 20
        signal clicked

        color: on ? page.softAccent : !enabled ? page.dashboard.tertiaryColor
            : buttonHover.hovered ? page.dashboard.textColor : page.dashboard.secondaryColor
        font.family: page.dashboard.iconFont.family
        font.pixelSize: glyphSize
        // Filled while on, as the colour alone can't tell on from hover when the accent is near the text colour
        font.variableAxes: Object.assign({}, page.dashboard.iconFont.variableAxes, { "FILL": on ? 1 : 0 })
        padding: 6
        scale: buttonTap.pressed ? 0.88 : 1

        Behavior on color {
            ColorAnimation { duration: 140 }
        }
        Behavior on scale {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            id: buttonHover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: buttonTap

            onTapped: button.clicked()
        }
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row

        anchors.fill: parent
        spacing: dashboard.spacing

        Card {
            id: hero

            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: 640
            implicitHeight: 320

            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 20

                // A round cover with the music's bands rising around it
                Item {
                    id: coverArea

                    readonly property real coverSize: 184
                    readonly property real reach: 34
                    readonly property int bands: 72

                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: coverSize + 2 * (reach + 8)
                    implicitHeight: implicitWidth

                    AudioLevels {
                        id: visualizer

                        bands: coverArea.bands
                        running: page.shown && player.playing
                    }

                    Repeater {
                        model: coverArea.bands

                        delegate: Rectangle {
                            id: band

                            required property int index
                            readonly property real center: coverArea.width / 2
                            readonly property real level: visualizer.levels[index] ?? 0

                            width: 3
                            height: 3 + level * coverArea.reach
                            radius: 1.5
                            color: page.softAccent
                            opacity: 0.35 + 0.65 * level
                            x: center - width / 2
                            y: center - coverArea.coverSize / 2 - 8 - height
                            transform: Rotation {
                                origin.x: band.width / 2
                                origin.y: band.center - band.y
                                angle: band.index * 360 / coverArea.bands
                            }
                        }
                    }

                    // A thin ring in the accent between the bands and the cover
                    Rectangle {
                        anchors.centerIn: parent
                        width: coverArea.coverSize + 8
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: Qt.alpha(page.softAccent, player.playing ? 0.8 : 0.35)

                        Behavior on border.color {
                            ColorAnimation { duration: 300 }
                        }
                    }

                    Item {
                        id: record

                        anchors.centerIn: parent
                        width: coverArea.coverSize
                        height: coverArea.coverSize
                        scale: coverTap.pressed ? 0.96 : coverHover.hovered ? 1.04 : 1

                        Behavior on scale {
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                        }

                        // A slow turn while playing, kept where it stopped when paused
                        RotationAnimation on rotation {
                            from: record.rotation
                            to: record.rotation + 360
                            duration: 24000
                            loops: Animation.Infinite
                            running: player.playing && page.shown
                        }

                        HoverHandler {
                            id: coverHover

                            cursorShape: player.canPlayPause ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }
                        TapHandler {
                            id: coverTap

                            enabled: player.canPlayPause
                            onTapped: player.playPause()
                        }
                        // The wheel on the cover seeks five seconds a notch
                        WheelHandler {
                            enabled: player.canSeek
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => {
                                const to = Math.max(0, Math.min(player.duration, dashboard.playhead + (event.angleDelta.y > 0 ? 5 : -5)))
                                player.seek(to)
                                dashboard.anchor(to)
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: dashboard.trackColor
                            visible: bigCover.status !== Image.Ready

                            Text {
                                anchors.centerIn: parent
                                text: "music_note"
                                color: dashboard.tertiaryColor
                                font.family: dashboard.iconFont.family
                                font.pixelSize: 56
                            }
                        }

                        Image {
                            id: bigCover

                            anchors.fill: parent
                            visible: false
                            source: dashboard.coverBlank ? "" : player.thumbnail
                            cache: false
                            onStatusChanged: dashboard.coverFailed(status)
                            sourceSize: Qt.size(440, 440)
                            fillMode: Image.PreserveAspectCrop
                        }

                        Rectangle {
                            id: bigCoverMask

                            anchors.fill: parent
                            radius: width / 2
                            visible: false
                            layer.enabled: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: bigCover
                            visible: bigCover.status === Image.Ready
                            maskEnabled: true
                            maskSource: bigCoverMask
                        }

                        // The record's hole
                        Rectangle {
                            anchors.centerIn: parent
                            visible: bigCover.status === Image.Ready
                            width: 18
                            height: 18
                            radius: 9
                            color: dashboard.cardColor
                            border.width: 3
                            border.color: dashboard.trackColor
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4

                    // Where the sound comes from, and the pin that keeps the small player under the top bar
                    RowLayout {
                        Layout.fillWidth: true
                        visible: player.available
                        spacing: 8

                        Rectangle {
                            implicitWidth: sourceRow.implicitWidth + 20
                            implicitHeight: 30
                            radius: height / 2
                            color: dashboard.trackColor

                            Row {
                                id: sourceRow

                                anchors.centerIn: parent
                                spacing: 6

                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: dashboard.sourceIcon !== ""
                                    width: 16
                                    height: 16
                                    sourceSize: Qt.size(32, 32)
                                    source: dashboard.sourceIcon
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: dashboard.sourceIcon === ""
                                    text: "music_note"
                                    color: page.softAccent
                                    font.family: dashboard.iconFont.family
                                    font.pixelSize: 16
                                }
                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: player.appName || player.process.replace(/\.exe$/i, "")
                                    color: dashboard.secondaryColor
                                    font.pixelSize: 12
                                    font.weight: 600
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        IconButton {
                            glyph: "push_pin"
                            glyphSize: 18
                            on: dashboard.mediaPinned
                            onClicked: dashboard.togglePin()
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    Text {
                        Layout.fillWidth: true
                        text: player.available ? player.title : qsTr("Nothing playing")
                        color: dashboard.textColor
                        font.family: dashboard.font.family
                        font.pixelSize: 24
                        font.weight: 600
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    Label {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        visible: player.available
                        text: player.albumTitle !== "" ? `${player.artist} · ${player.albumTitle}` : player.artist
                        color: page.softAccent
                        font.pixelSize: 14
                        font.weight: 600
                    }

                    // Shows where a drag would seek to until the button is released; between Windows' reports it follows
                    // the dashboard's own clock, so the wave moves smoothly
                    Item {
                        id: seekBar

                        readonly property real fraction: seekArea.pressed ? seekArea.fraction
                            : player.duration > 0 ? Math.min(1, dashboard.playhead / player.duration) : 0

                        Layout.fillWidth: true
                        Layout.topMargin: 18
                        implicitHeight: 24
                        enabled: player.available && player.canSeek && player.duration > 0

                        Squiggle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: parent.height
                            fraction: seekBar.fraction
                            waving: player.playing && !seekArea.pressed && page.shown
                            thickness: 5
                            wavelength: 34
                            color: page.softAccent
                            trackColor: dashboard.trackColor
                        }

                        // A pill standing across the line, taller under the pointer or in a drag
                        Rectangle {
                            visible: seekBar.enabled
                            anchors.verticalCenter: parent.verticalCenter
                            x: (parent.width - width) * seekBar.fraction
                            width: 6
                            height: seekArea.pressed || seekArea.containsMouse ? 26 : 18
                            radius: width / 2
                            color: page.softAccent

                            Behavior on height {
                                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                            }
                        }

                        MouseArea {
                            id: seekArea

                            property real fraction: 0

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => fraction = Math.max(0, Math.min(1, mouse.x / width))
                            onPositionChanged: mouse => fraction = Math.max(0, Math.min(1, mouse.x / width))
                            onReleased: {
                                player.seek(fraction * player.duration)
                                dashboard.anchor(fraction * player.duration)
                            }
                        }
                    }

                    // Played, and what's left
                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            text: dashboard.timeText(seekBar.fraction * player.duration)
                            color: dashboard.secondaryColor
                            font.pixelSize: 11
                            font.weight: 600
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        // What's left, or the whole length; a click switches
                        Label {
                            text: dashboard.mediaShowTotal ? dashboard.timeText(player.duration)
                                : "-" + dashboard.timeText(Math.max(0, player.duration - seekBar.fraction * player.duration))
                            color: timeHover.hovered ? dashboard.textColor : dashboard.secondaryColor
                            font.pixelSize: 11
                            font.weight: 600

                            HoverHandler {
                                id: timeHover

                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: dashboard.mediaShowTotal = !dashboard.mediaShowTotal
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 8
                        spacing: 16
                        enabled: player.available

                        IconButton {
                            glyph: "shuffle"
                            glyphSize: 17
                            enabled: player.canShuffle
                            on: player.shuffle
                            onClicked: player.toggleShuffle()
                        }
                        IconButton {
                            glyph: "skip_previous"
                            glyphSize: 26
                            enabled: player.canPrevious
                            onClicked: player.previous()
                        }

                        // Round while paused, a rounded square while playing, as Material's expressive players do
                        Rectangle {
                            implicitWidth: 48
                            implicitHeight: 48
                            radius: player.playing ? 16 : 24
                            color: playHover.hovered ? Qt.lighter(page.softAccent, 1.12) : page.softAccent
                            opacity: player.canPlayPause ? 1 : 0.4
                            scale: playTap.pressed ? 0.9 : 1

                            Behavior on radius {
                                NumberAnimation { duration: 320; easing.type: Easing.OutBack }
                            }
                            Behavior on scale {
                                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: player.playing ? "pause" : "play_arrow"
                                color: dashboard.textOnAccentColor
                                font.family: dashboard.iconFont.family
                                font.pixelSize: 22
                            }

                            HoverHandler {
                                id: playHover

                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                id: playTap

                                enabled: player.canPlayPause
                                onTapped: player.playPause()
                            }
                        }

                        IconButton {
                            glyph: "skip_next"
                            glyphSize: 26
                            enabled: player.canNext
                            onClicked: player.next()
                        }
                        IconButton {
                            glyph: player.repeat === "track" ? "repeat_one" : "repeat"
                            glyphSize: 17
                            enabled: player.canRepeat
                            on: player.repeat !== "none"
                            onClicked: player.cycleRepeat()
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }
        }

        // The lyrics, from lrclib.net. Synced ones scroll to the line being sung, which grows, glows with
        // the music's bass and fills letter by letter; the others shrink, fade and blur with distance.
        // Click a synced line to jump to it
        Card {
            id: lyricsCard

            // The bass, 0 to 1, from the cover's visualizer
            readonly property real beat: {
                const levels = visualizer.levels
                const count = Math.min(6, levels.length)
                let sum = 0
                for (let i = 0; i < count; i++)
                    sum += levels[i]
                return count > 0 ? sum / count : 0
            }

            function scrollToCurrent() {
                const item = lyricRepeater.itemAt(dashboard.lyricIndex)
                scroll.to = item ? Math.max(-lyricFlick.topMargin, Math.min(
                    lyricFlick.contentHeight - lyricFlick.height + lyricFlick.bottomMargin,
                    item.y + item.height / 2 - lyricFlick.height / 2)) : -lyricFlick.topMargin
                scroll.restart()
            }

            Layout.fillHeight: true
            implicitWidth: 300
            implicitHeight: 300
            clip: true

            Connections {
                target: dashboard

                function onLyricIndexChanged() {
                    lyricsCard.scrollToCurrent()
                }

                function onLyricsChanged() {
                    scroll.stop()
                    lyricFlick.contentY = -lyricFlick.topMargin
                }
            }

            Flickable {
                id: lyricFlick

                anchors.fill: parent
                anchors.margins: 12
                contentWidth: width
                contentHeight: lyricColumn.height
                // Room above the first line and below the last, so either can sit in the middle
                topMargin: height / 2
                bottomMargin: height / 2
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                NumberAnimation {
                    id: scroll

                    target: lyricFlick
                    property: "contentY"
                    duration: 650
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: dashboard.spatialCurve
                }

                Column {
                    id: lyricColumn

                    width: lyricFlick.width
                    spacing: 14

                    Repeater {
                        id: lyricRepeater

                        model: dashboard.lyrics

                        delegate: Text {
                            id: line

                            required property var modelData
                            required property int index
                            readonly property bool synced: modelData.time >= 0
                            readonly property bool current: index === dashboard.lyricIndex
                            readonly property int distance: synced && dashboard.lyricIndex >= 0
                                ? Math.abs(index - dashboard.lyricIndex) : 0
                            // Whole letters, so the line is rebuilt as each letter lands, not on every frame
                            readonly property int sung: current ? Math.floor(dashboard.sungChars(index, dashboard.lyricTime)) : 0

                            // Narrower than the column, so the grown current line still fits
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: lyricColumn.width / 1.15
                            text: current ? dashboard.karaoke(modelData.text || "…", sung, page.softAccent,
                                    dashboard.tertiaryColor)
                                : dashboard.escapeHtml(modelData.text || "…")
                            textFormat: Text.RichText
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignHCenter
                            color: synced && index < dashboard.lyricIndex ? dashboard.tertiaryColor
                                : dashboard.secondaryColor
                            font.family: dashboard.font.family
                            font.pixelSize: 16
                            font.weight: current ? 700 : 500
                            transformOrigin: Item.Center
                            // The current line stands out: bigger and fully lit; the others step back
                            scale: current ? 1.15 : distance === 0 ? 1 : 0.9
                            opacity: current || distance === 0 ? 1 : Math.max(0.15, 0.6 - (distance - 1) * 0.15)

                            Behavior on scale {
                                NumberAnimation {
                                    duration: 500
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: dashboard.spatialCurve
                                }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                            }

                            // Blur for the lines around, a glow for the current one; lines from three away are
                            // faint enough without either
                            layer.enabled: synced && distance <= 2
                            layer.effect: MultiEffect {
                                blurEnabled: !line.current
                                blur: Math.min(1, line.distance * 0.3)
                                blurMax: 12
                                shadowEnabled: line.current
                                shadowColor: page.softAccent
                                shadowHorizontalOffset: 0
                                shadowVerticalOffset: 0
                                shadowBlur: 0.6
                                shadowOpacity: 0.2 + 0.5 * lyricsCard.beat
                            }

                            TapHandler {
                                enabled: line.synced && player.canSeek
                                onTapped: player.seek(line.modelData.time)
                            }
                        }
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: dashboard.lyrics.length === 0
                text: dashboard.lyricsState === "loading" ? qsTr("Looking for lyrics…")
                    : player.available ? qsTr("No lyrics found") : qsTr("Nothing playing")
                color: dashboard.tertiaryColor
            }
        }
    }
}
