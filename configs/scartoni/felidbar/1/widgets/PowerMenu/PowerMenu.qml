pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"

Item {
    id: powerMenu

    component PopupIcons: QtObject {
        property string clock
        property string user
        property string lock
        property string signout
        property string sleep
        property string hibernate
        property string restart
        property string shutdown
        property string forceRestart
        property string forceShutdown
    }

    component Settings: QtObject {
        required property Theme theme

        property string icon: "\uf8c7"
        property int iconSize: theme.bar.iconFont.pixelSize
        // The buttons, in order, each with its action's icon from popupIcons. Actions: lock, signout, sleep, hibernate,
        // restart, shutdown, force_restart, force_shutdown
        property var buttons: [
            { action: "lock", label: ColorSchemes.translate("common.lock") },
            { action: "signout", label: ColorSchemes.translate("common.signOut") },
            { action: "sleep", label: ColorSchemes.translate("common.sleep") },
            { action: "hibernate", label: ColorSchemes.translate("power.hibernate") },
            { action: "restart", label: ColorSchemes.translate("common.restart") },
            { action: "shutdown", label: ColorSchemes.translate("common.shutDown") }
        ]
        // Your picture, name, email and account type above the buttons
        property bool showUser: true
        property int avatarSize: 72
        property bool showUptime: true
        property int popupWidth: 524
        property color textColor: theme.colors.critical
        property color menuColor: theme.colors.text
        property color profileColor: theme.colors.accent
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // Profile details, action labels and uptime use the popup font family.
        property font userNameFont
        userNameFont.family: theme.popup.font.family
        userNameFont.pixelSize: 23
        userNameFont.weight: 600
        property font emailFont
        emailFont.family: theme.popup.font.family
        emailFont.pixelSize: 13
        property int buttonIconSize: 34
        property font buttonFont
        buttonFont.family: theme.popup.font.family
        buttonFont.pixelSize: 14
        buttonFont.weight: 600
        property font uptimeFont
        uptimeFont.family: theme.popup.font.family
        uptimeFont.pixelSize: 12
        readonly property PopupIcons popupIcons: PopupIcons {
            clock: "\ue8b5"
            // In place of your picture while there is none
            user: "\uf20b"
            lock: "\ue899"
            signout: "\ue9ba"
            sleep: "\uf159"
            hibernate: "\ue213"
            restart: "\uf053"
            shutdown: "\uf8c7"
            forceRestart: restart
            forceShutdown: shutdown
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool triggerHighlighted: powerButton.containsMouse || popup.visible
    readonly property Settings settings: Settings {
        theme: powerMenu.theme
    }

    implicitWidth: Math.max(34, settings.iconSize)
    implicitHeight: bar.vertical ? Math.max(34, settings.iconSize) : settings.iconSize
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("power.powerMenu")
    Accessible.expanded: popup.visible
    Accessible.onPressAction: open(true)
    Keys.onReturnPressed: open(true)
    Keys.onEnterPressed: open(true)
    Keys.onSpacePressed: open(true)

    function open(keyboard: bool) {
        if (popup.visible) {
            popup.close()
            return
        }
        power.refresh()
        popup.open()
        if (keyboard)
            actions.itemAt(0)?.forceActiveFocus(Qt.TabFocusReason)
    }

    Component.onDestruction: {
        popup.pendingAction = ""
        popup.hide()
    }

    // force_restart reads popupIcons.forceRestart
    function buttonIcon(action: string): string {
        return settings.popupIcons[action.replace(/_(\w)/g, (match, letter) => letter.toUpperCase())] ?? ""
    }

    function actionTone(action: string): color {
        const palette = theme as Themes.FelidbarTheme
        switch (action) {
        case "lock": return theme.colors.accent
        case "signout": return palette?.processorAccent ?? theme.colors.accent
        case "sleep": return palette?.clockAccent ?? theme.colors.accent
        case "hibernate": return palette?.weatherAccent ?? theme.colors.accent
        case "restart":
        case "force_restart": return theme.colors.warning
        default: return theme.colors.critical
        }
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return ColorSchemes.translate("power.uptimeDH").arg(days).arg(hours)
        if (hours > 0)
            return ColorSchemes.translate("power.uptimeHMin").arg(hours).arg(minutes)
        return ColorSchemes.translate("power.uptimeMin").arg(minutes)
    }

    PowerSession {
        id: power
    }

    User {
        id: userProfile
    }

    Rectangle {
        readonly property int sideInset: powerMenu.bar.pillFormat === true ? 6 : 4
        readonly property real outerRadius: powerMenu.bar.pillFormat === true ? radius
            : Math.min(radius, Math.max(0, powerMenu.bar.radius - sideInset))

        anchors.centerIn: parent
        width: powerMenu.bar.vertical ? Math.max(0, parent.width - 2 * sideInset) : parent.width
        height: powerMenu.bar.vertical ? parent.height : Math.max(0, parent.height - 2 * sideInset)
        radius: Math.min(width, height) / 2
        topRightRadius: powerMenu.bar.vertical ? radius : outerRadius
        bottomLeftRadius: powerMenu.bar.vertical ? outerRadius : radius
        bottomRightRadius: outerRadius
        color: powerMenu.triggerHighlighted ? powerMenu.settings.textColor
            : Qt.alpha(powerMenu.settings.textColor, 0.13)
        Behavior on color { ColorAnimation { duration: 125 } }
    }

    function solidTone(base: color, tone: color, amount: real): color {
        return Qt.tint(Qt.rgba(base.r, base.g, base.b, 1), Qt.alpha(tone, amount))
    }

    function accessibleTone(value: color, against: color, toward: color): color {
        return (theme as Themes.FelidbarTheme)?.adjustContrast(value, against, toward) ?? value
    }

    function revealAction(action: Item) {
        const top = action.mapToItem(panel, 0, 0).y
        if (top < viewport.contentY)
            viewport.contentY = top
        else if (top + action.height > viewport.contentY + viewport.height)
            viewport.contentY = Math.min(viewport.contentHeight - viewport.height,
                top + action.height - viewport.height)
    }

    Text {
        id: powerIcon

        anchors.centerIn: parent
        text: powerMenu.settings.icon
        color: powerMenu.triggerHighlighted
            ? ((powerMenu.theme as Themes.FelidbarTheme)?.contrastingText(powerMenu.settings.textColor)
                ?? powerMenu.theme.colors.textOnAccent)
            : powerMenu.settings.textColor
        font.family: powerMenu.settings.iconFont.family
        font.weight: powerMenu.settings.iconFont.weight
        font.variableAxes: powerMenu.settings.iconFont.variableAxes
        font.pixelSize: powerMenu.settings.iconSize

        Behavior on color { ColorAnimation { duration: 125 } }
    }

    MouseArea {
        id: powerButton
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: powerMenu.open(false)
    }

    BarInfoToolTip {
        bar: powerMenu.bar
        anchorItem: powerIcon
        hoverRequested: powerButton.containsMouse && !powerButton.pressed && !popup.visible
        tonalDetail: true
        onAboutToShow: power.refresh()
        text: ColorSchemes.translate("power.powerMenu")
        detail: powerMenu.uptimeText(power.uptime)
    }

    component Glyph: Text {
        font.family: powerMenu.settings.popupIconFont.family
        font.weight: powerMenu.settings.popupIconFont.weight
        font.variableAxes: powerMenu.settings.popupIconFont.variableAxes
        Accessible.ignored: true
    }

    Connections {
        target: powerMenu.Window.window
        function onVisibleChanged() {
            if (!powerMenu.Window.window?.visible) {
                popup.pendingAction = ""
                popup.hide()
            }
        }
    }

    BackdropPopup {
        id: popup

        property real reveal: 0
        property string pendingAction: ""

        title: ColorSchemes.translate("common.power")
        width: Math.max(1, Math.min(powerMenu.settings.popupWidth, powerMenu.Screen.width - 32))
        height: Math.min(panel.implicitHeight + 2 * viewport.anchors.margins,
            Math.max(1, powerMenu.Screen.height - 32))
        x: Math.round(powerMenu.Screen.virtualX + (powerMenu.Screen.width - width) / 2)
        y: Math.round(powerMenu.Screen.virtualY + (powerMenu.Screen.height - height) / 2)
        anchor: powerMenu
        theme: powerMenu.theme
        font: powerMenu.settings.buttonFont
        backdropItem: null
        enter: NumberAnimation {
            target: popup
            property: "reveal"
            to: 1
            duration: powerMenu.theme.popup.openDuration
            easing.type: Easing.OutCubic
        }
        exit: NumberAnimation {
            target: popup
            property: "reveal"
            to: 0
            duration: powerMenu.theme.popup.closeDuration
            easing.type: Easing.InCubic
        }
        onVisibleChanged: {
            if (visible)
                return
            reveal = 0
            viewport.contentY = 0
            const action = pendingAction
            pendingAction = ""
            if (action)
                power.run(action)
        }

        Rectangle {
            id: surface
            readonly property color cardColor: powerMenu.theme.colors.card
            readonly property color secondaryInk: powerMenu.accessibleTone(
                powerMenu.theme.colors.textSecondary, color, powerMenu.settings.menuColor)
            anchors.fill: parent
            radius: (powerMenu.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 24
            border.width: (powerMenu.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: powerMenu.theme.popup.border
            color: ColorSchemes.popupSurface(powerMenu.solidTone(
                powerMenu.theme.popup.background, powerMenu.settings.profileColor, 0.035))
            scale: 0.97 + 0.03 * popup.reveal
            transformOrigin: Item.Center

            Flickable {
                id: viewport

                anchors.fill: parent
                anchors.margins: 18
                clip: true
                contentWidth: width
                contentHeight: panel.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}

                ColumnLayout {
                    id: panel
                    width: viewport.width - (viewport.contentHeight > viewport.height ? 8 : 0)
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6
                        Layout.topMargin: 4
                        spacing: 16

                        Rectangle {
                            visible: powerMenu.settings.showUser && panel.width >= 300
                            Layout.preferredWidth: powerMenu.settings.avatarSize
                            Layout.preferredHeight: powerMenu.settings.avatarSize
                            radius: width / 2
                            color: powerMenu.solidTone(surface.cardColor, powerMenu.settings.profileColor, 0.23)
                            antialiasing: true

                            Glyph {
                                anchors.centerIn: parent
                                visible: picture.status !== Image.Ready
                                text: powerMenu.settings.popupIcons.user
                                color: powerMenu.accessibleTone(powerMenu.settings.profileColor,
                                    parent.color, powerMenu.settings.menuColor)
                                font.pixelSize: Math.round(powerMenu.settings.avatarSize * 0.60)
                            }
                            Image {
                                id: picture
                                anchors.fill: parent
                                anchors.margins: 2
                                source: popup.visible && powerMenu.settings.showUser ? userProfile.picture : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                visible: status === Image.Ready
                                layer.enabled: visible
                                layer.smooth: true
                                layer.effect: MultiEffect {
                                    maskEnabled: true
                                    maskSource: avatarMask
                                    // Keep fractional alpha from the antialiased mask.
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                }
                            }
                            Rectangle {
                                id: avatarMask
                                anchors.fill: picture
                                radius: width / 2
                                visible: false
                                antialiasing: true
                                layer.enabled: picture.visible
                                layer.smooth: true
                                layer.textureSize: Qt.size(width * 2, height * 2)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: powerMenu.settings.showUser
                                    ? userProfile.name || ColorSchemes.translate("power.windowsAccount") : popup.title
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font: powerMenu.settings.userNameFont
                                color: powerMenu.settings.menuColor
                                Accessible.role: Accessible.Heading
                            }
                            Text {
                                visible: powerMenu.settings.showUser && text !== ""
                                Layout.fillWidth: true
                                text: userProfile.email
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font: powerMenu.settings.emailFont
                                color: surface.secondaryInk
                            }
                            Flow {
                                Layout.fillWidth: true
                                Layout.topMargin: 5
                                spacing: 6

                                ProfileChip {
                                    visible: powerMenu.settings.showUser && label !== ""
                                    label: userProfile.accountType
                                    tone: powerMenu.settings.profileColor
                                }
                                ProfileChip {
                                    visible: powerMenu.settings.showUptime
                                    label: powerMenu.uptimeText(power.uptime)
                                    tone: powerMenu.theme.colors.success
                                    icon: powerMenu.settings.popupIcons.clock
                                }
                            }
                        }
                    }

                    GridLayout {
                        id: grid
                        Layout.fillWidth: true
                        columns: popup.width >= 428 ? 3 : popup.width >= 288 ? 2 : 1
                        uniformCellWidths: true
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            id: actions
                            model: powerMenu.settings.buttons

                            delegate: T.Button {
                                id: powerAction
                                required property var modelData
                                required property int index
                                readonly property color tone: powerMenu.actionTone(modelData.action)
                                readonly property color ink: powerMenu.accessibleTone(tone,
                                    actionSurface.color, powerMenu.settings.menuColor)
                                objectName: `power-${modelData.action}`
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Layout.preferredHeight: Math.max(96, contentItem.implicitHeight + 24)
                                padding: 8
                                hoverEnabled: true
                                focusPolicy: Qt.StrongFocus
                                text: modelData.label ?? modelData.action
                                font: powerMenu.settings.buttonFont
                                enabled: !popup.closing
                                onClicked: {
                                    popup.pendingAction = modelData.action
                                    popup.close()
                                }
                                Keys.onReturnPressed: event => { if (enabled && !event.isAutoRepeat) clicked() }
                                Keys.onEnterPressed: event => { if (enabled && !event.isAutoRepeat) clicked() }
                                Keys.onLeftPressed: actions.itemAt(index - 1)?.forceActiveFocus(Qt.BacktabFocusReason)
                                Keys.onRightPressed: actions.itemAt(index + 1)?.forceActiveFocus(Qt.TabFocusReason)
                                Keys.onUpPressed: actions.itemAt(index - grid.columns)?.forceActiveFocus(Qt.BacktabFocusReason)
                                Keys.onDownPressed: actions.itemAt(index + grid.columns)?.forceActiveFocus(Qt.TabFocusReason)
                                onActiveFocusChanged: {
                                    if (activeFocus && viewport.contentHeight > viewport.height)
                                        powerMenu.revealAction(powerAction)
                                }
                                HoverHandler { cursorShape: Qt.PointingHandCursor }

                                background: Rectangle {
                                    id: actionSurface
                                    radius: powerAction.down ? 14 : powerAction.hovered ? 28 : 21
                                    color: powerMenu.solidTone(surface.cardColor, powerAction.tone,
                                        powerAction.down ? 0.42 : powerAction.hovered ? 0.32 : 0.18)
                                    border.width: powerAction.visualFocus ? 2 : 0
                                    border.color: powerAction.ink
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                }

                                contentItem: Item {
                                    implicitHeight: caption.implicitHeight
                                    Column {
                                        id: caption
                                        anchors.centerIn: parent
                                        width: parent.width
                                        spacing: 7
                                        Glyph {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: powerMenu.buttonIcon(powerAction.modelData.action)
                                            font.pixelSize: powerMenu.settings.buttonIconSize
                                            color: powerAction.ink
                                        }
                                        Text {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignHCenter
                                            text: powerAction.text
                                            textFormat: Text.PlainText
                                            font: powerAction.font
                                            color: powerAction.ink
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                            Accessible.ignored: true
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

    component ProfileChip: Rectangle {
        id: chip
        required property string label
        required property color tone
        property string icon: ""
        readonly property color ink: powerMenu.accessibleTone(tone, color, powerMenu.settings.menuColor)
        width: Math.min(parent.width, chipContent.implicitWidth + 20)
        height: 26
        radius: height / 2
        color: powerMenu.solidTone(powerMenu.theme.colors.card, tone, 0.14)

        RowLayout {
            id: chipContent
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 5
            Glyph {
                visible: chip.icon !== ""
                text: chip.icon
                color: chip.ink
                font.pixelSize: 15
            }
            Text {
                Layout.fillWidth: true
                text: chip.label
                textFormat: Text.PlainText
                font: powerMenu.settings.uptimeFont
                color: chip.ink
                elide: Text.ElideRight
            }
        }
    }
}
