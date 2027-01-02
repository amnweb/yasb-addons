pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

Item {
    id: notifications
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready

    component Settings: QtObject {
        required property Theme theme

        property bool hideEmpty: false
        property int popupWidth: 364
        // The popup grows with its notifications up to this height
        property int popupHeight: 544
        // The bell on the bar, drawn in iconFont and the text colour, and the one while Do Not Disturb is on
        property string icon: "\uea8f"
        property string doNotDisturbIcon: "\ue7ed"
        property int iconSize: theme.bar.iconFont.pixelSize
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The dot on the bar while there are notifications
        property color badgeColor: theme.colors.critical
        // The icon of the app a new notification comes from takes the bell's place for this long, in ms
        property bool showArrivals: true
        property int arrivalDuration: 2200
        // "slide" moves the icon in from below and out at the top, "grow" lets it grow out of the bell
        property string arrivalStyle: "slide"
        property int arrivalSize: iconSize - 1
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
    }

    required property BarBase bar
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    // The bar's own settings panel, when its layout has one
    readonly property var barPrefs: bar.prefs ?? {}
    readonly property Settings settings: Settings {
        theme: notifications.theme
        showArrivals: notifications.barPrefs.arrivals ?? true
        arrivalStyle: notifications.barPrefs.arrivalStyle ?? "slide"
        arrivalSize: notifications.barPrefs.arrivalSize ?? iconSize - 1
        arrivalDuration: Math.round((notifications.barPrefs.arrivalSeconds ?? 2.2) * 1000)
        iconFont.family: useRounded ? roundedFont.name : "Segoe Fluent Icons"
        iconSize: useRounded ? 17 : 15
        icon: useRounded ? "\ue7f5" : "\uea8f"
        doNotDisturbIcon: useRounded ? "\ue7f6" : "\ue7ed"


    }

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge
    property real now: Date.now()
    readonly property var groups: {
        const groups = []
        const byApp = new Map()
        for (const item of center.notifications) {
            const key = `${item.appId}|${item.appName}`
            let group = byApp.get(key)
            if (!group) {
                group = { key: key, appId: item.appId, appName: item.appName, icon: item.icon, items: [] }
                byApp.set(key, group)
                groups.push(group)
            }
            group.items.push(item)
        }
        return groups
    }

    // The apps whose notifications lie side by side instead of on one another
    property var spread: []
    function spreadOut(key: string, on: bool) {
        spread = spread.filter(one => one !== key).concat(on ? [key] : [])
    }

    // All of one group. YASB clears by app, and an app can show itself under several names.
    function clearGroup(group: var, keyed: bool) {
        if (keyed) keptPlace = { id: null, index: cards().findIndex(card => card.pack.key === group.key) }
        if (group.appId !== "" && !groups.some(other => other.key !== group.key && other.appId === group.appId))
            center.clearApp(group.appId)
        else
            group.items.map(one => one.id).forEach(id => center.dismiss(id))
    }

    // Every change builds the cards anew. Where the keyboard was among them is kept, so it goes on from there.
    property var keptPlace: null
    onGroupsChanged: if (keptPlace) Qt.callLater(notifications.returnToPlace)
    function cards(): var {
        const all = []
        for (let i = 0; i < groupRows.count; ++i) {
            const rows = groupRows.itemAt(i)?.cardRows
            for (let k = 0; k < (rows?.count ?? 0); ++k)
                if (rows.itemAt(k)) all.push(rows.itemAt(k))
        }
        return all
    }
    function goTo(id: var, index: int) {
        const all = cards()
        const card = all.find(one => one.item.id === id) ?? all[Math.max(0, Math.min(index, all.length - 1))]
        if (card) card.takeFocus()
        else windowsButton.forceActiveFocus(Qt.TabFocusReason)
    }
    function returnToPlace() {
        // A control that took the keyboard meanwhile keeps it
        if (!keptPlace || !popup.visible || surface.Window.window?.activeFocusItem?.activeFocusOnTab) return
        goTo(keptPlace.id, keptPlace.index)
    }
    function followFocus(item: Item) {
        if (!item?.activeFocusOnTab) return
        let node = item
        while (node && node.noticeCard !== true && node !== list.contentItem) node = node.parent
        keptPlace = node?.noticeCard === true && item.visualFocus !== false ? { id: node.item.id, index: cards().indexOf(node) } : null
        if (node) list.show(item)
    }

    function age(time: real): string {
        const seconds = Math.max(0, (now - time) / 1000)
        if (seconds < 60) return Strings.tr("Now")
        if (seconds < 3600) return Strings.tr("%1 min ago").arg(Math.floor(seconds / 60))
        if (seconds < 86400) return Strings.tr("%1 h ago").arg(Math.floor(seconds / 3600))
        return Strings.tr("%1 d ago").arg(Math.floor(seconds / 86400))
    }

    // The bell and the icons of arriving apps move like a strip that only goes up: what comes next pushes
    // what is there out at the top. Two faces take turns, each shows an app's icon, or the bell without an app.
    property real latestTime: Date.now()
    // The ones that came at that same moment
    property var latestIds: []
    // Came without a picture to show, which may follow: { id, time, until }
    property var waiting: []
    property int frontFace: 0
    property real step: 0
    property var queued: null
    property bool cutShort: false
    readonly property var frontItem: frontFace === 0 ? faceA.item : faceB.item
    readonly property var backItem: frontFace === 0 ? faceB.item : faceA.item
    readonly property bool moving: stepDelay.running || stepAnimation.running

    function noticeArrivals() {
        const open = settings.showArrivals && !center.doNotDisturb && !popup.visible && notifications.Window.window?.visible
        const now = Date.now(), still = []
        let ready = null, time = latestTime, ids = latestIds
        for (const item of center.notifications) {
            // Icons that were still loading come with a new address
            for (const face of [faceA, faceB]) {
                if (face.item && face.item.id === item.id && (face.item.icon !== item.icon || face.item.logo !== item.logo))
                    face.item = item
            }
            const held = waiting.find(one => one.id === item.id && one.time === item.time && now < one.until)
            if (!held) {
                if (item.time < latestTime || (item.time === latestTime && latestIds.includes(item.id)))
                    continue
                if (item.time > time) {
                    time = item.time
                    ids = []
                }
                if (item.time === time)
                    ids = [...ids, item.id]
            }
            if (!item.icon && !item.logo)
                still.push(held ?? { id: item.id, time: item.time, until: now + 10000 })
            else if (!ready || item.time > ready.time)
                ready = item
        }
        latestTime = time
        latestIds = ids
        // Only the newest are kept, and none that would come after a newer one was shown
        waiting = !open ? [] : still.filter(one => !ready || one.time >= ready.time).sort((a, b) => b.time - a.time).slice(0, 8)
        if (open && ready)
            showArrival(ready)
    }

    // Shows how an arrival looks with the settings as they are now
    function previewArrival() {
        if (!settings.showArrivals || popup.visible)
            return
        const real = center.notifications.find(item => item.icon)
        showArrival({
            id: -1, appId: "preview", appName: "preview", icon: real ? real.icon : "",
            logo: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'><rect width='32' height='32' rx='8' fill='%23f0f0f0'/><path d='M16 6l2.6 7.4L26 16l-7.4 2.6L16 26l-2.6-7.4L6 16l7.4-2.6z' fill='%23202020'/></svg>"
        })
    }

    Connections {
        target: notifications.bar
        ignoreUnknownSignals: true
        function onArrivalPreview() { notifications.previewArrival() }
        function onWindowsNotificationsRequested() { center.openNotificationCenter() }
    }

    function sameApp(a: var, b: var): bool {
        return !!a && !!b && a.appId === b.appId && a.appName === b.appName
    }

    function showArrival(item: var) {
        cutShort = false
        if (moving) {
            // Only the newest one waits for its turn
            queued = sameApp(backItem, item) ? null : item
        } else if (sameApp(frontItem, item)) {
            queued = null
            holdFor(settings.arrivalDuration)
        } else if (frontItem) {
            queued = item
            holdFor(500)
        } else {
            advance(item)
        }
    }

    function endArrivals() {
        waiting = []
        queued = null
        cutShort = true
        if (!moving && frontItem)
            advance(null)
    }

    function holdFor(duration: int) {
        arrivalHold.interval = duration
        arrivalHold.restart()
    }

    function advance(item: var) {
        arrivalHold.stop()
        if (frontFace === 0)
            faceB.item = item
        else
            faceA.item = item
        // Gives an icon time to load
        if (item)
            stepDelay.restart()
        else
            stepAnimation.restart()
    }

    function settle() {
        frontFace = 1 - frontFace
        step = 0
        if (frontItem) {
            if (cutShort)
                advance(null)
            else
                holdFor(queued ? 500 : settings.arrivalDuration)
        } else if (queued) {
            takeQueued()
        }
    }

    function takeQueued() {
        const item = queued
        queued = null
        advance(item)
    }

    Timer {
        id: stepDelay
        interval: 120
        onTriggered: stepAnimation.restart()
    }

    Timer {
        id: arrivalHold
        onTriggered: notifications.takeQueued()
    }

    Glass.Move {
        id: stepAnimation
        target: notifications
        name: "step"
        from: 0
        to: 1
        duration: notifications.reducedMotion ? 150 : 460
        curve: notifications.reducedMotion ? Easing.Linear : Easing.OutBack
        overshoot: 1.1
        onFinished: notifications.settle()
    }

    component BellFace: Item {
        id: face
        property var item: null
        required property bool front
        // 0 in place, below 0 above it, over 0 under it
        readonly property real position: front ? -notifications.step : 1 - notifications.step
        readonly property real distance: Math.min(1, Math.abs(position))

        anchors.fill: parent
        visible: distance < 1
        readonly property bool grows: notifications.settings.arrivalStyle === "grow"
        opacity: notifications.reducedMotion ? 1 - distance : grows ? Math.max(0, 1 - distance * 1.6) : 1 - distance * distance
        // The step passes 1 for a moment, so what grows comes out a little large before it settles
        scale: notifications.reducedMotion ? 1 : grows ? 1 - 0.6 * (front ? distance : position) : 1 - 0.25 * distance
        rotation: notifications.reducedMotion || !grows || item ? 0 : -16 * distance
        transform: Translate { y: notifications.reducedMotion || face.grows ? 0 : face.position * 24 }

        Text {
            anchors.centerIn: parent
            visible: !face.item
            text: center.doNotDisturb ? notifications.settings.doNotDisturbIcon : notifications.settings.icon
            color: notifications.settings.textColor
            font.family: notifications.settings.iconFont.family
            font.weight: notifications.settings.iconFont.weight
            font.variableAxes: notifications.settings.iconFont.variableAxes
            font.pixelSize: notifications.settings.iconSize
        }

        Image {
            objectName: "arrival"
            anchors.centerIn: parent
            width: notifications.settings.arrivalSize
            height: width
            visible: !!face.item
            source: face.item ? (face.item.icon || face.item.logo) : ""
            sourceSize: Qt.size(width * 2, width * 2)
            fillMode: Image.PreserveAspectFit
            mipmap: true
        }

        Rectangle {
            objectName: "dot"
            x: parent.width - 6
            y: -1
            width: 6
            height: 6
            radius: 3
            visible: !face.item && center.notifications.length > 0
            color: notifications.settings.badgeColor
        }
    }

    function placePopup() {
        popup.place(notifications, edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            now = Date.now()
            endArrivals()
            center.refresh()
            placePopup()
            popup.open()
        }
    }

    readonly property bool shown: !settings.hideEmpty || center.notifications.length > 0

    implicitWidth: shown ? label.implicitWidth : 0
    implicitHeight: shown ? label.implicitHeight : 0
    visible: shown
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("Notifications, %1").arg(center.notifications.length)
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    NotificationCenter {
        id: center
        onNotificationsChanged: notifications.noticeArrivals()
        onDoNotDisturbChanged: notifications.waiting = []
    }

    Connections {
        target: notifications.Window.window
        function onVisibleChanged() {
            if (!notifications.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) notifications.placePopup() }
        function onYChanged() { if (popup.visible) notifications.placePopup() }
    }

    // Keep the popup anchored when its height changes
    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) notifications.placePopup() }
    }

    Timer {
        interval: 30000
        repeat: true
        running: popup.visible
        onTriggered: notifications.now = Date.now()
    }

    Item {
        id: label
        y: Math.round((parent.height - height) / 2)
        implicitWidth: notifications.settings.iconSize
        implicitHeight: notifications.settings.iconSize

        BellFace { id: faceA; front: notifications.frontFace === 0 }
        BellFace { id: faceB; front: notifications.frontFace === 1 }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                notifications.togglePopup()
            else notifications.bar.showWidgetMenu(notifications, "Notifications", [
                ["\ue7f4", Strings.tr("Notification settings"), () => notifications.bar.openSettings(notifications, true)]
            ])
        }
    }

    component Words: Glass.PanelText { theme: notifications.theme }
    component Tool: Glass.SymbolButton {
        systemReducedMotion: notifications.reducedMotion
        textColor: notifications.theme.colors.text
        offTextColor: notifications.theme.colors.textTertiary
        focusPolicy: Qt.StrongFocus
        opticalKind: "notifications-icon"
        ToolTip.visible: hovered && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip
    }
    component Quiet: Glass.GlassAction {
        systemReducedMotion: notifications.reducedMotion
        quiet: true
        implicitHeight: 28
        opticalCornerRadius: 10
        focusPolicy: Qt.StrongFocus
        textColor: notifications.theme.colors.textSecondary
        property string glyph
        id: quietAction
        leftPadding: 10; rightPadding: glyph !== "" ? 6 : 10
        contentItem: Row {
            spacing: 2
            Words { anchors.verticalCenter: parent.verticalCenter; text: quietAction.text; size: 11; rank: 1; font.weight: Font.DemiBold }
            Glass.Symbol { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: quietAction.glyph; size: 16; color: notifications.theme.colors.textSecondary }
        }
    }

    // One notification. One that stands for several of its app has the edges of the others under it.
    component Card: Item {
        id: card
        required property var item
        required property var pack
        // How many are behind it
        property int behind: 0
        // The app is named here unless a line over the cards does
        property bool named: true
        readonly property bool headed: named && pack.appName !== ""
        readonly property bool wanted: hover.hovered || pane.activeFocus || shut.activeFocus
        function openIt() { center.activate(item.id); popup.close() }
        // Only the one that can be read. The line under a stack clears all of it.
        function dismiss() { center.dismiss(item.id) }
        readonly property bool noticeCard: true
        function takeFocus() { pane.forceActiveFocus(Qt.TabFocusReason) }
        implicitHeight: pane.height + (behind > 1 ? 12 : behind > 0 ? 6 : 0)

        HoverHandler { id: hover }
        Repeater {
            model: Math.min(2, card.behind)
            Rectangle {
                required property int index
                x: 12 * (index + 1)
                y: pane.height - radius * 2 + 6 * (index + 1)
                width: card.width - 2 * x
                height: radius * 2
                radius: 16
                color: "transparent"
                clip: true
                // Only what shows under the card in front
                Item {
                    y: parent.height - 6
                    width: parent.width; height: 6
                    clip: true
                    Rectangle {
                        y: 6 - height
                        width: parent.width; height: 32
                        radius: 16
                        color: Qt.alpha("#ffffff", index === 0 ? 0.075 : 0.045)
                        border.width: 1
                        border.color: Qt.alpha("#ffffff", index === 0 ? 0.10 : 0.07)
                    }
                }
            }
        }
        Rectangle {
            id: pane
            property bool opticalHover: true
            property real opticalCornerRadius: radius
            property string opticalKind: "notification-card"
            width: card.width
            height: body.implicitHeight + 24
            radius: 16
            color: Qt.alpha("#ffffff", 0.065)
            border.width: activeFocus ? 2 : 1
            border.color: Qt.alpha("#ffffff", activeFocus ? 0.53 : 0.095)
            activeFocusOnTab: true
            Keys.onReturnPressed: card.openIt()
            Keys.onSpacePressed: card.openIt()
            Keys.onDeletePressed: card.dismiss()
            Accessible.role: Accessible.Button
            Accessible.name: `${card.pack.appName}. ${card.item.title}. ${card.item.body}`
            Accessible.onPressAction: card.openIt()

            MouseArea {
                property Item opticalOwner: pane
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: card.openIt()
            }

            ColumnLayout {
                id: body
                x: 12; y: 12
                width: parent.width - 24
                spacing: 10

                Image {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(width / 2)
                    visible: card.item.hero !== ""
                    source: card.item.hero
                    sourceSize.width: width * 2
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    clip: true
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    // The picture of who wrote with the app's icon on its corner, or the app's icon alone
                    Item {
                        id: face
                        readonly property bool person: card.item.logo !== ""
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        Layout.alignment: Qt.AlignTop
                        Image {
                            id: portrait
                            anchors.fill: parent
                            visible: face.person && !card.item.logoCircle
                            source: card.item.logo
                            sourceSize: Qt.size(72, 72)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        MultiEffect {
                            anchors.fill: parent
                            visible: face.person && card.item.logoCircle
                            source: portrait
                            maskEnabled: true
                            maskSource: circle
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }
                        Rectangle { id: circle; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                        Image {
                            readonly property int side: face.person ? 16 : 32
                            x: face.person ? parent.width - width + 3 : (parent.width - width) / 2
                            y: face.person ? parent.height - height + 3 : (parent.height - height) / 2
                            width: side; height: side
                            source: card.pack.icon
                            sourceSize: Qt.size(side * 2, side * 2)
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                        }
                        Glass.Symbol {
                            anchors.centerIn: parent
                            visible: !face.person && card.pack.icon === ""
                            text: "\ue7f4"; size: 22
                            color: notifications.theme.colors.textSecondary
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Words { Layout.fillWidth: true; visible: card.headed; text: card.pack.appName; size: 11; rank: 1 }
                            Words { Layout.fillWidth: true; visible: !card.headed; text: card.item.title || card.pack.appName; size: 13; font.weight: Font.DemiBold }
                            // The button takes the place of the time, so nothing moves under the pointer
                            Item {
                                Layout.preferredWidth: Math.max(18, age.implicitWidth)
                                Layout.preferredHeight: 15
                                Words { id: age; anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: !card.wanted; text: notifications.age(card.item.time); size: 11; rank: 2 }
                                Tool {
                                    id: shut
                                    objectName: "dismiss"
                                    anchors { right: parent.right; rightMargin: -6; verticalCenter: parent.verticalCenter }
                                    implicitWidth: 28; implicitHeight: 28
                                    visible: card.wanted
                                    glyph: "\ue5cd"
                                    size: 16
                                    tip: Strings.tr("Dismiss")
                                    onClicked: card.dismiss()
                                }
                            }
                        }
                        Words { Layout.fillWidth: true; visible: card.headed && text !== ""; text: card.item.title; size: 13; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2 }
                        Words { Layout.fillWidth: true; visible: text !== ""; text: card.item.body; size: 12; rank: 1; wrapMode: Text.Wrap; maximumLineCount: card.behind > 0 ? 2 : 4 }
                        Words { Layout.fillWidth: true; visible: text !== ""; text: card.item.attribution; size: 11; rank: 2 }
                    }
                }
                Image {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(160, implicitHeight * width / Math.max(1, implicitWidth))
                    visible: card.item.image !== ""
                    source: card.item.image
                    sourceSize.width: width * 2
                    fillMode: Image.PreserveAspectFit
                    horizontalAlignment: Image.AlignLeft
                    asynchronous: true
                }
            }
        }
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        readonly property real listHeight: notifications.groups.length > 0
            ? Math.min(column.implicitHeight, Math.max(0, Math.min(notifications.settings.popupHeight,
                Math.min(notifications.Screen.height, notifications.Screen.desktopAvailableHeight) - (notifications.bar.vertical ? 0 : notifications.bar.height) - notifications.settings.popupGap - 10)
                - header.implicitHeight - 38)) : 148
        title: Strings.tr("Notifications")
        width: notifications.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: notifications
        font: notifications.settings.popupFont
        theme: notifications.theme
        backdropItem: surface
        enter: Glass.Move { target: popup; name: "reveal"; to: 1; duration: notifications.reducedMotion ? 0 : notifications.settings.popupOpenDuration; curve: Easing.OutCubic }
        exit: Glass.Move { target: popup; name: "reveal"; to: 0; duration: notifications.reducedMotion ? 0 : notifications.settings.popupCloseDuration; curve: Easing.InCubic }
        onVisibleChanged: { if (!visible) { reveal = 0; notifications.spread = []; notifications.keptPlace = null } }

        Rectangle {
            id: surface
            Glass.PopupLight { systemReducedMotion: notifications.reducedMotion; }
            anchors.fill: parent
            radius: notifications.settings.popupRadius
            color: notifications.settings.popupColor
            border.width: 1
            border.color: notifications.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.90 + popup.reveal * 0.10
            transformOrigin: notifications.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent
                width: parent.width
                spacing: 0

                RowLayout {
                    id: header
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 10
                    Layout.topMargin: 12
                    Layout.bottomMargin: 10
                    spacing: 2

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Words { Layout.fillWidth: true; text: Strings.tr("Notifications"); size: 16; font.weight: Font.DemiBold }
                        Words {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: center.doNotDisturb ? Strings.tr("Do not disturb is on") : center.notifications.length === 0 ? "" : center.notifications.length === 1 ? Strings.tr("1 notification") : Strings.tr("%1 notifications").arg(center.notifications.length)
                            size: 11
                            rank: 2
                        }
                    }
                    Tool {
                        objectName: "quiet"
                        visible: center.doNotDisturbAvailable
                        glyph: "\uf159"
                        checked: center.doNotDisturb
                        tip: center.doNotDisturb ? Strings.tr("Turn off do not disturb") : Strings.tr("Turn on do not disturb")
                        onClicked: center.setDoNotDisturb(!center.doNotDisturb)
                    }
                    Tool {
                        objectName: "clearAll"
                        enabled: center.notifications.length > 0
                        glyph: "\ue872"
                        tip: Strings.tr("Clear all")
                        onClicked: center.clearAll()
                    }
                    Tool {
                        id: windowsButton
                        objectName: "windows"
                        glyph: "\ue89e"
                        tip: Strings.tr("Open Notification Center")
                        onClicked: { center.openNotificationCenter(); popup.close() }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.bottomMargin: 12
                    Layout.preferredHeight: popup.listHeight

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        spacing: 12
                        visible: notifications.groups.length === 0
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 60; height: 60; radius: 30
                            color: Qt.alpha("#ffffff", 0.065)
                            border.width: 1
                            border.color: Qt.alpha("#ffffff", 0.095)
                            Glass.Symbol { anchors.centerIn: parent; text: center.doNotDisturb ? "\uf159" : "\ue7f4"; size: 28; color: notifications.theme.colors.textSecondary }
                        }
                        Words {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: center.allowed ? Strings.tr("No new notifications")
                                : Strings.tr("Notification access is turned off in Windows privacy settings")
                            rank: 1
                        }
                    }

                    Flickable {
                        id: list
                        anchors.fill: parent
                        visible: notifications.groups.length > 0
                        contentHeight: column.implicitHeight
                        clip: contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: list.clip ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
                        // Scrolls just as far as it takes to see the item
                        function show(item: Item) {
                            if (!clip) return
                            const y = item.mapToItem(contentItem, 0, 0).y
                            if (y < contentY) contentY = Math.max(0, y)
                            else if (y + item.height > contentY + height) contentY = Math.min(contentHeight - height, y + item.height - height)
                        }
                        Connections {
                            target: list.Window.window
                            function onActiveFocusItemChanged() { notifications.followFocus(list.Window.window?.activeFocusItem ?? null) }
                        }

                        Column {
                            id: column
                            width: list.width
                            spacing: 8

                            Repeater {
                                id: groupRows
                                model: notifications.groups
                                delegate: Column {
                                    id: group
                                    required property var modelData
                                    readonly property int count: modelData.items.length
                                    readonly property bool open: count > 1 && notifications.spread.includes(modelData.key)
                                    property alias cardRows: cardRows
                                    function toggle(keyed) {
                                        const first = modelData.items[0].id
                                        notifications.spreadOut(modelData.key, !open)
                                        if (keyed) Qt.callLater(notifications.goTo, first, 0)
                                    }
                                    width: column.width
                                    spacing: 6

                                    // Over the cards of an app that were spread out
                                    RowLayout {
                                        visible: group.open
                                        width: parent.width
                                        height: 30
                                        spacing: 8
                                        Image {
                                            Layout.leftMargin: 4
                                            Layout.preferredWidth: 16
                                            Layout.preferredHeight: 16
                                            visible: group.modelData.icon !== ""
                                            source: group.modelData.icon
                                            sourceSize: Qt.size(32, 32)
                                        }
                                        Words { Layout.fillWidth: true; text: group.modelData.appName; size: 12; rank: 1; font.weight: Font.DemiBold }
                                        Quiet { objectName: "less"; text: Strings.tr("Show less"); glyph: "\ue5ce"; onClicked: group.toggle(visualFocus) }
                                        Quiet { objectName: "clearGroup"; text: Strings.tr("Clear group"); onClicked: notifications.clearGroup(group.modelData, visualFocus) }
                                    }
                                    Repeater {
                                        id: cardRows
                                        model: group.open ? group.modelData.items : group.modelData.items.slice(0, 1)
                                        delegate: Card {
                                            required property var modelData
                                            width: group.width
                                            item: modelData
                                            pack: group.modelData
                                            named: !group.open
                                            behind: group.open ? 0 : group.count - 1
                                        }
                                    }
                                    // Under the edges of a stack, from one side of it to the other
                                    RowLayout {
                                        visible: !group.open && group.count > 1
                                        width: parent.width
                                        height: 26
                                        Quiet { objectName: "more"; implicitHeight: 26; text: Strings.tr("%1 more").arg(group.count - 1); glyph: "\ue5cf"; onClicked: group.toggle(visualFocus) }
                                        Item { Layout.fillWidth: true }
                                        Quiet { objectName: "clearGroup"; implicitHeight: 26; text: Strings.tr("Clear group"); onClicked: notifications.clearGroup(group.modelData, visualFocus) }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
