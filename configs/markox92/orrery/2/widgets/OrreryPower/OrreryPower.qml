pragma ComponentBehavior: Bound

// Orrery power: a power button at the end of the rail. It opens a card with your picture, name and uptime, and the
// ways to leave the PC. Sign out, restart and shut down ask for a second click before they run.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Icons: QtObject {
        property string power
        property string lock
        property string signout
        property string sleep
        property string hibernate
        property string restart
        property string shutdown
    }

    component Settings: QtObject {
        required property Theme theme

        // The actions, in order: lock, signout, sleep, hibernate, restart, shutdown
        property list<string> actions: ["lock", "sleep", "signout", "restart", "shutdown"]
        // Actions that run only on a second click within confirmTimeout milliseconds
        property list<string> confirm: ["signout", "restart", "shutdown"]
        property int confirmTimeout: 3000
        // Keys that open the card, such as "alt+shift+p"; "" for none
        property string hotkey: ""
        property int buttonSize: 34
        property color iconColor: theme.colors.textSecondary
        property color hoverIconColor: theme.colors.critical
        property color hoverColor: Qt.alpha(theme.colors.critical, 0.14)
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: 15
        readonly property Icons icons: Icons {
            power: "\ue7e8"
            lock: "\ue72e"
            signout: "\uf3b1"
            sleep: "\ue708"
            hibernate: "\ue823"
            restart: "\ue777"
            shutdown: "\ue7e8"
        }
        // The card: the theme's, unless set here
        property int popupWidth: 260
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color popupCardColor: theme.colors.card
        property color popupDangerColor: theme.colors.critical
        property color popupAccentColor: theme.colors.accent
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupNameFont
        popupNameFont.family: theme.popup.font.family
        popupNameFont.pixelSize: 15
        popupNameFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property string edge: bar.edge

    // The action waiting for its second click
    property string armed: ""

    readonly property var labels: ({
        lock: qsTr("Lock"),
        signout: qsTr("Sign out"),
        sleep: qsTr("Sleep"),
        hibernate: qsTr("Hibernate"),
        restart: qsTr("Restart"),
        shutdown: qsTr("Shut down")
    })

    function uptimeText(seconds: int): string {
        const d = Math.floor(seconds / 86400)
        const h = Math.floor(seconds % 86400 / 3600)
        const m = Math.floor(seconds % 3600 / 60)
        if (d > 0)
            return qsTr("up %1d %2h").arg(d).arg(h)
        if (h > 0)
            return qsTr("up %1h %2m").arg(h).arg(m)
        return qsTr("up %1m").arg(m)
    }

    function trigger(action: string) {
        if (settings.confirm.indexOf(action) >= 0 && armed !== action) {
            armed = action
            disarm.restart()
            return
        }
        armed = ""
        popup.close()
        session.run(action)
    }

    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - popup.width - gap : start.x + (width - popup.width) / 2
        let py = edge === "top" ? start.y + height + gap
            : edge === "bottom" ? start.y - popup.height - gap : start.y + height - popup.height
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        armed = ""
        session.refresh()
        placePopup()
        popup.open()
    }

    implicitWidth: settings.buttonSize
    implicitHeight: settings.buttonSize
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Power")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    PowerSession {
        id: session
    }

    User {
        id: user
    }

    Timer {
        id: disarm

        interval: root.settings.confirmTimeout
        onTriggered: root.armed = ""
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.settings.buttonSize
        height: width
        radius: width / 2
        color: area.containsMouse || popup.visible ? root.settings.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation { duration: 140 }
        }

        Text {
            anchors.centerIn: parent
            text: root.settings.icons.power
            textFormat: Text.PlainText
            color: area.containsMouse || popup.visible ? root.settings.hoverIconColor : root.settings.iconColor
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: qsTr("Power")
        width: root.settings.popupWidth
        height: content.implicitHeight + 24
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                root.armed = ""
            }
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            transform: Translate {
                x: root.edge === "left" ? -12 * (1 - popup.reveal) : root.edge === "right" ? 12 * (1 - popup.reveal) : 0
                y: root.edge === "top" ? -12 * (1 - popup.reveal) : root.edge === "bottom" ? 12 * (1 - popup.reveal) : 0
            }

            ColumnLayout {
                id: content

                x: 12
                y: 12
                width: parent.width - 24
                spacing: 2

                // Who is signed in
                Rectangle {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 6
                    implicitHeight: 64
                    radius: root.settings.popupRadius - 6
                    color: root.settings.popupCardColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        Item {
                            implicitWidth: 40
                            implicitHeight: 40

                            Image {
                                id: avatar

                                anchors.fill: parent
                                source: user.picture
                                sourceSize.width: 80
                                sourceSize.height: 80
                                fillMode: Image.PreserveAspectCrop
                                visible: false
                            }

                            Item {
                                id: avatarMask

                                anchors.fill: parent
                                layer.enabled: true
                                visible: false

                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                }
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: avatar
                                maskEnabled: true
                                maskSource: avatarMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                                visible: avatar.status === Image.Ready
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "transparent"
                                border.width: 2
                                border.color: Qt.alpha(root.settings.popupAccentColor, 0.6)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                text: user.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupTextColor
                                font: root.settings.popupNameFont
                            }

                            Text {
                                Layout.fillWidth: true
                                text: session.uptime > 0 ? root.uptimeText(session.uptime) : user.accountType
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 12
                            }
                        }
                    }
                }

                Repeater {
                    model: root.settings.actions

                    delegate: Rectangle {
                        id: action

                        required property string modelData
                        readonly property bool isArmed: root.armed === modelData

                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 8
                        color: isArmed ? Qt.alpha(root.settings.popupDangerColor, 0.16)
                            : actionArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                        Accessible.role: Accessible.Button
                        Accessible.name: root.labels[modelData] ?? modelData
                        Accessible.onPressAction: root.trigger(modelData)

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            Text {
                                text: root.settings.icons[action.modelData] ?? ""
                                textFormat: Text.PlainText
                                color: action.isArmed ? root.settings.popupDangerColor : root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupIconFont.family
                                font.weight: root.settings.popupIconFont.weight
                                font.variableAxes: root.settings.popupIconFont.variableAxes
                                font.pixelSize: 15
                            }

                            Text {
                                Layout.fillWidth: true
                                text: action.isArmed ? qsTr("Click again to %1").arg((root.labels[action.modelData] ?? action.modelData).toLowerCase())
                                    : root.labels[action.modelData] ?? action.modelData
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: action.isArmed ? root.settings.popupDangerColor : root.settings.popupTextColor
                                font: root.settings.popupFont
                            }
                        }

                        MouseArea {
                            id: actionArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.trigger(action.modelData)
                        }
                    }
                }
            }
        }
    }
}
