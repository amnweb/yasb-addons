pragma ComponentBehavior: Bound

// A copy of YASB's PowerMenu widget with a neo-brutalist menu. Delete this folder to get YASB's own back.

import QtQuick
import QtQuick.Effects
import QtQuick.Templates as T
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../BrutKit"

Item {
    id: powerMenu

    component PopupIcons: QtObject {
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

        // The glyph on the bar, drawn in iconFont and the text colour
        property string icon: "\ue7e8"
        property int iconSize: theme.bar.iconFont.pixelSize
        // The buttons, in order, each with its action's icon from popupIcons. Actions: lock, signout, sleep, hibernate,
        // restart, shutdown, force_restart, force_shutdown
        property var buttons: [
            { action: "lock", label: qsTr("Lock") },
            { action: "signout", label: qsTr("Sign out") },
            { action: "sleep", label: qsTr("Sleep") },
            { action: "restart", label: qsTr("Restart") },
            { action: "shutdown", label: qsTr("Shut down") }
        ]
        // Your picture, name, email and account type above the buttons
        property bool showUser: true
        property int avatarSize: 96
        property bool showUptime: true
        // How dark the screen gets behind the menu, 0 to 1; it is also blurred when the bar has a backdrop
        property real dim: 0.55
        // Fade in and out, in milliseconds
        property int animationDuration: 200
        // The icon on the bar takes the theme's text colour unless the widget file sets it
        property color textColor: theme.colors.textOnAccent
        // Text and icons on the full-screen menu, which is always over a darkened screen
        property color menuColor: "#ffffff"
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The popup: the theme's, unless set here
        // The user's name, email and account type, each button's glyph and text, and the uptime, in the theme's
        // popup font family
        property font userNameFont
        userNameFont.family: theme.popup.font.family
        userNameFont.pixelSize: 32
        userNameFont.weight: 600
        property font emailFont
        emailFont.family: theme.popup.font.family
        emailFont.pixelSize: 13
        emailFont.weight: 600
        property font accountTypeFont
        accountTypeFont.family: theme.popup.font.family
        accountTypeFont.pixelSize: 11
        accountTypeFont.weight: 600
        property int buttonIconSize: 24
        property font buttonFont
        buttonFont.family: theme.popup.font.family
        buttonFont.pixelSize: 13
        buttonFont.weight: 600
        property font uptimeFont
        uptimeFont.family: theme.popup.font.family
        uptimeFont.pixelSize: 12
        readonly property PopupIcons popupIcons: PopupIcons {
            // In place of your picture while there is none
            user: "\ue77b"
            lock: "\ue72e"
            signout: "\uf3b1"
            sleep: "\ue708"
            restart: "\ue777"
            shutdown: "\ue7e8"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: powerMenu.theme
    }

    readonly property bool dark: theme.dark

    readonly property Look look: Look {
        theme: powerMenu.theme
    }

    // Held so the garbage collector doesn't destroy the open menu
    property Window opened: null

    implicitWidth: settings.iconSize
    implicitHeight: settings.iconSize
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Power menu")
    Accessible.onPressAction: open()

    function open() {
        if (opened)
            return
        const screen = powerMenu.Screen
        opened = overlay.createObject(null, {
            area: Qt.rect(screen.virtualX, screen.virtualY, screen.width, screen.height)
        })
    }

    // force_restart reads popupIcons.forceRestart
    function buttonIcon(action: string): string {
        return settings.popupIcons[action.replace(/_(\w)/g, (match, letter) => letter.toUpperCase())] ?? ""
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return qsTr("Up %1 d %2 h").arg(days).arg(hours)
        if (hours > 0)
            return qsTr("Up %1 h %2 min").arg(hours).arg(minutes)
        return qsTr("Up %1 min").arg(minutes)
    }

    PowerSession {
        id: power
    }

    User {
        id: user
    }

    Text {
        anchors.centerIn: parent
        text: powerMenu.settings.icon
        color: powerMenu.settings.textColor
        font.family: powerMenu.settings.iconFont.family
        font.weight: powerMenu.settings.iconFont.weight
        font.variableAxes: powerMenu.settings.iconFont.variableAxes
        font.pixelSize: powerMenu.settings.iconSize
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: powerMenu.open()
    }

    Component {
        id: overlay

        Window {
            id: window

            required property rect area
            property real reveal: 0
            // The action to run once the menu has faded out, "" to only close
            property string pending: ""

            function dismiss(action: string) {
                if (fadeOut.running)
                    return
                pending = action
                fadeIn.stop()
                fadeOut.start()
            }

            flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            color: "transparent"
            x: area.x
            y: area.y
            width: area.width
            height: area.height

            Component.onCompleted: {
                power.refresh()
                visible = true
                requestActivate()
                fadeIn.start()
            }

            onActiveChanged: {
                if (!active)
                    dismiss("")
            }

            onVisibleChanged: {
                if (visible)
                    return
                // Cleared now, the window itself is deleted later, so the menu can open again straight away
                powerMenu.opened = null
                destroy()
            }

            NumberAnimation {
                id: fadeIn

                target: window
                property: "reveal"
                to: 1
                duration: powerMenu.settings.animationDuration
                easing.type: Easing.OutCubic
            }

            SequentialAnimation {
                id: fadeOut

                NumberAnimation {
                    target: window
                    property: "reveal"
                    to: 0
                    duration: powerMenu.settings.animationDuration
                    easing.type: Easing.InCubic
                }

                ScriptAction {
                    script: {
                        const action = window.pending
                        window.close()
                        if (action)
                            power.run(action)
                    }
                }
            }

            // Blurred behind when the bar has a backdrop, like the bar's popups, and fading with the menu
            Backdrop {
                bar: powerMenu.Window.window
                item: shade
            }

            Rectangle {
                id: shade

                anchors.fill: parent
                color: Qt.alpha("#000000", powerMenu.settings.dim)
                opacity: window.reveal
            }

            // A click anywhere but a button closes the menu
            MouseArea {
                anchors.fill: parent
                onClicked: window.dismiss("")
            }

            FocusScope {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: window.dismiss("")

                Column {
                    anchors.centerIn: parent
                    spacing: 26
                    opacity: window.reveal
                    scale: 0.92 + 0.08 * window.reveal

                    // Who is signed in
                    Card {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: powerMenu.settings.showUser
                        look: powerMenu.look
                        width: actions.implicitWidth + 2 * inset + 6
                        inset: 24

                        Row {
                            spacing: 22

                            Item {
                                id: avatar

                                width: powerMenu.settings.avatarSize
                                height: powerMenu.settings.avatarSize

                                Rectangle {
                                    x: 5
                                    y: 5
                                    width: parent.width
                                    height: parent.height
                                    radius: 16
                                    color: powerMenu.look.ink
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 16
                                    color: powerMenu.look.accent

                                    Text {
                                        anchors.centerIn: parent
                                        visible: picture.status !== Image.Ready
                                        text: powerMenu.settings.popupIcons.user
                                        color: powerMenu.look.onFill
                                        font.family: powerMenu.look.iconFont.family
                                        font.pixelSize: Math.round(powerMenu.settings.avatarSize * 0.4)
                                    }
                                }

                                Item {
                                    anchors.fill: parent
                                    visible: picture.status === Image.Ready
                                    layer.enabled: visible
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: mask
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 1
                                    }

                                    Image {
                                        id: picture

                                        anchors.fill: parent
                                        source: user.picture
                                        sourceSize: Qt.size(powerMenu.settings.avatarSize * 2, powerMenu.settings.avatarSize * 2)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }

                                    Rectangle {
                                        id: mask

                                        anchors.fill: parent
                                        radius: 16
                                        visible: false
                                        layer.enabled: true
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 16
                                    color: "transparent"
                                    border.width: 3
                                    border.color: powerMenu.look.ink
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6

                                Text {
                                    text: user.name
                                    textFormat: Text.PlainText
                                    color: powerMenu.look.text
                                    font: powerMenu.settings.userNameFont
                                }

                                Text {
                                    visible: text !== ""
                                    text: user.email
                                    textFormat: Text.PlainText
                                    color: powerMenu.look.secondary
                                    font: powerMenu.settings.emailFont
                                }

                                Row {
                                    spacing: 10

                                    Tag {
                                        visible: user.accountType !== ""
                                        look: powerMenu.look
                                        fill: powerMenu.look.yellow
                                        label: user.accountType
                                    }

                                    Tag {
                                        visible: powerMenu.settings.showUptime
                                        look: powerMenu.look
                                        fill: powerMenu.look.green
                                        label: powerMenu.uptimeText(power.uptime)
                                    }
                                }
                            }
                        }
                    }

                    // The buttons
                    Card {
                        anchors.horizontalCenter: parent.horizontalCenter
                        look: powerMenu.look
                        width: actions.implicitWidth + 2 * inset + 6
                        inset: 24

                        Row {
                            id: actions

                            spacing: 20
                            bottomPadding: 6

                            Repeater {
                                model: powerMenu.settings.buttons

                                T.AbstractButton {
                                    id: button

                                    required property var modelData
                                    required property int index
                                    readonly property bool lit: hovered || visualFocus

                                    objectName: `power-${modelData.action}`
                                    width: 118
                                    height: 118
                                    hoverEnabled: true
                                    focus: index === 0
                                    text: modelData.label ?? modelData.action
                                    Accessible.name: text
                                    onClicked: window.dismiss(modelData.action)
                                    Keys.onReturnPressed: clicked()
                                    Keys.onEnterPressed: clicked()
                                    Keys.onRightPressed: nextItemInFocusChain(true)?.forceActiveFocus(Qt.TabFocusReason)
                                    Keys.onLeftPressed: nextItemInFocusChain(false)?.forceActiveFocus(Qt.BacktabFocusReason)

                                    contentItem: Item {
                                        Rectangle {
                                            x: 6
                                            y: 6
                                            width: button.width
                                            height: button.height
                                            radius: 16
                                            color: powerMenu.look.ink
                                        }

                                        // Lifts under the pointer or the focus, and sinks into its shadow while pressed
                                        Rectangle {
                                            x: button.pressed ? 5 : button.lit ? -3 : 0
                                            y: x
                                            width: button.width
                                            height: button.height
                                            radius: 16
                                            color: [powerMenu.look.yellow, powerMenu.look.accent, powerMenu.look.purple,
                                                powerMenu.look.coral, powerMenu.look.pink][button.index % 5]
                                            border.width: button.visualFocus ? 4 : 3
                                            border.color: powerMenu.look.ink

                                            Behavior on x {
                                                NumberAnimation { duration: 90 }
                                            }

                                            Column {
                                                anchors.centerIn: parent
                                                spacing: 12

                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: powerMenu.buttonIcon(button.modelData.action)
                                                    color: powerMenu.look.onFill
                                                    font.family: powerMenu.look.iconFont.family
                                                    font.pixelSize: 34
                                                }

                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: button.text
                                                    color: powerMenu.look.onFill
                                                    font: powerMenu.look.strongFont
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
        }
    }
}
