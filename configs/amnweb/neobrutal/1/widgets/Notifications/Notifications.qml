pragma ComponentBehavior: Bound

// A copy of YASB's Notifications widget with a neo-brutalist popup. Delete this folder to get YASB's own back.

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../BrutKit"

Item {
    id: notifications

    component PopupIcons: QtObject {
        property string doNotDisturb
        property string clearAll
        property string dismiss
        property string empty
        property string open
    }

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
        property color textColor: theme.colors.textOnAccent
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The dot on the bar while there are notifications
        property color badgeColor: theme.colors.textOnAccent
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        readonly property PopupIcons popupIcons: PopupIcons {
            doNotDisturb: "\ue7ed"
            clearAll: "\ue74d"
            // The X on each app's group and on each notification
            dismiss: "\ue711"
            empty: "\uea8f"
            open: "\ue76c"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // The glyph when there are no notifications, and the arrow of the settings link
        property int emptyIconSize: 28
        property int footerIconSize: 10
        // Each app's name over its notifications; each notification's title, age and attribution
        property font appNameFont
        appNameFont.family: theme.popup.font.family
        appNameFont.pixelSize: 12
        appNameFont.weight: 600
        property font notificationTitleFont
        notificationTitleFont.family: theme.popup.font.family
        notificationTitleFont.pixelSize: 13
        notificationTitleFont.weight: 600
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 11
        property font attributionFont
        attributionFont.family: theme.popup.font.family
        attributionFont.pixelSize: 11
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTextColor: theme.colors.text
        property color popupSecondaryBackgroundColor: theme.colors.backgroundSecondary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupSelectedColor: theme.colors.selected
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: notifications.theme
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
                group = { appId: item.appId, appName: item.appName, icon: item.icon, items: [] }
                byApp.set(key, group)
                groups.push(group)
            }
            group.items.push(item)
        }
        return groups
    }

    function age(time: real): string {
        const seconds = Math.max(0, (now - time) / 1000)
        if (seconds < 60) return "now"
        if (seconds < 3600) return `${Math.floor(seconds / 60)}m`
        if (seconds < 86400) return `${Math.floor(seconds / 3600)}h`
        return `${Math.floor(seconds / 86400)}d`
    }

    function placePopup() {
        popup.place(notifications, edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            now = Date.now()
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
    Accessible.name: `Notifications, ${center.notifications.length}`
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    NotificationCenter { id: center }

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

        Text {
            anchors.centerIn: parent
            text: center.doNotDisturb ? notifications.settings.doNotDisturbIcon : notifications.settings.icon
            color: notifications.settings.textColor
            font.family: notifications.settings.iconFont.family
            font.weight: notifications.settings.iconFont.weight
            font.variableAxes: notifications.settings.iconFont.variableAxes
            font.pixelSize: notifications.settings.iconSize
        }

        Rectangle {
            objectName: "dot"
            x: parent.width - 6
            y: -1
            width: 6
            height: 6
            radius: 3
            visible: center.notifications.length > 0
            color: notifications.settings.badgeColor
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                notifications.togglePopup()
            else
                center.openNotificationCenter()
        }
    }

    component IconButton: Item {
        id: button

        property string glyph
        property int iconSize: 14
        property bool checked: false
        property string tip

        signal clicked

        implicitWidth: iconSize + 12
        implicitHeight: iconSize + 12
        opacity: enabled ? 1 : 0.4
        Accessible.role: Accessible.Button
        Accessible.onPressAction: button.clicked()
        ToolTip.visible: area.containsMouse && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: area.containsMouse ? notifications.settings.popupHoverColor : button.checked ? notifications.settings.popupSelectedColor : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: notifications.settings.popupTextColor
            opacity: button.checked || area.containsMouse ? 1 : 0.6
            font.family: notifications.settings.popupIconFont.family
            font.weight: notifications.settings.popupIconFont.weight
            font.variableAxes: notifications.settings.popupIconFont.variableAxes
            font.pixelSize: button.iconSize
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }

    readonly property Look look: Look {
        theme: notifications.theme
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        title: "Notifications"
        width: notifications.settings.popupWidth + notifications.look.shadow
        height: cards.implicitHeight + notifications.look.shadow
        anchor: notifications
        font: notifications.settings.popupFont
        theme: notifications.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: notifications.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: notifications.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

        Item {
            id: surface

            anchors.fill: parent
            opacity: popup.reveal
            transform: Translate { y: (1 - popup.reveal) * -10 }

            Column {
                id: cards

                width: notifications.settings.popupWidth
                spacing: 14

                Card {
                    look: notifications.look
                    width: parent.width
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 32

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Notifications"
                                font: notifications.look.titleFont
                                color: notifications.look.text
                            }

                            Tag {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: center.notifications.length > 0
                                look: notifications.look
                                fill: notifications.look.coral
                                label: center.notifications.length
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            spacing: 10

                            Raised {
                                visible: center.doNotDisturbAvailable
                                look: notifications.look
                                glyph: notifications.settings.popupIcons.doNotDisturb
                                fill: center.doNotDisturb ? notifications.look.purple : notifications.look.face
                                Accessible.name: center.doNotDisturb ? "Turn off do not disturb" : "Turn on do not disturb"
                                onClicked: center.setDoNotDisturb(!center.doNotDisturb)
                            }

                            Raised {
                                look: notifications.look
                                glyph: notifications.settings.popupIcons.clearAll
                                enabled: center.notifications.length > 0
                                Accessible.name: "Clear all"
                                onClicked: center.clearAll()
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width - 3
                        height: 112
                        visible: notifications.groups.length === 0
                        radius: 10
                        color: notifications.look.inset
                        border.width: 2
                        border.color: notifications.look.ink

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 32
                            spacing: 10

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: notifications.settings.popupIcons.empty
                                color: notifications.look.text
                                font.family: notifications.look.iconFont.family
                                font.pixelSize: notifications.settings.emptyIconSize
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                text: center.allowed ? "No new notifications"
                                    : "Notification access is turned off in Windows privacy settings"
                                color: notifications.look.secondary
                                font: notifications.look.smallFont
                            }
                        }
                    }

                    Flickable {
                        id: list

                        width: parent.width
                        height: Math.min(column.implicitHeight, notifications.settings.popupHeight - 150)
                        visible: notifications.groups.length > 0
                        contentHeight: column.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar {}

                        Column {
                            id: column

                            width: list.width - 4
                            spacing: 14
                            bottomPadding: 4

                            Repeater {
                                model: notifications.groups

                                delegate: Column {
                                    id: group

                                    required property var modelData

                                    width: column.width
                                    spacing: 9

                                    Item {
                                        width: parent.width - 3
                                        height: 26

                                        Row {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width - 36
                                            spacing: 8

                                            Image {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 16
                                                height: 16
                                                visible: group.modelData.icon !== ""
                                                source: group.modelData.icon
                                                sourceSize: Qt.size(16, 16)
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width - 24
                                                text: group.modelData.appName
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                font: notifications.look.strongFont
                                                color: notifications.look.text
                                            }
                                        }

                                        Raised {
                                            anchors.right: parent.right
                                            visible: group.modelData.appId !== ""
                                            look: notifications.look
                                            implicitWidth: 24
                                            implicitHeight: 24
                                            glyph: notifications.settings.popupIcons.dismiss
                                            glyphSize: 9
                                            Accessible.name: `Clear ${group.modelData.appName}`
                                            onClicked: center.clearApp(group.modelData.appId)
                                        }
                                    }

                                    Repeater {
                                        model: group.modelData.items

                                        delegate: Item {
                                            id: note

                                            required property var modelData

                                            width: group.width - 3
                                            height: body.implicitHeight + 22
                                            Accessible.role: Accessible.Button
                                            Accessible.name: `${modelData.title}. ${modelData.body}`
                                            Accessible.onPressAction: {
                                                center.activate(modelData.id)
                                                popup.close()
                                            }

                                            HoverHandler {
                                                id: hover
                                            }

                                            Rectangle {
                                                x: 3
                                                y: 3
                                                width: parent.width
                                                height: parent.height
                                                radius: 10
                                                color: notifications.look.ink
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 10
                                                color: hover.hovered ? notifications.look.highlight : notifications.look.face
                                                border.width: 2
                                                border.color: notifications.look.ink
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    center.activate(note.modelData.id)
                                                    popup.close()
                                                }
                                            }

                                            ColumnLayout {
                                                id: body

                                                x: 11
                                                y: 11
                                                width: parent.width - 22
                                                spacing: 8

                                                Image {
                                                    Layout.fillWidth: true
                                                    Layout.preferredHeight: Math.round(width / 2)
                                                    visible: note.modelData.hero !== ""
                                                    source: note.modelData.hero
                                                    sourceSize.width: width * 2
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true
                                                    clip: true
                                                }

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 10

                                                    Item {
                                                        Layout.preferredWidth: 36
                                                        Layout.preferredHeight: 36
                                                        Layout.alignment: Qt.AlignTop
                                                        visible: note.modelData.logo !== ""

                                                        Image {
                                                            id: logo

                                                            anchors.fill: parent
                                                            visible: !note.modelData.logoCircle
                                                            source: note.modelData.logo
                                                            sourceSize: Qt.size(72, 72)
                                                            fillMode: Image.PreserveAspectCrop
                                                            asynchronous: true
                                                        }

                                                        MultiEffect {
                                                            anchors.fill: parent
                                                            visible: note.modelData.logoCircle
                                                            source: logo
                                                            maskEnabled: true
                                                            maskSource: circle
                                                        }

                                                        Rectangle {
                                                            id: circle

                                                            anchors.fill: parent
                                                            radius: width / 2
                                                            visible: false
                                                            layer.enabled: true
                                                        }
                                                    }

                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 2

                                                        RowLayout {
                                                            Layout.fillWidth: true
                                                            spacing: 6

                                                            Text {
                                                                Layout.fillWidth: true
                                                                text: note.modelData.title
                                                                textFormat: Text.PlainText
                                                                elide: Text.ElideRight
                                                                font: notifications.look.strongFont
                                                                color: notifications.look.text
                                                            }

                                                            Item {
                                                                Layout.preferredWidth: 30
                                                                Layout.preferredHeight: 22

                                                                Text {
                                                                    anchors.right: parent.right
                                                                    anchors.verticalCenter: parent.verticalCenter
                                                                    visible: !hover.hovered
                                                                    text: notifications.age(note.modelData.time)
                                                                    font: notifications.look.smallFont
                                                                    color: notifications.look.secondary
                                                                }

                                                                Raised {
                                                                    anchors.right: parent.right
                                                                    anchors.rightMargin: 3
                                                                    visible: hover.hovered
                                                                    look: notifications.look
                                                                    implicitWidth: 22
                                                                    implicitHeight: 22
                                                                    fill: notifications.look.coral
                                                                    glyph: notifications.settings.popupIcons.dismiss
                                                                    glyphSize: 9
                                                                    Accessible.name: "Dismiss"
                                                                    onClicked: center.dismiss(note.modelData.id)
                                                                }
                                                            }
                                                        }

                                                        Text {
                                                            Layout.fillWidth: true
                                                            visible: text !== ""
                                                            text: note.modelData.body
                                                            textFormat: Text.PlainText
                                                            wrapMode: Text.Wrap
                                                            maximumLineCount: 4
                                                            elide: Text.ElideRight
                                                            font: notifications.look.smallFont
                                                            color: notifications.look.secondary
                                                        }

                                                        Text {
                                                            Layout.fillWidth: true
                                                            visible: text !== ""
                                                            text: note.modelData.attribution
                                                            textFormat: Text.PlainText
                                                            elide: Text.ElideRight
                                                            font: notifications.look.smallFont
                                                            color: notifications.look.tertiary
                                                        }
                                                    }
                                                }

                                                Image {
                                                    Layout.fillWidth: true
                                                    Layout.preferredHeight: Math.min(160, implicitHeight * width / Math.max(1, implicitWidth))
                                                    visible: note.modelData.image !== ""
                                                    source: note.modelData.image
                                                    sourceSize.width: width * 2
                                                    fillMode: Image.PreserveAspectFit
                                                    horizontalAlignment: Image.AlignLeft
                                                    asynchronous: true
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Raised {
                        look: notifications.look
                        width: parent.width - 3
                        label: "Notification Center"
                        glyph: notifications.settings.popupIcons.open
                        onClicked: {
                            center.openNotificationCenter()
                            popup.close()
                        }
                    }
                }
            }
        }
    }
}
