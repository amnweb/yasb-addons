pragma ComponentBehavior: Bound

import "../_optical/PrismStrings.js" as Strings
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
        property color textColor: theme.colors.text
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The dot on the bar while there are notifications
        property color badgeColor: theme.colors.critical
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
        popupTitleFont.pixelSize: 20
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
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: notifications.theme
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
        if (seconds < 60) return Strings.tr("Now")
        if (seconds < 3600) return Strings.tr("%1 min ago").arg(Math.floor(seconds / 60))
        if (seconds < 86400) return Strings.tr("%1 h ago").arg(Math.floor(seconds / 3600))
        return Strings.tr("%1 d ago").arg(Math.floor(seconds / 86400))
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
    Accessible.name: Strings.tr("Notifications, %1").arg(center.notifications.length)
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

    component IconButton: Glass.GlassAction { systemReducedMotion: notifications.reducedMotion; 
        id: button
        property string glyph
        property int iconSize: 14
        property font iconFont: notifications.settings.popupIconFont
        property string tip
        opticalKind: "notifications-icon"
        opticalCornerRadius: Math.min(8,height/2,width/2)
        quiet: true
        padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
        implicitWidth: Math.max(32,iconSize + 12)
        implicitHeight: Math.max(32,iconSize + 12)
        opacity: enabled ? 1 : 0.4
        selectedFill: notifications.settings.popupSelectedColor
        ToolTip.visible: hovered && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip
        contentItem: Text {
            text: button.glyph
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: notifications.settings.popupTextColor
            opacity: button.checked || button.hovered ? 1 : 0.65
            font.family: button.iconFont.family
            font.weight: button.iconFont.weight
            font.variableAxes: button.iconFont.variableAxes
            font.pixelSize: button.iconSize
        }
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        readonly property real listHeight: notifications.groups.length > 0
            ? Math.min(column.implicitHeight, Math.max(0, Math.min(notifications.settings.popupHeight,
                Math.min(notifications.Screen.height, notifications.Screen.desktopAvailableHeight) - notifications.bar.height - notifications.settings.popupGap - 10)
                - header.implicitHeight - footer.implicitHeight - 38)) : 120
        title: Strings.tr("Notifications")
        width: notifications.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: notifications
        font: notifications.settings.popupFont
        theme: notifications.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: notifications.reducedMotion ? 0 : notifications.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: notifications.reducedMotion ? 0 : notifications.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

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
                    Layout.rightMargin: 16
                    Layout.topMargin: 12
                    Layout.bottomMargin: 8
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: Strings.tr("Notifications")
                        color: notifications.settings.popupTextColor
                        font: notifications.settings.popupTitleFont
                    }
                    IconButton {
                        visible: center.doNotDisturbAvailable
                        glyph: notifications.settings.popupIcons.doNotDisturb
                        checked: center.doNotDisturb
                        tip: center.doNotDisturb ? Strings.tr("Do not disturb is on") : Strings.tr("Do not disturb")
                        onClicked: center.setDoNotDisturb(!center.doNotDisturb)
                        Accessible.name: center.doNotDisturb ? Strings.tr("Turn off do not disturb") : Strings.tr("Turn on do not disturb")
                    }
                    IconButton {
                        glyph: notifications.settings.popupIcons.clearAll
                        enabled: center.notifications.length > 0
                        tip: Strings.tr("Clear all")
                        onClicked: center.clearAll()
                        Accessible.name: Strings.tr("Clear all")
                    }
                }
                // The header's bottom line
                Rectangle {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                    implicitHeight: 1
                    color: notifications.settings.popupDividerColor
                }

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.preferredHeight: popup.listHeight

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        spacing: 10
                        visible: notifications.groups.length === 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: notifications.settings.popupIcons.empty
                            color: notifications.settings.popupSecondaryTextColor
                            font.family: notifications.settings.popupIconFont.family
                            font.weight: notifications.settings.popupIconFont.weight
                            font.variableAxes: notifications.settings.popupIconFont.variableAxes
                            font.pixelSize: notifications.settings.emptyIconSize
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: center.allowed ? Strings.tr("No new notifications")
                                : Strings.tr("Notification access is turned off in Windows privacy settings")
                            color: notifications.settings.popupSecondaryTextColor
                            font: notifications.settings.popupFont
                        }
                    }

                    Flickable {
                        id: list
                        anchors.fill: parent
                        visible: notifications.groups.length > 0
                        contentHeight: column.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar {}

                        Column {
                            id: column
                            width: list.width
                            spacing: 14

                            Repeater {
                                model: notifications.groups
                                delegate: Column {
                                    id: group
                                    required property var modelData
                                    width: column.width
                                    spacing: 6

                                    RowLayout {
                                        width: parent.width
                                        spacing: 8
                                        Image {
                                            Layout.leftMargin: 4
                                            Layout.preferredWidth: 16
                                            Layout.preferredHeight: 16
                                            visible: group.modelData.icon !== ""
                                            source: group.modelData.icon
                                            sourceSize: Qt.size(16, 16)
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: group.modelData.appName
                                            textFormat: Text.PlainText
                                            color: notifications.settings.popupSecondaryTextColor
                                            font: notifications.settings.appNameFont
                                            elide: Text.ElideRight
                                        }
                                        IconButton {
                                            visible: group.modelData.appId !== ""
                                            glyph: notifications.settings.popupIcons.dismiss
                                            iconSize: 10
                                            tip: Strings.tr("Clear %1").arg(group.modelData.appName)
                                            onClicked: center.clearApp(group.modelData.appId)
                                            Accessible.name: Strings.tr("Clear %1").arg(group.modelData.appName)
                                        }
                                    }

                                    Repeater {
                                        model: group.modelData.items
                                        delegate: Rectangle {
                                            id: card
                                            property bool opticalHover: true
                                            property real opticalCornerRadius: radius
                                            property string opticalKind: "notification-card"
                                            required property var modelData
                                            width: group.width
                                            height: body.implicitHeight + 24
                                            radius: 8
                                            color: notifications.settings.popupCardColor
                                            border.width: card.activeFocus ? 2 : 1
                                            border.color: card.activeFocus ? notifications.settings.popupTextColor : notifications.settings.popupCardBorderColor
                                            activeFocusOnTab: true
                                            Keys.onReturnPressed: if(card.activeFocus) { center.activate(card.modelData.id); popup.close() }
                                            Keys.onSpacePressed: if(card.activeFocus) { center.activate(card.modelData.id); popup.close() }
                                            Accessible.role: Accessible.Button
                                            Accessible.name: `${modelData.title}. ${modelData.body}`
                                            Accessible.onPressAction: {
                                                center.activate(modelData.id)
                                                popup.close()
                                            }

                                            HoverHandler {
                                                id: hover
                                            }
                                            MouseArea {
                                                property Item opticalOwner: card
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    center.activate(card.modelData.id)
                                                    popup.close()
                                                }
                                            }

                                            ColumnLayout {
                                                id: body
                                                x: 12
                                                y: 12
                                                width: parent.width - 24
                                                spacing: 8

                                                Image {
                                                    Layout.fillWidth: true
                                                    Layout.preferredHeight: Math.round(width / 2)
                                                    visible: card.modelData.hero !== ""
                                                    source: card.modelData.hero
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
                                                        visible: card.modelData.logo !== ""
                                                        Image {
                                                            id: logo
                                                            anchors.fill: parent
                                                            visible: !card.modelData.logoCircle
                                                            source: card.modelData.logo
                                                            sourceSize: Qt.size(72, 72)
                                                            fillMode: Image.PreserveAspectCrop
                                                            asynchronous: true
                                                        }
                                                        MultiEffect {
                                                            anchors.fill: parent
                                                            visible: card.modelData.logoCircle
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
                                                                text: card.modelData.title
                                                                textFormat: Text.PlainText
                                                                color: notifications.settings.popupTextColor
                                                                font: notifications.settings.notificationTitleFont
                                                                elide: Text.ElideRight
                                                            }
                                                            Item {
                                                                Layout.preferredWidth: Math.max(32,ageLabel.implicitWidth)
                                                                Layout.preferredHeight: 32
                                                                Text {
                                                                    id: ageLabel
                                                                    anchors.right: parent.right
                                                                    anchors.verticalCenter: parent.verticalCenter
                                                                    visible: !dismissButton.visible
                                                                    text: notifications.age(card.modelData.time)
                                                                    color: notifications.settings.popupSecondaryTextColor
                                                                    font: notifications.settings.timeFont
                                                                }
                                                                IconButton {
                                                                    id: dismissButton
                                                                    anchors.right: parent.right
                                                                    anchors.verticalCenter: parent.verticalCenter
                                                                    implicitWidth: 32
                                                                    implicitHeight: 32
                                                                    visible: hover.hovered || card.activeFocus || dismissButton.activeFocus
                                                                    glyph: notifications.settings.popupIcons.dismiss
                                                                    iconSize: 10
                                                                    onClicked: center.dismiss(card.modelData.id)
                                                                    Accessible.name: Strings.tr("Dismiss")
                                                                }
                                                            }
                                                        }
                                                        Text {
                                                            Layout.fillWidth: true
                                                            visible: text !== ""
                                                            text: card.modelData.body
                                                            textFormat: Text.PlainText
                                                            color: notifications.settings.popupSecondaryTextColor
                                                            font: notifications.settings.popupSmallFont
                                                            wrapMode: Text.Wrap
                                                            maximumLineCount: 4
                                                            elide: Text.ElideRight
                                                        }
                                                        Text {
                                                            Layout.fillWidth: true
                                                            visible: text !== ""
                                                            text: card.modelData.attribution
                                                            textFormat: Text.PlainText
                                                            color: notifications.settings.popupSecondaryTextColor
                                                            font: notifications.settings.attributionFont
                                                            elide: Text.ElideRight
                                                        }
                                                    }
                                                }

                                                Image {
                                                    Layout.fillWidth: true
                                                    Layout.preferredHeight: Math.min(160, implicitHeight * width / Math.max(1, implicitWidth))
                                                    visible: card.modelData.image !== ""
                                                    source: card.modelData.image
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
                }

                Rectangle {
                    id: footer
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.leftMargin: 1
                    Layout.rightMargin: 1
                    Layout.bottomMargin: 1
                    implicitHeight: 40
                    property bool opticalHover: true
                    property string opticalKind: "notifications-footer"
                    property bool opticalBottomOnly: true
                    property real opticalCornerRadius: bottomLeftRadius
                    bottomLeftRadius: notifications.settings.popupRadius - 1
                    bottomRightRadius: notifications.settings.popupRadius - 1
                    color: notifications.settings.popupSecondaryBackgroundColor
                    Accessible.role: Accessible.Button
                    Accessible.name: Strings.tr("Open Notification Center")
                    Accessible.onPressAction: {
                        center.openNotificationCenter()
                        popup.close()
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: notifications.settings.popupDividerColor
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 15
                        anchors.verticalCenter: parent.verticalCenter
                        text: Strings.tr("Open Notification Center")
                        color: footerArea.containsMouse ? notifications.settings.popupTextColor : notifications.settings.popupSecondaryTextColor
                        font: notifications.settings.popupSmallFont
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: notifications.settings.popupIcons.open
                        color: notifications.settings.popupTextColor
                        opacity: footerArea.containsMouse ? 1 : 0.75
                        font.family: notifications.settings.popupIconFont.family
                        font.weight: notifications.settings.popupIconFont.weight
                        font.variableAxes: notifications.settings.popupIconFont.variableAxes
                        font.pixelSize: notifications.settings.footerIconSize
                    }

                    MouseArea {
                        id: footerArea
                        property Item opticalOwner: parent
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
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
