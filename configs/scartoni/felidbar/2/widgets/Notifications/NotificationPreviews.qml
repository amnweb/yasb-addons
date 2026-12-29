pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb.Common
import Yasb.Themes
import "../../themes" as Themes
import "../../themes/ColorSchemes"

PopupWindow {
    id: previews

    required property Theme theme
    required property Item anchorItem
    required property Item bell
    required property QtObject barWindow
    required property var entries
    required property var mutedApps
    required property bool enabledOnBar
    required property int preferredWidth
    required property int timeout
    required property real gap
    required property var formatAge
    signal notificationActivated(notificationId: double)

    readonly property real loadedAt: Date.now()
    readonly property int margin: 8
    readonly property int stackGap: 10
    readonly property int leadHeight: 137
    readonly property int compactHeight: 113
    readonly property Themes.FelidbarTheme felidbarTheme: theme as Themes.FelidbarTheme
    readonly property real room: screen ? screen.virtualY + Math.min(screen.height, screen.desktopAvailableHeight) - y - margin : 0
    readonly property int capacity: room < leadHeight || width < 160 ? 0
        : Math.min(3, 1 + Math.floor((room - leadHeight) / (compactHeight + stackGap)))
    readonly property bool available: enabledOnBar && !!barWindow?.visible && timeout > 0
    property bool receivedSnapshot: false
    property var knownIds: new Set()

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        | Qt.NoDropShadowWindowHint | Qt.WindowDoesNotAcceptFocus
    title: ColorSchemes.translate("common.notifications")
    screen: Qt.application.screens[0] ?? null
    width: screen ? Math.max(0, Math.min(preferredWidth, screen.width - 2 * margin)) : 0
    height: cards.implicitHeight
    y: barWindow ? Math.round(barWindow.y + barWindow.height + gap) : 0
    visible: available && stackModel.count > 0 && capacity > 0

    function placeStack() {
        if (!screen || !barWindow)
            return
        const bellCenter = bell.mapToGlobal(bell.width / 2, 0).x
        x = Math.round(Math.max(screen.virtualX + margin,
            Math.min(bellCenter - width / 2, screen.virtualX + screen.width - width - margin)))
    }

    function trim() {
        if (stackModel.count > capacity)
            stackModel.remove(capacity, stackModel.count - capacity)
    }

    function sync() {
        const snapshot = Array.from(entries)
        const eligible = snapshot.filter(entry => !mutedApps.some(app => app.id === entry.appId))
        const eligibleIds = new Set(eligible.map(entry => entry.id))
        for (let i = stackModel.count - 1; i >= 0; --i) {
            if (!eligibleIds.has(stackModel.get(i).notificationId))
                stackModel.remove(i)
        }
        if (available && capacity > 0) {
            // The first asynchronous snapshot also contains notifications that predate this widget.
            const fresh = eligible.filter(entry => !knownIds.has(entry.id)
                && (receivedSnapshot || entry.time >= loadedAt)).slice(0, capacity)
            if (fresh.length)
                placeStack()
            for (let i = fresh.length - 1; i >= 0; --i) {
                const entry = fresh[i]
                stackModel.insert(0, {
                    notificationId: entry.id,
                    appId: entry.appId || "",
                    appName: entry.appName || "",
                    heading: entry.title || "",
                    body: entry.body || "",
                    appIcon: entry.icon || "",
                    toastLogo: entry.logo || "",
                    ageLabel: formatAge(entry.time)
                })
            }
            trim()
        }
        knownIds = new Set(snapshot.map(entry => entry.id))
        receivedSnapshot = receivedSnapshot || snapshot.length > 0
    }

    onEntriesChanged: Qt.callLater(previews.sync)
    onMutedAppsChanged: Qt.callLater(previews.sync)
    onWidthChanged: Qt.callLater(previews.placeStack)
    onScreenChanged: Qt.callLater(previews.placeStack)
    onVisibleChanged: if (visible) Qt.callLater(previews.placeStack)
    onCapacityChanged: Qt.callLater(previews.trim)
    onAvailableChanged: {
        if (!available)
            stackModel.clear()
    }
    Component.onCompleted: Qt.callLater(previews.sync)

    Connections {
        target: previews.barWindow

        function onXChanged() { Qt.callLater(previews.placeStack) }
        function onWidthChanged() { Qt.callLater(previews.placeStack) }
    }

    Connections {
        target: previews.anchorItem

        // Showing the first notification can move the widget after the preview is created.
        function onXChanged() { Qt.callLater(previews.placeStack) }
    }

    Connections {
        target: previews.anchorItem.parent

        function onXChanged() { Qt.callLater(previews.placeStack) }
    }

    Connections {
        target: previews.bell

        function onWidthChanged() { Qt.callLater(previews.placeStack) }
    }

    ListModel { id: stackModel }

    component PreviewIcon: Image {
        anchors.centerIn: parent
        sourceSize: Qt.size(48, 48)
        // Bound the decode first, then fit the bitmap inside the avatar.
        fillMode: Image.Stretch
        readonly property real factor: Math.max(0, parent.width - 16) / Math.max(1, implicitWidth, implicitHeight)
        width: implicitWidth * factor
        height: implicitHeight * factor
    }

    component PreviewText: Text {
        font.family: previews.theme.popup.font.family
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component PreviewGlyph: Text {
        anchors.centerIn: parent
        font.family: previews.theme.popup.iconFont.family
        font.weight: previews.theme.popup.iconFont.weight
        font.variableAxes: previews.theme.popup.iconFont.variableAxes
    }

    Column {
        id: cards

        width: previews.width
        spacing: previews.stackGap

        Repeater {
            model: stackModel

            delegate: Rectangle {
                id: card

                required property int index
                required property double notificationId
                required property string appId
                required property string appName
                required property string heading
                required property string body
                required property string appIcon
                required property string toastLogo
                required property string ageLabel
                readonly property bool lead: index === 0
                readonly property color accent: previews.theme.colors.accent
                readonly property color surface: previews.theme.colors.background
                readonly property color ink: previews.theme.colors.text
                readonly property color mutedInk: previews.theme.colors.textSecondary
                readonly property string sender: appName || ColorSchemes.translate("notifications.unknownApp")
                readonly property bool windowsSecurityToast: appId === "Windows.Defender.SecurityCenter"
                readonly property int headerCenter: 30
                property int remaining: 0
                property double startedAt: 0

                width: cards.width
                height: lead ? previews.leadHeight : previews.compactHeight
                radius: previews.felidbarTheme?.popupCornerRadius ?? 30
                color: ColorSchemes.popupSurface(surface)
                border.width: previews.felidbarTheme?.popupOutline ? 1 : 0
                border.color: previews.theme.popup.border

                function resume() {
                    startedAt = Date.now()
                    expiry.start()
                }

                function hidePreview() {
                    stackModel.remove(index)
                }

                function activatePreview() {
                    const notificationId = card.notificationId
                    hidePreview()
                    previews.notificationActivated(notificationId)
                }

                NumberAnimation on opacity {
                    from: 0
                    to: 1
                    duration: previews.theme.popup.openDuration
                    easing.type: Easing.OutCubic
                }

                Timer {
                    id: expiry

                    interval: Math.max(1, card.remaining)
                    onTriggered: card.hidePreview()
                }

                Component.onCompleted: {
                    remaining = previews.timeout
                    if (!cardHover.hovered)
                        resume()
                }

                HoverHandler {
                    id: cardHover

                    onHoveredChanged: {
                        if (!hovered) {
                            card.resume()
                        } else if (expiry.running) {
                            expiry.stop()
                            card.remaining = Math.max(1, card.remaining - (Date.now() - card.startedAt))
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: card.heading ? `${card.sender}: ${card.heading}` : card.sender
                    Accessible.onPressAction: card.activatePreview()
                    onClicked: card.activatePreview()
                }

                Shape {
                    id: cornerArt

                    readonly property real r: Math.max(0, card.radius - card.border.width)
                    readonly property string corner: r > 0
                        ? `L 98 ${65 - r} A ${r} ${r} 0 0 1 ${98 - r} 65`
                        : "L 98 65"

                    visible: card.width >= 320
                    x: card.width - width - card.border.width
                    y: card.height - height - card.border.width
                    width: 98
                    height: 65
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: ColorSchemes.popupSurface(Qt.tint(card.surface, Qt.alpha(card.accent, card.lead ? 0.23 : 0.15)))
                        PathSvg {
                            path: `M 0 65 C 24 56 23 33 44 34 C 61 35 60 5 77 10 C 85 12 89 20 98 11 ${cornerArt.corner} Z`
                        }
                    }

                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: ColorSchemes.popupSurface(Qt.tint(card.surface, Qt.alpha(card.accent, card.lead ? 0.35 : 0.23)))
                        PathSvg {
                            path: `M 27 65 C 40 43 55 63 70 48 C 82 36 89 38 98 ${Math.min(39, 65 - cornerArt.r)} ${cornerArt.corner} Z`
                        }
                    }
                }

                Item {
                    id: avatar

                    x: 16
                    y: card.headerCenter - height / 2
                    width: 38
                    height: width

                    Shape {
                        anchors.fill: parent
                        antialiasing: true
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: "transparent"
                            fillColor: Qt.alpha(card.accent, 0.29)
                            PathSvg {
                                path: "M 19 4 C 24 4 28 1 33 6 C 38 11 34 14 34 19 "
                                    + "C 34 24 38 27 33 32 C 28 37 24 34 19 34 "
                                    + "C 14 34 10 37 5 32 C 0 27 4 24 4 19 "
                                    + "C 4 14 0 11 5 6 C 10 1 14 4 19 4 Z"
                            }
                        }
                    }

                    PreviewGlyph {
                        visible: !senderIcon.visible && !notificationLogo.visible
                        text: card.windowsSecurityToast ? "\ue8e8" : "\ue5c3"
                        color: card.ink
                        font.pixelSize: 21
                    }

                    PreviewIcon {
                        id: senderIcon
                        visible: status === Image.Ready
                        // The legacy Windows Security sender resolves to a blank shell icon.
                        source: card.windowsSecurityToast ? "" : card.appIcon
                    }

                    PreviewIcon {
                        id: notificationLogo
                        visible: status === Image.Ready && !senderIcon.visible
                        source: senderIcon.status === Image.Ready ? "" : card.toastLogo
                        asynchronous: true
                    }
                }

                RowLayout {
                    anchors.left: avatar.right
                    anchors.leftMargin: 11
                    anchors.right: closePreview.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: avatar.verticalCenter
                    spacing: 5

                    PreviewText {
                        Layout.maximumWidth: Math.max(0, parent.width - (ageBadge.visible ? ageBadge.width + 5 : 0))
                        text: card.sender
                        color: card.ink
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        id: ageBadge

                        visible: card.width >= 260
                        implicitWidth: ageText.implicitWidth + (card.lead ? 14 : 0)
                        implicitHeight: 22
                        radius: height / 2
                        color: card.lead ? Qt.alpha(card.accent, 0.21) : "transparent"

                        PreviewText {
                            id: ageText

                            anchors.centerIn: parent
                            text: card.lead ? card.ageLabel : "·  " + card.ageLabel
                            color: card.lead ? card.ink : card.mutedInk
                            font.pixelSize: 11
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                ToolButton {
                    id: closePreview

                    x: parent.width - width - 14
                    y: card.headerCenter - height / 2
                    width: 32
                    height: width
                    leftPadding: 0
                    rightPadding: 0
                    topPadding: 0
                    bottomPadding: 0
                    focusPolicy: Qt.NoFocus
                    hoverEnabled: true
                    Accessible.name: ColorSchemes.translate("notifications.dismissPreview")
                    onClicked: card.hidePreview()

                    background: Rectangle {
                        radius: closePreview.down ? 11 : width / 2
                        color: card.lead ? Qt.tint(previews.theme.colors.control, Qt.alpha(card.accent,
                            closePreview.down ? 0.18 : closePreview.hovered ? 0.09 : 0))
                            : closePreview.down ? previews.theme.colors.controlPressed
                            : closePreview.hovered ? previews.theme.colors.controlHover : previews.theme.colors.control
                    }

                    contentItem: Item {
                        PreviewGlyph {
                            text: "\ue5cd"
                            color: card.ink
                            font.pixelSize: 18
                        }
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }

                ColumnLayout {
                    x: 18
                    y: card.lead ? 58 : 55
                    width: parent.width - (cornerArt.visible ? 112 : 36)
                    spacing: card.lead ? 6 : 3

                    PreviewText {
                        Layout.fillWidth: true
                        text: card.heading || card.sender
                        color: card.ink
                        font.pixelSize: card.lead ? 21 : 17
                        font.weight: Font.Bold
                    }

                    PreviewText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: card.body
                        color: card.mutedInk
                        font.pixelSize: card.lead ? 13 : 12
                        wrapMode: Text.Wrap
                        maximumLineCount: card.lead ? 2 : 1
                    }
                }
            }
        }
    }
}
