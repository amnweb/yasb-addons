pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb.Themes
import "../_optical" as Glass
import "../Media"
import "../Notes"
import "../_optical/LiquidStrings.js" as Strings

// One control of the Control Center in the size it was given
Loader {
    id: view
    required property ControlSource source
    required property string size
    required property Theme theme
    required property bool reducedMotion
    // The media session, for the media control
    property var player: null
    property var record: null
    property bool showing: true
    // While the panel is edited nothing is switched
    property bool locked: false
    signal heldDown
    readonly property bool icon: size === "1x1"
    // Without room for a switch of its own the whole control is one
    readonly property bool whole: icon || square || (source.kind === "gauge" && (columns === 2 || rows === 2))
    readonly property bool square: size === "2x2"
    readonly property int columns: Number(size[0])
    readonly property int rows: Number(size[2])
    // One cell high it is a capsule, a round one if it is one cell wide too
    // With the lit edge the panel's corner is 34 and its margin 16, so a large box shares its centre with it at 18
    readonly property real corner: source.action ? Math.min(12, height/2) : Math.min(Glass.Edge.light && rows > 1 && columns > 1 ? 18 : 22, width/2, height/2)

    sourceComponent: source.kind === "note" && columns === 3 && rows === 2 ? noteCard : source.kind === "media" ? (square ? mediaSquare : rows > 1 ? mediaCard : mediaRow)
        : source.kind === "level" && !icon ? (rows > 1 ? column : row)
        : source.kind === "meter" ? usage : source.kind === "gauge" && (columns < 3 || rows > 1 || !source.switchable) ? gauge : icon ? button : square ? block : tile

    component Ink: Glass.PanelText { theme: view.theme }
    component Card: Rectangle {
        property bool opticalHover: true
        property real opticalCornerRadius: radius
        radius: view.corner
        color: Qt.alpha("#ffffff", 0.065)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.095)
        Glass.TileRim {}
    }
    component Pressable: Button {
        id: pressable
        property real opticalCornerRadius: view.corner
        Accessible.name: view.source.title + (view.source.detail ? ", " + view.source.detail : "")
        enabled: view.source.enabled
        activeFocusOnTab: !view.locked
        padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
        leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        onClicked: if (!view.locked) { if (view.whole && view.source.switchable) view.source.switched(); else view.source.activated() }
        onPressAndHold: view.heldDown()
        TapHandler {
            enabled: !view.locked && view.whole && view.source.switchable
            acceptedButtons: Qt.RightButton
            onTapped: view.source.activated()
        }
        background: Rectangle {
            radius: view.corner
            // An icon that is on is filled, as it has no words to say so
            readonly property bool filled: view.icon && view.source.on
            color: filled ? Qt.alpha(view.theme.colors.accent, pressable.down ? 0.75 : 0.92)
                : view.source.action ? Qt.alpha("#ffffff", pressable.down ? 0.10 : 0)
                : Qt.alpha("#ffffff", (view.source.on ? 0.16 : 0.065) + (pressable.down ? 0.06 : 0))
            border.width: pressable.visualFocus ? 2 : 1
            border.color: Qt.alpha("#ffffff", pressable.visualFocus ? 0.53 : view.source.on ? 0.30 : view.source.action ? 0.20 : 0.10)
            Behavior on color { ColorAnimation { duration: view.reducedMotion ? 0 : 120 } }
            // Not on an icon that is on: it is filled white, and that is what says so
            Glass.TileRim { off: parent.filled }
        }
    }

    Component {
        id: button
        Pressable {
            id: small
            ToolTip.visible: hovered && !view.locked
            ToolTip.delay: view.source.action ? 150 : 500
            ToolTip.text: view.source.switchable ? Accessible.name + "\n" + Strings.tr("Right click for more") : Accessible.name
            contentItem: Item {
                opacity: view.source.enabled ? 1 : 0.45
                Glass.Symbol {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: view.source.glyphShift
                    text: view.source.glyph
                    size: 20
                    color: view.source.on ? view.theme.colors.textOnAccent : view.theme.colors.text
                }
            }
        }
    }

    // A switch as a square: its name stands on the same line as that of a gauge beside it
    Component {
        id: block
        Pressable {
            ToolTip.visible: hovered && !view.locked
            ToolTip.delay: 500
            ToolTip.text: view.source.switchable ? Accessible.name + "\n" + Strings.tr("Right click for more") : Accessible.name
            contentItem: Item {
                opacity: view.source.enabled ? 1 : 0.45
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 14 }
                    width: 44; height: 44; radius: view.source.action ? 12 : 22
                    color: view.source.on ? view.theme.colors.accent : Qt.alpha("#ffffff", 0.09)
                    Behavior on color { ColorAnimation { duration: view.reducedMotion ? 0 : 120 } }
                    Glass.Symbol {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: view.source.glyphShift
                        text: view.source.glyph
                        size: 23
                        color: view.source.on ? view.theme.colors.textOnAccent : view.theme.colors.text
                    }
                }
                Ink {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 9 }
                    horizontalAlignment: Text.AlignHCenter
                    text: view.source.caption || view.source.title
                    size: 11
                    font.weight: Font.DemiBold
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                }
            }
        }
    }

    Component {
        id: gauge
        Pressable {
            ToolTip.visible: hovered && !view.locked
            ToolTip.delay: 500
            ToolTip.text: [view.source.title, view.source.figure, view.source.detail].filter(text => text !== "").join(", ") + (view.source.switchable ? "\n" + Strings.tr("Right click for more") : "")
            Accessible.name: [view.source.title, view.source.figure, view.source.detail].filter(text => text !== "").join(", ")
            contentItem: GaugeFace { source: view.source; theme: view.theme; columns: view.columns; rows: view.rows; filled: view.icon && view.source.on }
        }
    }

    Component {
        id: tile
        Pressable {
            id: wide
            ToolTip.visible: hovered && detail.truncated
            ToolTip.delay: 500
            ToolTip.text: view.source.detail
            contentItem: RowLayout {
                opacity: view.source.enabled ? 1 : 0.45
                spacing: 8
                Rectangle {
                    Layout.leftMargin: 7
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: view.source.action ? 9 : 15
                    color: view.source.on ? Qt.darker(view.theme.colors.accent, disc.containsMouse ? 1.1 : 1) : Qt.alpha("#ffffff", disc.containsMouse ? 0.2 : 0.09)
                    border.width: disc.activeFocus ? 2 : 0
                    border.color: view.theme.colors.text
                    scale: disc.pressed ? 0.88 : 1
                    Behavior on scale { NumberAnimation { duration: view.reducedMotion ? 0 : 110; easing.type: Easing.OutCubic } }
                    // The icon is a switch of its own. Its area reaches to the edges of the tile, so it is easy to hit.
                    MouseArea {
                        id: disc
                        anchors { fill: parent; margins: -7 }
                        enabled: view.source.switchable && !view.locked
                        hoverEnabled: enabled
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        activeFocusOnTab: enabled
                        Accessible.role: Accessible.CheckBox
                        Accessible.ignored: !enabled
                        Accessible.checked: view.source.on
                        Accessible.name: view.source.switchTitle
                        Accessible.onPressAction: view.source.switched()
                        Keys.onSpacePressed: view.source.switched()
                        Keys.onReturnPressed: view.source.switched()
                        property bool heldLong: false
                        onPressed: heldLong = false
                        onPressAndHold: { heldLong = true; view.heldDown() }
                        onClicked: if (!heldLong) view.source.switched()
                        ToolTip.visible: containsMouse && enabled
                        ToolTip.delay: 500
                        ToolTip.text: view.source.switchTitle
                    }
                    Behavior on color { ColorAnimation { duration: view.reducedMotion ? 0 : 120 } }
                    Glass.Symbol {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: view.source.glyphShift
                        text: view.source.glyph
                        size: 17
                        color: view.source.on ? view.theme.colors.textOnAccent : view.theme.colors.text
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.rightMargin: view.source.extraGlyph || view.source.navigation ? 0 : 10
                    spacing: 0
                    Ink {
                        Layout.fillWidth: true
                        text: view.source.title
                        size: 12
                        font.weight: Font.DemiBold
                        // A long name is set a little smaller before it is cut
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 10
                    }
                    Ink {
                        id: detail
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: view.source.detail
                        rank: 1
                        size: 11
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 10
                    }
                }
                // Says that the rest of the tile opens a page
                Glass.Symbol {
                    Layout.leftMargin: -6
                    Layout.rightMargin: 8
                    visible: view.source.navigation
                    text: "\ue5cc"
                    size: 15
                    color: view.theme.colors.textTertiary
                }
                Glass.SymbolButton {
                    Layout.rightMargin: 6
                    visible: view.source.extraGlyph !== ""
                    systemReducedMotion: view.reducedMotion
                    implicitWidth: 26; implicitHeight: 26
                    size: 15
                    glyph: view.source.extraGlyph
                    tip: view.source.extraTitle
                    textColor: view.theme.colors.textSecondary
                    onClicked: view.source.extra()
                }
            }
        }
    }

    Component {
        id: column
        Glass.GlassLevel {
            systemReducedMotion: view.reducedMotion
            enabled: view.source.enabled
            value: view.source.amount
            glyph: view.source.glyph
            corner: view.corner
            glyphSize: 18
            darkSurface: view.theme.dark
            fillInk: Qt.alpha(view.theme.colors.accent, 0.92)
            inkOnFill: view.theme.colors.textOnAccent
            inkOnPane: view.theme.colors.text
            font.family: view.theme.popup.font.family
            Accessible.name: view.source.title
            onPicked: value => view.source.levelMoved(value)
        }
    }

    Component {
        id: row
        Card {
            HoverHandler { id: over }
            RowLayout {
                anchors.fill: parent
                anchors { leftMargin: 13; rightMargin: view.columns > 3 ? 14 : 4 }
                spacing: 2
                Glass.Symbol {
                    text: view.source.glyph; size: 17; color: view.theme.colors.text
                    ToolTip.visible: over.hovered && view.columns <= 3 && !view.locked
                    ToolTip.delay: 500
                    ToolTip.text: view.source.title + ", " + view.source.detail
                    scale: mute.pressed ? 0.85 : 1
                    MouseArea {
                        id: mute
                        anchors { fill: parent; margins: -10 }
                        enabled: view.source.switchable && !view.locked
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        Accessible.role: Accessible.Button
                        Accessible.ignored: !enabled
                        Accessible.name: view.source.switchTitle
                        Accessible.onPressAction: view.source.switched()
                        onClicked: view.source.switched()
                    }
                }
                Glass.GlassSlider {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    systemReducedMotion: view.reducedMotion
                    accent: view.theme.colors.accent
                    darkSurface: view.theme.dark
                    focusPolicy: Qt.StrongFocus
                    from: 0; to: 100; stepSize: 1
                    enabled: view.source.enabled
                    value: view.source.amount
                    Accessible.name: view.source.title
                    onSteered: value => view.source.levelMoved(Math.round(value))
                }
                Ink {
                    visible: view.columns > 3
                    Layout.preferredWidth: 32
                    horizontalAlignment: Text.AlignRight
                    text: view.source.enabled ? view.source.detail : "—"
                    size: 11
                    rank: 1
                }
            }
        }
    }

    Component {
        id: usage
        UsageCard {
            source: view.source
            theme: view.theme
            columns: view.columns
            rows: view.rows
            corner: view.corner
            reducedMotion: view.reducedMotion
            locked: view.locked
            onPressAndHold: view.heldDown()
        }
    }

    // The note that is pinned to the front: its first three lines
    Component {
        id: noteCard
        Pressable {
            id: card
            background: Rectangle {
                radius: view.corner
                readonly property bool inked: view.source.sheet.length > 0
                color: inked ? Qt.alpha(view.source.ink, card.down ? 0.22 : 0.15) : Qt.alpha("#ffffff", card.down ? 0.125 : 0.065)
                border.width: card.visualFocus ? 2 : 1
                border.color: card.visualFocus ? Qt.alpha("#ffffff", 0.53) : inked ? Qt.alpha(view.source.ink, 0.45) : Qt.alpha("#ffffff", 0.095)
                Glass.TileRim {}
            }
            contentItem: Item {
                ColumnLayout {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 12 }
                    visible: view.source.sheet.length > 0
                    spacing: 4
                    Repeater {
                        model: view.source.sheet.length
                        NoteLine {
                            required property int index
                            readonly property var part: view.source.sheet[index] ?? ({ text: "", item: false, ticked: false, line: 0 })
                            Layout.fillWidth: true
                            theme: view.theme
                            single: true
                            enabled: !view.locked
                            activeFocusOnTab: part.item && !view.locked
                            size: 12
                            text: part.text
                            item: part.item
                            ticked: part.ticked
                            heading: index === 0 && !part.item
                            ink: view.source.ink
                            onTicking: view.source.ticked(part.line)
                        }
                    }
                }
                ColumnLayout {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                    visible: view.source.sheet.length === 0
                    spacing: 4
                    Glass.Symbol { Layout.alignment: Qt.AlignHCenter; text: view.source.glyph; size: 20; color: view.theme.colors.text }
                    Ink { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: Strings.tr("Pin a note to the front to see it here"); size: 11; rank: 1; wrapMode: Text.Wrap; maximumLineCount: 3 }
                }
            }
        }
    }

    component Cover: Rectangle {
        id: cover
        radius: Math.min(10, width/4)
        color: Qt.alpha("#ffffff", 0.09)
        Glass.Symbol { anchors.centerIn: parent; visible: art.status !== Image.Ready; text: "\ue405"; size: cover.width/2; color: view.theme.colors.textSecondary }
        Image {
            id: art
            anchors.fill: parent
            source: view.showing && view.player.available ? view.player.picture : ""
            sourceSize: Qt.size(110, 110)
            fillMode: Image.PreserveAspectCrop
            visible: status === Image.Ready
            layer.enabled: visible
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        }
        Rectangle { id: mask; anchors.fill: parent; radius: cover.radius; visible: false; layer.enabled: true }
    }
    component Disc: Vinyl {
        picture: view.showing && view.player.available ? view.player.picture : ""
        playing: view.showing && view.player.displayPlaying
        angle: view.record?.angle ?? 0
        glow: view.record?.coverInk ?? "#ffffff"
        reducedMotion: view.reducedMotion
    }
    component MediaButton: Glass.SymbolButton {
        systemReducedMotion: view.reducedMotion
        implicitWidth: 28; implicitHeight: 28
        size: 16
        opticalKind: "media-action"
        textColor: view.theme.colors.text
        ToolTip.visible: hovered
        ToolTip.text: tip
        ToolTip.delay: 500
    }
    component Buttons: RowLayout {
        id: buttons
        // Where there is little room, only the one that is used most
        property bool one: false
        spacing: 2
        MediaButton { visible: !buttons.one; glyph: "\ue045"; tip: Strings.tr("Previous"); enabled: view.player.canPrevious; onClicked: view.player.skipTrack(false) }
        MediaButton {
            glyph: view.player.displayPlaying ? "\ue034" : "\ue037"
            size: 21
            tip: view.player.displayPlaying ? Strings.tr("Pause") : Strings.tr("Play")
            enabled: view.player.canPlayPause && !view.player.pending
            onClicked: view.player.togglePlayback()
        }
        MediaButton { visible: !buttons.one; glyph: "\ue044"; tip: Strings.tr("Next"); enabled: view.player.canNext; onClicked: view.player.skipTrack(true) }
    }
    component Track: ColumnLayout {
        spacing: 1
        Ink { Layout.fillWidth: true; text: view.player.available ? view.player.trackTitle || view.player.appName || Strings.tr("Media") : Strings.tr("Nothing playing"); size: 12; font.weight: Font.DemiBold }
        Ink { Layout.fillWidth: true; visible: text !== ""; text: view.player.available ? view.player.trackArtist || view.player.appName : ""; rank: 1; size: 11 }
    }
    Component {
        id: mediaRow
        Card {
            property string opticalKind: "media-card"
            HoverHandler { id: rowOver }
            ToolTip.visible: rowOver.hovered && view.columns === 3 && !view.locked && view.player.available
            ToolTip.delay: 500
            ToolTip.text: [view.player.trackTitle, view.player.trackArtist].filter(text => text).join("\n") || view.player.appName
            RowLayout {
                anchors.fill: parent
                anchors { leftMargin: 7; rightMargin: 9 }
                spacing: 9
                Cover { Layout.preferredWidth: 30; Layout.preferredHeight: 30; radius: 9 }
                Track { Layout.fillWidth: true; Layout.minimumWidth: 0 }
                Buttons { one: view.columns === 3 }
            }
        }
    }
    // The cover, with the one button on it
    Component {
        id: mediaSquare
        Card {
            property string opticalKind: "media-card"
            HoverHandler { id: over }
            ToolTip.visible: over.hovered && !view.locked && view.player.available
            ToolTip.delay: 500
            ToolTip.text: [view.player.trackTitle, view.player.trackArtist].filter(text => text).join("\n") || view.player.appName
            Cover { anchors { fill: parent; margins: 1 } radius: view.corner-1 }
            Rectangle {
                anchors { right: parent.right; bottom: parent.bottom; margins: 7 }
                width: 34; height: 34; radius: 17
                color: Qt.rgba(0, 0, 0, 0.55)
                Buttons { anchors.centerIn: parent; one: true }
            }
        }
    }
    Component {
        id: mediaCard
        Card {
            property string opticalKind: "media-card"
            readonly property bool low: view.rows === 2
            ColumnLayout {
                anchors.fill: parent
                anchors { leftMargin: 12; rightMargin: 12; topMargin: 12; bottomMargin: parent.low ? 5 : 7 }
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9
                    Disc { Layout.preferredWidth: view.rows === 2 ? 40 : 56; Layout.preferredHeight: Layout.preferredWidth }
                    Track { visible: view.rows === 2; Layout.fillWidth: true; Layout.minimumWidth: 0 }
                    Ink { visible: view.rows > 2; Layout.fillWidth: true; Layout.alignment: Qt.AlignTop; horizontalAlignment: Text.AlignRight; text: view.player.available ? view.player.appName : ""; size: 11; rank: 2 }
                }
                Track { visible: view.rows > 2; Layout.fillWidth: true }
                Item { Layout.fillHeight: true }
                Buttons { Layout.alignment: Qt.AlignHCenter; spacing: 8 }
            }
        }
    }
}
