pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Yasb.Themes

// What the capsule in the middle of the bar turns into for a moment: a picture or a sign, a line of text, a level and
// up to two buttons. The bar makes it when there is something to tell and drops it afterwards.
Item {
    id: island
    required property Theme theme
    property bool reducedMotion: false
    // { glyph or picture, ink, title, text, level, actions: [{ text, primary, run }], shake, tap }
    property var news: ({})
    // The most room the bar has for it
    property real room: 400
    readonly property bool hovered: over.hovered
    readonly property bool levelled: news.level !== undefined
    readonly property var actions: news.actions ?? []
    signal acted(var run)
    implicitWidth: row.implicitWidth + 20
    Accessible.role: Accessible.AlertMessage
    Accessible.name: [news.title, news.text].filter(part => part).join(", ")

    onNewsChanged: if (!reducedMotion && !levelled) { arrive.restart(); if (news.shake) sway.restart() }
    HoverHandler { id: over }
    MouseArea {
        anchors.fill: parent
        cursorShape: island.news.tap ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (island.news.tap) island.acted(island.news.tap); else if (island.actions.length === 0) island.acted(null)
    }
    Row {
        id: row
        x: 10
        height: parent.height
        spacing: 7
        Item {
            id: sign
            anchors.verticalCenter: parent.verticalCenter
            width: 18; height: width
            Symbol {
                anchors.centerIn: parent
                visible: !picture.visible
                text: island.news.glyph ?? ""
                size: 18
                color: island.news.ink ?? island.theme.colors.text
            }
            Image {
                id: picture
                anchors.fill: parent
                visible: status === Image.Ready
                source: island.news.picture ?? ""
                sourceSize: Qt.size(54, 54)
                fillMode: Image.PreserveAspectCrop
                layer.enabled: visible
                layer.smooth: true
                layer.textureSize: Qt.size(width*3, height*3)
                layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            }
            Rectangle { id: mask; anchors.fill: parent; radius: 5; visible: false; layer.enabled: picture.visible; layer.smooth: true; layer.textureSize: Qt.size(width*3, height*3) }
        }
        // The level of the sound, or of the battery
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: island.levelled
            width: 110; height: 6; radius: 3
            color: Qt.alpha("#ffffff", 0.18)
            Rectangle {
                readonly property real share: Math.max(0, Math.min(1, (island.news.level ?? 0)/100))
                visible: share > 0
                width: levelGlide.value; height: 6; radius: 3
                color: island.news.ink ?? island.theme.colors.text
                Glide { id: levelGlide; goal: Math.max(6, 110*Math.max(0, Math.min(1, (island.news.level ?? 0)/100))); on: !island.reducedMotion; duration: 110; curve: Easing.OutCubic }
            }
        }
        PanelText {
            id: title
            anchors.verticalCenter: parent.verticalCenter
            theme: island.theme
            visible: text !== ""
            // The longer of the two gives way first
            readonly property real space: Math.max(60, island.room - 20 - sign.width - 7 - (buttons.visible ? buttons.implicitWidth + 7 : 0) - (island.levelled ? 117 : 0))
            width: Math.min(implicitWidth, text2.visible ? Math.max(space*0.62, space - 7 - text2.implicitWidth) : space)
            text: island.news.title ?? ""
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
        }
        PanelText {
            id: text2
            anchors.verticalCenter: parent.verticalCenter
            theme: island.theme
            visible: text !== ""
            width: Math.min(implicitWidth, Math.max(0, title.space - title.width - 7))
            text: island.news.text ?? ""
            rank: 1
        }
        Row {
            id: buttons
            anchors.verticalCenter: parent.verticalCenter
            visible: island.actions.length > 0
            leftPadding: 4
            spacing: 5
            Repeater {
                model: island.actions
                GlassAction {
                    required property var modelData
                    height: 20
                    leftPadding: 10; rightPadding: 10; topPadding: 0; bottomPadding: 0
                    systemReducedMotion: island.reducedMotion
                    primary: modelData.primary === true
                    font.family: island.theme.popup.font.family
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    textColor: island.theme.colors.text
                    text: modelData.text
                    focusPolicy: Qt.NoFocus
                    onClicked: island.acted(modelData.run)
                }
            }
        }
    }
    Move { id: arrive; target: sign; name: "scale"; from: 0.4; to: 1; duration: 420; curve: Easing.OutBack; overshoot: 2.2 }
    // As a bell does, once
    SequentialAnimation {
        id: sway
        onStopped: Motion.halt(sign, "rotation")
        PauseAnimation { duration: 260 }
        Move { inner: true; target: sign; name: "rotation"; to: 18; duration: 80; curve: Easing.OutQuad }
        Move { inner: true; target: sign; name: "rotation"; to: -15; duration: 130; curve: Easing.InOutQuad }
        Move { inner: true; target: sign; name: "rotation"; to: 10; duration: 120; curve: Easing.InOutQuad }
        Move { inner: true; target: sign; name: "rotation"; to: -5; duration: 110; curve: Easing.InOutQuad }
        Move { inner: true; target: sign; name: "rotation"; to: 0; duration: 100; curve: Easing.OutQuad }
    }
}
