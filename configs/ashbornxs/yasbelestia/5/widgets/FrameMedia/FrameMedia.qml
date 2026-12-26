pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../FrameWelcome"

Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int padding: 4
    property int itemSize: 30
    property color pillColor: theme.colors.card
    property color buttonColor: theme.colors.hover
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color accentColor: theme.colors.accent

    readonly property bool isVertical: Boolean(bar.vertical)
    property bool popoutOpen: false

    implicitWidth: visible ? pill.implicitWidth : 0
    implicitHeight: visible ? pill.implicitHeight : 0
    visible: ThemeSettings.mediaWidget && player.available && player.title !== ""

    NowPlaying {
        id: player
        // Poll every second only while visible, playing, and time is shown (horizontal bar or open popout)
        positionInterval: root.visible && player.playing && (!root.isVertical || root.popoutOpen) ? 1000 : 30000
    }

    Process {
        id: appLauncher
    }

    function openPlayerApp() {
        if (appLauncher.running) return

        const proc = (player.process || "").toLowerCase()
        if (proc.includes("spotify") || (player.appId || "").toLowerCase().includes("spotify")) {
            appLauncher.command = ["explorer.exe", "spotify:"]
        } else if (player.process !== "") {
            const cleanName = player.process.replace(/\.exe$/i, "").replace(/'/g, "''")
            appLauncher.command = [
                "powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command",
                "$procs = Get-Process -Name '" + cleanName + "' -ErrorAction SilentlyContinue; " +
                "$win = $procs | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1; " +
                "if ($win) { (New-Object -ComObject WScript.Shell).AppActivate($win.Id) } " +
                "else { $exe = ($procs | Where-Object { $_.Path } | Select-Object -First 1).Path; if ($exe) { Start-Process -FilePath $exe } }"
            ]
        } else {
            return
        }
        appLauncher.run()
    }

    function formatTime(sec: real): string {
        if (isNaN(sec) || sec <= 0) return "00:00"
        const total = Math.floor(sec)
        const m = Math.floor(total / 60)
        const s = total % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    function sourceDisplayName(): string {
        if (player.appName && player.appName !== "") return player.appName
        const raw = (player.process || player.appId || "Media").replace(/\.exe$/i, "")
        return raw.charAt(0).toUpperCase() + raw.slice(1)
    }

    // Lightweight circular album cover (optionally spinning with center spindle hole)
    component VinylDisc: Item {
        id: disc
        property int discSize: 30
        property bool showCenterHole: false
        property bool showBorder: false
        property bool spinning: true

        readonly property real dpr: root.Window.devicePixelRatio || 1
        readonly property bool hasCover: player.thumbnail !== "" && coverImg.status === Image.Ready

        implicitWidth: discSize
        implicitHeight: discSize

        Rectangle {
            visible: disc.showBorder
            anchors.centerIn: parent
            width: disc.discSize + 4
            height: disc.discSize + 4
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(root.accentColor, 0.5)
        }

        Item {
            id: rotatingContainer
            width: disc.discSize
            height: disc.discSize
            anchors.centerIn: parent

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 14000
                loops: Animation.Infinite
                running: disc.spinning && root.visible
                paused: running && !player.playing
            }

            Rectangle {
                id: circleMask
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }

            Image {
                id: coverImg
                anchors.fill: parent
                visible: disc.hasCover
                asynchronous: true
                source: player.thumbnail
                sourceSize: Qt.size(
                    Math.max(1, Math.ceil(disc.discSize * disc.dpr)),
                    Math.max(1, Math.ceil(disc.discSize * disc.dpr))
                )
                fillMode: Image.PreserveAspectCrop
                smooth: true
                layer.enabled: visible
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: circleMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                visible: !disc.hasCover
                color: root.buttonColor

                Text {
                    anchors.centerIn: parent
                    text: "music_note"
                    font.family: root.theme.bar.iconFont.family
                    font.pixelSize: disc.discSize * 0.5
                    color: root.textColor
                }
            }

            Rectangle {
                visible: disc.showCenterHole
                width: Math.max(8, disc.discSize * 0.11)
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color: root.pillColor
                border.width: 1
                border.color: Qt.alpha(root.textColor, 0.25)
            }
        }
    }

    component ControlBtn: Rectangle {
        id: btn
        required property string glyph
        property int btnSize: root.itemSize
        property int iconSize: 16
        property bool highlighted: false
        property bool transparentBg: false
        property bool activeState: false
        property bool actionEnabled: true
        signal clicked

        width: btnSize
        height: btnSize
        radius: highlighted ? 12 : height / 2
        opacity: actionEnabled ? 1.0 : 0.38
        color: {
            if (!actionEnabled) {
                if (highlighted) return root.accentColor
                if (activeState) return Qt.alpha(root.accentColor, 0.18)
                return transparentBg ? "transparent" : root.buttonColor
            }
            if (highlighted) return hoverHandler.hovered ? Qt.lighter(root.accentColor, 1.15) : root.accentColor
            if (activeState) return hoverHandler.hovered ? Qt.alpha(root.accentColor, 0.28) : Qt.alpha(root.accentColor, 0.18)
            if (transparentBg) return hoverHandler.hovered ? Qt.alpha(root.textColor, 0.1) : "transparent"
            return hoverHandler.hovered ? Qt.alpha(root.accentColor, 0.22) : root.buttonColor
        }

        Text {
            anchors.centerIn: parent
            text: btn.glyph
            font.family: root.theme.bar.iconFont.family
            font.pixelSize: btn.iconSize
            color: {
                if (btn.highlighted) return root.pillColor
                if (btn.activeState || (btn.actionEnabled && hoverHandler.hovered)) return root.accentColor
                return root.textColor
            }
        }

        HoverHandler {
            id: hoverHandler
            enabled: btn.actionEnabled
            cursorShape: btn.actionEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        TapHandler {
            enabled: btn.actionEnabled
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: btn.clicked()
        }
    }

    // Horizontal bar layout component (loaded only on horizontal bars)
    Component {
        id: horizontalBarComponent

        RowLayout {
            spacing: 8

            Item {
                implicitWidth: leftRow.implicitWidth
                implicitHeight: root.itemSize

                RowLayout {
                    id: leftRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    VinylDisc {
                        discSize: root.itemSize
                        showCenterHole: false
                        showBorder: false
                        spinning: false
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.maximumWidth: 150

                        Text {
                            Layout.fillWidth: true
                            text: player.title || qsTr("No Media")
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 11
                            font.bold: true
                            elide: Text.ElideRight
                            color: leftHover.hovered ? root.accentColor : root.textColor
                        }

                        Text {
                            text: root.formatTime(player.position) + " / " + root.formatTime(player.duration)
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 10
                            font.features: ({ "tnum": 1 })
                            color: root.secondaryColor
                        }
                    }
                }

                HoverHandler {
                    id: leftHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.openPlayerApp()
                }
            }

            RowLayout {
                spacing: 4

                ControlBtn {
                    glyph: "skip_previous"
                    actionEnabled: player.canPrevious
                    onClicked: player.previous()
                }

                ControlBtn {
                    glyph: player.playing ? "pause" : "play_arrow"
                    actionEnabled: player.canPlayPause
                    onClicked: player.playPause()
                }

                ControlBtn {
                    glyph: "skip_next"
                    actionEnabled: player.canNext
                    onClicked: player.next()
                }
            }
        }
    }

    // Vertical bar layout component (loaded only on vertical bars)
    Component {
        id: verticalBarComponent

        Item {
            implicitWidth: root.itemSize
            implicitHeight: root.itemSize

            VinylDisc {
                anchors.centerIn: parent
                discSize: root.itemSize
                showCenterHole: false
                showBorder: false
                spinning: false
                opacity: vertHover.hovered ? 0.35 : 1.0

                Behavior on opacity {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(root.pillColor, 0.45)
                opacity: vertHover.hovered ? 1.0 : 0.0

                Behavior on opacity {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    text: player.playing ? "pause" : "play_arrow"
                    font.family: root.theme.bar.iconFont.family
                    font.pixelSize: 18
                    color: root.textColor
                }
            }

            HoverHandler {
                id: vertHover
                enabled: player.canPlayPause
                cursorShape: player.canPlayPause ? Qt.PointingHandCursor : Qt.ArrowCursor
            }

            TapHandler {
                enabled: player.canPlayPause
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: player.playPause()
            }
        }
    }

    // Main pill container on the bar
    Rectangle {
        id: pill
        anchors.centerIn: parent
        implicitWidth: (barLayoutLoader.item ? barLayoutLoader.item.implicitWidth : root.itemSize) + 2 * root.padding
        implicitHeight: (barLayoutLoader.item ? barLayoutLoader.item.implicitHeight : root.itemSize) + 2 * root.padding
        radius: Math.min(implicitWidth, implicitHeight) / 2
        color: root.pillColor

        Loader {
            id: barLayoutLoader
            anchors.centerIn: parent
            sourceComponent: root.isVertical ? verticalBarComponent : horizontalBarComponent
        }
    }

    // Native sliding bar popout (frameless, with smooth transition from the bar)
    property Component popout: Component {
        Item {
            id: popoutRoot
            implicitWidth: 445
            implicitHeight: Math.max(185, popoutRow.implicitHeight + 16)

            Component.onCompleted: root.popoutOpen = true
            Component.onDestruction: root.popoutOpen = false

            RowLayout {
                id: popoutRow
                anchors.fill: parent
                anchors.margins: 8
                spacing: 18

                // Left: spinning vinyl disc surrounded by a single-Canvas radial visualizer
                Item {
                    id: visualizerContainer
                    readonly property int discDiameter: 118
                    Layout.preferredWidth: 164
                    Layout.preferredHeight: 164
                    Layout.alignment: Qt.AlignVCenter

                    AudioLevels {
                        id: visualizer
                        bands: 44
                        running: popoutRoot.visible && player.playing
                        onLevelsChanged: radialCanvas.requestPaint()
                    }

                    Canvas {
                        id: radialCanvas
                        anchors.fill: parent

                        onVisibleChanged: {
                            if (visible) radialCanvas.requestPaint()
                        }

                        Connections {
                            target: root
                            function onAccentColorChanged() { radialCanvas.requestPaint() }
                        }

                        Connections {
                            target: player
                            function onPlayingChanged() { radialCanvas.requestPaint() }
                            function onTitleChanged() { radialCanvas.requestPaint() }
                        }

                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            const cx = width / 2
                            const cy = height / 2
                            const innerR = visualizerContainer.discDiameter / 2 + 5
                            const count = visualizer.bands
                            const step = (Math.PI * 2) / count

                            ctx.lineWidth = 2.5
                            ctx.lineCap = "round"

                            for (let i = 0; i < count; i++) {
                                const level = player.playing ? (visualizer.levels[i] ?? 0) : 0
                                const barLen = 2.5 + level * 15
                                const angle = i * step - Math.PI / 2
                                const cosA = Math.cos(angle)
                                const sinA = Math.sin(angle)

                                ctx.strokeStyle = Qt.alpha(root.accentColor, player.playing ? (0.35 + 0.65 * level) : 0.28)
                                ctx.beginPath()
                                ctx.moveTo(cx + cosA * innerR, cy + sinA * innerR)
                                ctx.lineTo(cx + cosA * (innerR + barLen), cy + sinA * (innerR + barLen))
                                ctx.stroke()
                            }
                        }
                    }

                    VinylDisc {
                        anchors.centerIn: parent
                        discSize: visualizerContainer.discDiameter
                        showCenterHole: true
                        showBorder: true
                        spinning: popoutRoot.visible
                    }
                }

                // Right column: source badge, track info, progress, controls
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    // Top row: static source badge
                    RowLayout {
                        Layout.fillWidth: true

                        Rectangle {
                            height: 24
                            implicitWidth: sourceBadgeRow.implicitWidth + 16
                            radius: 12
                            color: Qt.alpha(root.textColor, 0.08)

                            RowLayout {
                                id: sourceBadgeRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: "album"
                                    font.family: root.theme.bar.iconFont.family
                                    font.pixelSize: 13
                                    color: root.accentColor
                                }

                                Text {
                                    text: root.sourceDisplayName()
                                    font.family: root.theme.popup.font.family
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: root.textColor
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    // Track title and artist
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: popupTitleText.implicitHeight

                            Text {
                                id: popupTitleText
                                width: parent.width
                                text: player.title || qsTr("No Media")
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 16
                                font.bold: true
                                elide: Text.ElideRight
                                color: popupTitleHover.hovered ? root.accentColor : root.textColor
                            }

                            HoverHandler {
                                id: popupTitleHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                gesturePolicy: TapHandler.ReleaseWithinBounds
                                onTapped: root.openPlayerApp()
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: {
                                const parts = []
                                if (player.artist) parts.push(player.artist)
                                if (player.albumTitle) parts.push(player.albumTitle)
                                return parts.join(" • ") || qsTr("Unknown Artist")
                            }
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            color: root.secondaryColor
                        }
                    }

                    // Progress bar aligned with track info edges (commits seek once on release)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Item {
                            id: progressTrack
                            Layout.fillWidth: true
                            height: 14

                            readonly property bool isScrubbing: seekMouseArea.pressed
                            property real scrubRatio: 0
                            readonly property real displayRatio: {
                                if (isScrubbing) return scrubRatio
                                if (player.duration <= 0) return 0
                                return Math.max(0, Math.min(1, player.position / player.duration))
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 3
                                radius: 1.5
                                color: Qt.alpha(root.textColor, 0.16)
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width * progressTrack.displayRatio
                                height: 4
                                radius: 2
                                color: root.accentColor
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, parent.width * progressTrack.displayRatio - width / 2))
                                width: 4
                                height: 12
                                radius: 2
                                color: root.accentColor
                            }

                            MouseArea {
                                id: seekMouseArea
                                anchors.fill: parent
                                enabled: player.canSeek && player.duration > 0
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                                function ratioFromX(mx: real): real {
                                    return Math.max(0, Math.min(1, mx / Math.max(1, width)))
                                }

                                onPressed: function(mouse) {
                                    progressTrack.scrubRatio = ratioFromX(mouse.x)
                                }

                                onPositionChanged: function(mouse) {
                                    if (pressed) {
                                        progressTrack.scrubRatio = ratioFromX(mouse.x)
                                    }
                                }

                                onReleased: function(mouse) {
                                    const finalRatio = ratioFromX(mouse.x)
                                    progressTrack.scrubRatio = finalRatio
                                    if (player.duration > 0 && player.canSeek) {
                                        player.seek(player.duration * finalRatio)
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: root.formatTime(progressTrack.isScrubbing ? (progressTrack.scrubRatio * player.duration) : player.position)
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 10
                                font.features: ({ "tnum": 1 })
                                color: root.secondaryColor
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: root.formatTime(player.duration)
                                font.family: root.theme.popup.font.family
                                font.pixelSize: 10
                                font.features: ({ "tnum": 1 })
                                color: root.secondaryColor
                            }
                        }
                    }

                    // Bottom row of playback control buttons
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 12

                        ControlBtn {
                            btnSize: 28
                            iconSize: 15
                            transparentBg: true
                            activeState: player.shuffle
                            actionEnabled: player.canShuffle
                            glyph: "shuffle"
                            onClicked: player.toggleShuffle()
                        }

                        ControlBtn {
                            btnSize: 32
                            iconSize: 18
                            transparentBg: true
                            actionEnabled: player.canPrevious
                            glyph: "skip_previous"
                            onClicked: player.previous()
                        }

                        ControlBtn {
                            btnSize: 38
                            iconSize: 20
                            highlighted: true
                            actionEnabled: player.canPlayPause
                            glyph: player.playing ? "pause" : "play_arrow"
                            onClicked: player.playPause()
                        }

                        ControlBtn {
                            btnSize: 32
                            iconSize: 18
                            transparentBg: true
                            actionEnabled: player.canNext
                            glyph: "skip_next"
                            onClicked: player.next()
                        }

                        ControlBtn {
                            btnSize: 28
                            iconSize: 15
                            transparentBg: true
                            activeState: String(player.repeat || "none") !== "none"
                            actionEnabled: player.canRepeat
                            glyph: String(player.repeat || "none") === "track" ? "repeat_one" : "repeat"
                            onClicked: player.cycleRepeat()
                        }
                    }
                }
            }
        }
    }
}