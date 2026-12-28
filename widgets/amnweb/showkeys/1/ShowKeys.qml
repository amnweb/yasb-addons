pragma ComponentBehavior: Bound

// Shows the shortcuts you press at the bottom of the screen. A click on the icon turns it on and off.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // Hotkey that turns it on and off, such as "win+shift+k"; "" for none
        property string hotkey: ""
        // Turn it on when YASB starts
        property bool startOn: false
        // Milliseconds the keys stay after you press them
        property int duration: 2000
        // Pixels from the keys to the bottom of the screen
        property int bottomMargin: 100
        // The icon on the bar
        property string icon: "\ue765"
        property int iconSize: theme.bar.iconFont.pixelSize
        property color iconColor: theme.colors.text
        property color activeIconColor: theme.colors.accent
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property bool tooltip: true
        // The keys: the theme's colours and font, unless set here
        property color panelColor: theme.colors.background
        property color panelBorderColor: theme.colors.border
        property color keyColor: Qt.tint(theme.colors.background, Qt.alpha(theme.colors.accent, 0.16))
        // A key while you hold it
        property color heldKeyColor: Qt.tint(theme.colors.background, Qt.alpha(theme.colors.accent, 0.38))
        property color keyTextColor: theme.colors.text
        property font keyFont
        keyFont.family: theme.popup.font.family
        keyFont.pixelSize: 22
        keyFont.weight: 700
        // Milliseconds a key takes to appear or go
        property int moveDuration: 167
    }

    component Keycap: Item {
        id: cap

        required property int index
        required property string name
        required property bool down
        required property bool leaving
        // How far it is in the row and how far it is pressed, 0 to 1
        property real shown: overlay.visible ? 0 : 1
        property real press: 0
        readonly property color face: Qt.tint(root.settings.keyColor, Qt.alpha(root.settings.heldKeyColor, press))

        width: (key.width + 10) * shown
        height: 50

        Component.onCompleted: shown = 1
        onLeavingChanged: shown = 0
        onShownChanged: {
            if (leaving && shown === 0)
                keys.remove(index)
        }

        Behavior on shown { NumberAnimation { duration: root.settings.moveDuration; easing.type: Easing.OutCubic } }

        states: State {
            name: "down"
            when: cap.down
            PropertyChanges { cap.press: 1 }
        }
        transitions: [
            Transition {
                to: "down"
                NumberAnimation { property: "press"; duration: 60; easing.type: Easing.OutCubic }
            },
            Transition {
                from: "down"
                NumberAnimation { property: "press"; duration: 250; easing.type: Easing.OutCubic }
            }
        ]

        Item {
            id: key

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(48, (logo.visible ? logo.width : label.implicitWidth) + 32)
            height: 50
            opacity: cap.shown
            scale: cap.shown

            // The side of the key, seen under its face
            Rectangle {
                y: 4
                width: parent.width
                height: 46
                radius: 12
                color: Qt.darker(cap.face, 1.6)
            }

            // A light line along the top
            Rectangle {
                width: parent.width
                height: 46
                radius: 12
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.lighter(cap.face, 1.6) }
                    GradientStop { position: 0.5; color: cap.face }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: 11
                    gradient: Gradient {
                        GradientStop { position: 0; color: cap.face }
                        GradientStop { position: 1; color: Qt.darker(cap.face, 1.12) }
                    }
                }

                Grid {
                    id: logo

                    anchors.centerIn: parent
                    visible: cap.name === "Win"
                    columns: 2
                    spacing: 2

                    Repeater {
                        model: 4

                        Rectangle {
                            width: 8
                            height: 8
                            color: root.settings.keyTextColor
                        }
                    }
                }

                Text {
                    id: label

                    anchors.centerIn: parent
                    visible: !logo.visible
                    text: cap.name
                    textFormat: Text.PlainText
                    color: root.settings.keyTextColor
                    font: root.settings.keyFont
                }
            }
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    function toggle() {
        if (reader.running)
            reader.kill()
        else
            reader.run()
    }

    function pressKey(name: string) {
        let found = false
        for (let i = 0; i < keys.count; i++) {
            const key = keys.get(i)
            if (key.name === name && !key.leaving) {
                keys.setProperty(i, "down", true)
                found = true
            }
        }
        if (!found) {
            for (let i = 0; i < keys.count; i++) {
                if (!keys.get(i).down)
                    keys.setProperty(i, "leaving", true)
            }
            keys.append({ name: name, down: true, leaving: false })
        }
        overlay.show()
        showing.restart()
    }

    function releaseKey(name: string) {
        for (let i = 0; i < keys.count; i++) {
            if (keys.get(i).name === name)
                keys.setProperty(i, "down", false)
        }
    }

    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: tooltip.text
    Accessible.onPressAction: toggle()
    Keys.onReturnPressed: toggle()
    Keys.onSpacePressed: toggle()

    Component.onCompleted: {
        if (settings.startOn)
            reader.run()
    }
    Component.onDestruction: overlay.hide()

    Process {
        id: reader

        command: ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
            decodeURIComponent(Qt.resolvedUrl("keys.ps1").toString().replace("file:///", ""))]
        format: "lines"
        onReceived: line => {
            if (line[0] === "+")
                root.pressKey(line.slice(1))
            else
                root.releaseKey(line.slice(1))
        }
        onFailed: error => {
            if (error !== "Stopped")
                Notifier.toast("Show Keys", error)
        }
    }

    // The keys on the screen, in the order you pressed them
    ListModel {
        id: keys
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.toggle()
    }

    Text {
        id: icon

        anchors.centerIn: parent
        text: root.settings.icon
        textFormat: Text.PlainText
        color: reader.running ? root.settings.activeIconColor : root.settings.iconColor
        font.family: root.settings.iconFont.family
        font.weight: root.settings.iconFont.weight
        font.variableAxes: root.settings.iconFont.variableAxes
        font.pixelSize: root.settings.iconSize
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggle()
    }

    ToolTip {
        id: tooltip

        popupType: Popup.Window
        visible: root.settings.tooltip && area.containsMouse
        delay: 400
        text: reader.running ? qsTr("Show keys: on") : qsTr("Show keys: off")
        // Away from the bar's edge
        x: root.bar.edge === "left" ? root.width + root.theme.popup.gap
            : root.bar.edge === "right" ? -implicitWidth - root.theme.popup.gap : (root.width - implicitWidth) / 2
        y: root.bar.vertical ? (root.height - implicitHeight) / 2
            : root.bar.edge === "bottom" ? -implicitHeight - root.theme.popup.gap : root.height + root.theme.popup.gap
    }

    PopupWindow {
        id: overlay

        readonly property int shadowRoom: 40

        // As wide as the screen, so it never resizes; clicks go through it
        x: root.Screen.virtualX
        y: root.Screen.virtualY + root.Screen.height - height + shadowRoom - root.settings.bottomMargin
        width: root.Screen.width
        height: 74 + 2 * shadowRoom
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus

        Item {
            id: panel

            anchors.centerIn: parent
            anchors.verticalCenterOffset: 12 * (1 - opacity)
            width: row.width + 14
            height: 74
            opacity: 0

            RectangularShadow {
                anchors.fill: parent
                radius: 22
                blur: 32
                offset.y: 8
                color: Qt.alpha("#000000", root.theme.dark ? 0.26 : 0.14)
            }

            Rectangle {
                anchors.fill: parent
                radius: 22
                color: root.settings.panelColor
                border.color: root.settings.panelBorderColor
            }

            Row {
                id: row

                anchors.horizontalCenter: parent.horizontalCenter
                y: 12

                Repeater {
                    model: keys

                    Keycap {}
                }
            }
        }

        SequentialAnimation {
            id: showing

            onFinished: {
                overlay.hide()
                keys.clear()
            }

            NumberAnimation { target: panel; property: "opacity"; to: 1; duration: root.settings.moveDuration; easing.type: Easing.OutCubic }
            PauseAnimation { duration: root.settings.duration }
            NumberAnimation { target: panel; property: "opacity"; to: 0; duration: root.settings.moveDuration; easing.type: Easing.InCubic }
        }
    }
}
