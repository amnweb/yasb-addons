pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "." as Local
import "../../themes/ColorSchemes"

Item {
    id: bluetooth

    component PopupIcons: QtObject {
        property var devices
        property list<string> battery
    }

    component Settings: QtObject {
        required property Theme theme

        // Label placeholders: {device_name} and {device_count}; empty shows only the icon
        property string label: ""
        property string alternateLabel: "{device_name}"
        property string noDeviceLabel: ColorSchemes.translate("bluetooth.noDeviceConnected")
        property string deviceSeparator: ", "
        // Longest label in characters, 0 for no limit
        property int maxLength: 0
        // Names to show instead of the devices' own, such as ({ "WH-1000XM4": "Headphones" })
        property var deviceAliases: ({})
        // The connected devices when the pointer rests on the widget
        property bool tooltip: true
        property int iconSize: theme.bar.iconFont.pixelSize
        property string offIcon: "\ue1a9"
        property string onIcon: "\ue1a7"
        property string connectedIcon: "\ue1a8"
        property int popupWidth: 364
        // Popup alignment relative to the widget on a horizontal bar: left, right or center
        property string popupAlignment: "center"
        // Scroll the device list when it exceeds this height
        property int maxListHeight: 320
        property color errorColor: theme.colors.critical
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property color accentColor: theme.colors.accent
        // The bar icon while Bluetooth is off, on, and connected to a device
        property color offColor: textColor
        property color onColor: textColor
        property color connectedColor: accentColor
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property real popupRadius: 26
        property real popupGap: theme.popup.gap
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupHoverColor: theme.colors.controlHover
        property color popupCardColor: theme.colors.card
        property color popupConnectedColor: theme.colors.success
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 22
        popupTitleFont.weight: Font.DemiBold
        readonly property PopupIcons popupIcons: PopupIcons {
            devices: Local.BluetoothState.deviceIcons
            battery: Local.BluetoothState.batteryIcons
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // Each device's icon, its battery glyph, and the glyph that looks for devices
        property int deviceIconSize: 20
        property int batteryIconSize: 16
    }

    required property BarBase bar
    readonly property BluetoothMonitor monitor: Local.BluetoothState.monitor
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: bluetooth.theme
        label: ""
        alternateLabel: "{device_name}"
        noDeviceLabel: ColorSchemes.translate("bluetooth.noDeviceConnected")
        deviceSeparator: ", "
        maxLength: 0
        iconSize: 18
        popupAlignment: "center"
        textColor: theme.colors.accent
        connectedColor: theme.colors.accent
    }

    readonly property bool configuredLabel: bar.widgetText.Bluetooth
    property bool showAlternate: configuredLabel
    onConfiguredLabelChanged: showAlternate = configuredLabel

    readonly property string edge: bar.edge

    // Whether Bluetooth is on, and the names of the connected devices
    readonly property bool radioOn: monitor.radioOn
    readonly property list<string> names: monitor.connected.map(name => bluetooth.settings.deviceAliases[name.trim()] ?? name)
    readonly property color iconColor: !radioOn ? settings.offColor
        : names.length > 0 ? settings.connectedColor : settings.onColor
    readonly property string text: format(showAlternate ? settings.alternateLabel : settings.label)

    function format(template: string): string {
        if (template === "")
            return ""
        const values = {
            device_name: names.length > 0 ? names.join(settings.deviceSeparator) : settings.noDeviceLabel,
            device_count: String(names.length)
        }
        const text = template.replace(/\{(\w+)\}/g, (match, key) => values[key] ?? match)
        return settings.maxLength > 0 && text.length > settings.maxLength ? text.slice(0, settings.maxLength) + "..." : text
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        popup.place(bluetooth, edge, settings.popupGap, bar.vertical ? "center" : settings.popupAlignment)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        placePopup()
        popup.open()
    }

    function openSettings() {
        Qt.openUrlExternally("ms-settings:bluetooth")
        popup.close()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight + sideLabel.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: !monitor.radioOn ? ColorSchemes.translate("bluetooth.bluetoothOff")
        : names.length > 0 ? ColorSchemes.translate("bluetooth.bluetoothConnectedTo").arg(names.join(", ")) : ColorSchemes.translate("bluetooth.bluetoothOn")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: {
        Local.BluetoothState.watch(bluetooth, false)
        popup.hide()
    }

    Connections {
        target: bluetooth.Window.window

        function onVisibleChanged() {
            if (!bluetooth.Window.window?.visible)
                popup.hide()
        }

        function onXChanged() {
            if (popup.visible)
                bluetooth.placePopup()
        }

        function onYChanged() {
            if (popup.visible)
                bluetooth.placePopup()
        }
    }

    // Keep the popup anchored when its height changes
    Connections {
        target: popup

        function onHeightChanged() {
            if (popup.visible)
                bluetooth.placePopup()
        }
    }

    component Glyph: Text {
        id: glyph

        property font iconFont: bluetooth.settings.iconFont

        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: glyph.iconFont.family
        font.weight: glyph.iconFont.weight
        font.variableAxes: glyph.iconFont.variableAxes
    }

    component SectionTitle: Text {
        leftPadding: 4
        topPadding: 8
        bottomPadding: 3
        textFormat: Text.PlainText
        color: bluetooth.settings.popupSecondaryTextColor
        font: bluetooth.settings.popupSmallFont
    }

    component PillButton: Button {
        id: pill

        property bool prominent: false

        font: bluetooth.settings.popupFont
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0
        implicitHeight: 34
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        opacity: enabled ? 1 : 0.48

        contentItem: Text {
            text: pill.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: pill.font
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: pill.prominent ? bluetooth.theme.colors.textOnAccent : bluetooth.settings.popupTextColor
        }

        background: Rectangle {
            radius: height / 2
            color: pill.prominent ? bluetooth.settings.accentColor
                : pill.hovered || pill.down ? bluetooth.settings.popupHoverColor : bluetooth.settings.popupCardColor
            border.width: pill.visualFocus ? 1 : 0
            border.color: pill.prominent ? bluetooth.theme.colors.textOnAccent : bluetooth.settings.accentColor

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                visible: pill.prominent && (pill.hovered || pill.down)
                color: Qt.alpha(bluetooth.theme.colors.textOnAccent, pill.down ? 0.16 : 0.09)
            }
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component DeviceRow: Rectangle {
        id: device

        required property string address
        required property string name
        required property string kind
        required property bool connected
        required property bool known
        required property int battery
        required property var profiles
        required property bool canConnect

        readonly property bool working: bluetooth.monitor.pending === address
        readonly property string displayName: bluetooth.settings.deviceAliases[name.trim()] ?? name
        readonly property string statusText: Local.BluetoothState.deviceStatus(address, connected, known, profiles)
        // Pairing and devices YASB cannot connect are left to Windows Settings
        readonly property bool inSettings: !known || !canConnect
        readonly property string action: ColorSchemes.translate("bluetooth."
            + Local.BluetoothState.actionKey(connected, known, canConnect))

        function act() {
            Local.BluetoothState.activateDevice(address, connected, known, canConnect, bluetooth.openSettings)
        }

        width: parent?.width ?? 0
        height: 56
        radius: 15
        color: connected ? Qt.tint(bluetooth.settings.popupCardColor,
            Qt.alpha(bluetooth.settings.popupConnectedColor, 0.09)) : bluetooth.settings.popupHoverColor
        Accessible.role: Accessible.ListItem
        Accessible.name: battery >= 0 ? `${displayName}, ${statusText}, ${battery}%` : `${displayName}, ${statusText}`

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 9
            anchors.rightMargin: 8
            spacing: 8

            Rectangle {
                implicitWidth: 34
                implicitHeight: 34
                radius: 12
                color: device.connected ? Qt.alpha(bluetooth.settings.popupConnectedColor, 0.17)
                    : bluetooth.settings.popupCardColor

                Glyph {
                    anchors.fill: parent
                    text: bluetooth.settings.popupIcons.devices[device.kind] ?? bluetooth.settings.popupIcons.devices.generic
                    color: device.connected ? bluetooth.settings.popupConnectedColor : bluetooth.settings.popupTextColor
                    iconFont: bluetooth.settings.popupIconFont
                    font.pixelSize: bluetooth.settings.deviceIconSize
                }
            }

            Column {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2

                Text {
                    id: deviceLabel
                    width: parent.width
                    text: device.displayName
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: bluetooth.settings.popupTextColor
                    font: bluetooth.settings.popupFont
                }

                Text {
                    id: deviceStatus
                    width: parent.width
                    text: device.statusText
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: device.connected && !device.working ? bluetooth.settings.popupConnectedColor
                        : bluetooth.settings.popupSecondaryTextColor
                    font: bluetooth.settings.popupSmallFont
                }

                HoverHandler { id: labelHover }
                ToolTip {
                    popupType: Popup.Window
                    visible: labelHover.hovered && !actionsMenu.visible && (deviceLabel.truncated || deviceStatus.truncated)
                    delay: 500
                    text: `${device.displayName}\n${device.statusText}`
                }
            }

            RowLayout {
                visible: device.battery >= 0
                spacing: 3

                Glyph {
                    text: Local.BluetoothState.batteryIcon(device.battery, bluetooth.settings.popupIcons.battery)
                    color: bluetooth.settings.popupConnectedColor
                    iconFont: bluetooth.settings.popupIconFont
                    font.pixelSize: bluetooth.settings.batteryIconSize
                }

                Text {
                    objectName: "battery"
                    text: ColorSchemes.translate("format.percent").arg(device.battery)
                    color: bluetooth.settings.popupSecondaryTextColor
                    font: bluetooth.settings.popupSmallFont
                }
            }

            Button {
                id: more
                objectName: "deviceActions"
                implicitWidth: 32
                implicitHeight: 32
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
                enabled: !device.working && (device.inSettings || !Local.BluetoothState.working)
                Accessible.name: ColorSchemes.translate("common.actionsFor").arg(device.displayName)
                Accessible.expanded: actionsMenu.visible && actionsMenu.targetDevice === device
                onClicked: popup.showActions(device, more)

                background: Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: more.hovered || more.Accessible.expanded ? bluetooth.settings.popupColor : "transparent"
                    border.width: more.visualFocus ? 1 : 0
                    border.color: bluetooth.settings.accentColor
                }

                contentItem: Glyph {
                    text: "\ue5d3"
                    iconFont: bluetooth.settings.popupIconFont
                    font.pixelSize: 21
                    color: more.enabled ? bluetooth.settings.popupTextColor : bluetooth.settings.popupSecondaryTextColor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }

    Row {
        id: row

        anchors.horizontalCenter: bluetooth.bar.vertical ? parent.horizontalCenter : undefined
        height: parent.height - sideLabel.implicitHeight
        spacing: 6

        Glyph {
            id: bluetoothIcon
            objectName: "icon"
            y: Math.round((parent.height - height) / 2)
            width: bluetooth.settings.iconSize
            height: bluetooth.settings.iconSize
            text: !bluetooth.radioOn ? bluetooth.settings.offIcon : bluetooth.names.length > 0 ? bluetooth.settings.connectedIcon : bluetooth.settings.onIcon
            color: bluetoothHover.color
            font.pixelSize: bluetooth.settings.iconSize

            BarIconHover {
                id: bluetoothHover
                theme: bluetooth.theme
                baseColor: bluetooth.iconColor
                hovered: area.containsMouse
            }
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: !bluetooth.bar.vertical && text !== ""
            text: bluetooth.text
            textFormat: Text.PlainText
            color: bluetoothLabelHover.color
            font: bluetooth.settings.font

            BarIconHover {
                id: bluetoothLabelHover
                theme: bluetooth.theme
                baseColor: bluetooth.settings.textColor
                hovered: area.containsMouse
            }
        }
    }

    SideBarLabel {
        id: sideLabel
        text: bluetooth.bar.vertical && bluetooth.showAlternate ? String(bluetooth.names.length) : ""
        labelFont: bluetooth.settings.font
        ink: bluetoothLabelHover.color
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                bluetooth.togglePopup()
            else
                bluetooth.showAlternate = !bluetooth.showAlternate
        }
    }

    BarInfoToolTip {
        objectName: "tooltip"
        bar: bluetooth.bar
        anchorItem: bluetoothIcon
        hoverRequested: bluetooth.settings.tooltip && area.containsMouse && !area.pressed && !popup.visible
        badgeGlyph: bluetoothIcon.text
        badgeTone: bluetooth.iconColor
        text: ColorSchemes.translate("common.bluetooth")
        detail: !bluetooth.radioOn ? ColorSchemes.translate("common.powerOff")
            : bluetooth.names.length ? bluetooth.names.join(bluetooth.settings.deviceSeparator) : bluetooth.settings.noDeviceLabel
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading
        Component.onCompleted: Qt.callLater(() => (bluetooth.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => bluetooth.togglePopup(),
            () => triggerHover.hovered, () => panelHover.hovered, null))

        property real reveal: 0
        property bool searched: false
        readonly property bool working: Local.BluetoothState.working
        readonly property int connectedCount: bluetooth.names.length

        function showActions(device: DeviceRow, trigger: Item) {
            if (actionsMenu.visible) {
                actionsMenu.close()
                return
            }
            actionsMenu.targetDevice = device
            const start = trigger.mapToItem(surface, 0, 0)
            const x = Math.max(8, start.x + trigger.width - actionsMenu.width)
            const menuHeight = actionsMenu.implicitHeight
            const below = start.y + trigger.height + 4
            const footerTop = settingsButton.mapToItem(surface, 0, 0).y
            const y = below + menuHeight <= footerTop - 4 ? below : Math.max(8, start.y - menuHeight - 4)
            actionsMenu.popup(surface, x, y)
        }

        objectName: "popup"
        title: ColorSchemes.translate("common.bluetooth")
        width: Math.min(bluetooth.settings.popupWidth, bluetooth.Screen.width - 16)
        height: popupContent.implicitHeight + 28
        anchor: bluetooth
        font: bluetooth.settings.popupFont
        theme: bluetooth.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: bluetooth.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: bluetooth.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            Local.BluetoothState.watch(bluetooth, visible)
            if (!visible) {
                reveal = 0
                searched = false
                actionsMenu.close()
                list.contentY = 0
            }
        }

        Connections {
            target: bluetooth.monitor
            function onRadioOnChanged() {
                if (!bluetooth.monitor.radioOn) {
                    popup.searched = false
                    actionsMenu.close()
                }
            }
        }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }

            anchors.fill: parent
            radius: (bluetooth.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? bluetooth.settings.popupRadius
            border.width: (bluetooth.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: bluetooth.theme.popup.border
            color: ColorSchemes.popupSurface(bluetooth.settings.popupColor)
            opacity: popup.reveal
            scale: 0.94 + popup.reveal * 0.06
            transformOrigin: bluetooth.edge === "bottom" ? Item.Bottom : Item.Top

            Menu {
                id: actionsMenu

                property DeviceRow targetDevice: null

                popupType: Popup.Item
                width: 154
                padding: 6
                focus: true
                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                onClosed: targetDevice = null
                onTargetDeviceChanged: { if (!targetDevice && visible) close() }

                background: Rectangle {
                    radius: 16
                    color: bluetooth.settings.popupCardColor
                    border.width: (bluetooth.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: bluetooth.theme.colors.cardBorder
                }

                MenuItem {
                    id: deviceAction
                    objectName: "action"
                    implicitHeight: 34
                    text: actionsMenu.targetDevice?.action ?? ""
                    enabled: actionsMenu.targetDevice !== null
                    onTriggered: actionsMenu.targetDevice?.act()

                    leftPadding: 10
                    rightPadding: 10
                    topPadding: 0
                    bottomPadding: 0
                    contentItem: Text {
                        text: deviceAction.text
                        color: bluetooth.settings.popupTextColor
                        font: bluetooth.settings.popupFont
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 10
                        color: deviceAction.highlighted ? bluetooth.settings.popupHoverColor : "transparent"
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }

            ColumnLayout {
                id: popupContent

                x: 14
                y: 14
                width: parent.width - 28
                spacing: 8

                Text {
                    id: panelHeading
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: ColorSchemes.translate("common.bluetooth")
                    font: bluetooth.settings.popupTitleFont
                    color: bluetooth.settings.popupTextColor
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: radioControls.implicitHeight + 24
                    radius: 21
                    color: bluetooth.monitor.radioOn ? Qt.tint(bluetooth.settings.popupCardColor,
                        Qt.alpha(bluetooth.settings.accentColor, 0.13)) : bluetooth.settings.popupCardColor
                    Behavior on color { ColorAnimation { duration: 160 } }

                    RowLayout {
                        id: radioControls
                        x: 12
                        y: 12
                        width: parent.width - 24
                        spacing: 10

                        Rectangle {
                            implicitWidth: 42
                            implicitHeight: 42
                            radius: 15
                            color: bluetooth.monitor.radioOn ? bluetooth.settings.accentColor : bluetooth.settings.popupHoverColor

                            Glyph {
                                anchors.fill: parent
                                text: bluetooth.settings.popupIcons.devices.generic
                                color: bluetooth.monitor.radioOn ? bluetooth.theme.colors.textOnAccent : bluetooth.settings.popupTextColor
                                iconFont: bluetooth.settings.popupIconFont
                                font.pixelSize: 22
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: bluetooth.monitor.radioOn ? ColorSchemes.translate("common.powerOn") : ColorSchemes.translate("common.powerOff")
                                font: bluetooth.settings.popupFont
                                color: bluetooth.settings.popupTextColor
                            }

                            Text {
                                Layout.fillWidth: true
                                text: Local.BluetoothState.radioDetail(popup.connectedCount)
                                wrapMode: Text.WordWrap
                                font: bluetooth.settings.popupSmallFont
                                color: bluetooth.settings.popupSecondaryTextColor
                            }
                        }

                        Switch {
                            id: power

                            objectName: "power"
                            implicitWidth: 54
                            implicitHeight: 34
                            leftPadding: 0
                            rightPadding: 0
                            topPadding: 0
                            bottomPadding: 0
                            checked: bluetooth.monitor.radioOn
                            enabled: !popup.working
                            Accessible.name: ColorSchemes.translate("common.bluetooth")
                            onToggled: {
                                bluetooth.monitor.setRadio(checked)
                                checked = Qt.binding(() => bluetooth.monitor.radioOn)
                            }

                            indicator: Rectangle {
                                anchors.centerIn: parent
                                width: 52
                                height: 30
                                radius: height / 2
                                opacity: power.enabled ? 1 : 0.63
                                color: power.checked ? bluetooth.settings.accentColor : bluetooth.settings.popupColor
                                border.width: power.visualFocus ? 2 : 1
                                border.color: power.checked ? bluetooth.settings.accentColor : bluetooth.settings.popupHoverColor
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: 4 + power.visualPosition * (parent.width - width - 8)
                                    width: power.checked ? 22 : 18
                                    height: width
                                    radius: width / 2
                                    color: power.checked ? bluetooth.theme.colors.textOnAccent : bluetooth.settings.popupSecondaryTextColor
                                    Behavior on x {
                                        enabled: !power.pressed
                                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                                    }
                                    Behavior on width { NumberAnimation { duration: 150 } }
                                }
                            }

                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }

                LoadingLine {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 2
                    visible: popup.working
                    running: visible && popup.visible
                    color: bluetooth.settings.accentColor
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: bluetooth.monitor.error !== ""
                    implicitHeight: errorLabel.implicitHeight + 18
                    radius: 13
                    color: Qt.alpha(bluetooth.settings.errorColor, 0.12)

                    Text {
                        id: errorLabel
                        objectName: "error"
                        x: 10
                        y: 9
                        width: parent.width - 20
                        text: Local.BluetoothState.errorText
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: bluetooth.settings.errorColor
                        font: bluetooth.settings.popupSmallFont
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: bluetooth.monitor.radioOn
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        text: ColorSchemes.translate("bluetooth.devices")
                        font: bluetooth.settings.popupFont
                        color: bluetooth.settings.popupTextColor
                    }

                    PillButton {
                        objectName: "scan"
                        prominent: true
                        text: popup.searched && bluetooth.monitor.busy ? ColorSchemes.translate("common.searching") : ColorSchemes.translate("bluetooth.search")
                        Accessible.name: ColorSchemes.translate("bluetooth.scanForNearbyDevices")
                        enabled: bluetooth.monitor.radioOn && !popup.working
                        onClicked: {
                            popup.searched = true
                            bluetooth.monitor.scan()
                        }
                    }
                }

                Text {
                    objectName: "placeholder"
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    Layout.bottomMargin: 3
                    visible: bluetooth.monitor.radioOn && bluetooth.monitor.nearby.count === 0 && bluetooth.monitor.error === ""
                        && (!list.visible || popup.searched) && !(popup.searched && bluetooth.monitor.busy)
                    text: bluetooth.monitor.busy ? ColorSchemes.translate("bluetooth.loadingDevices")
                        : popup.searched ? ColorSchemes.translate("bluetooth.noNearbyDevicesFound")
                        : ColorSchemes.translate("bluetooth.selectSearchToFindNearbyDevices")
                    wrapMode: Text.WordWrap
                    color: bluetooth.settings.popupSecondaryTextColor
                    font: bluetooth.settings.popupSmallFont
                }

                Flickable {
                    id: list

                    objectName: "devices"
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, bluetooth.settings.maxListHeight,
                        Math.max(88, bluetooth.Screen.desktopAvailableHeight - 250))
                    visible: bluetooth.monitor.radioOn && bluetooth.monitor.devices.count + bluetooth.monitor.nearby.count > 0
                    clip: true
                    contentHeight: sections.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    onContentYChanged: actionsMenu.close()
                    ScrollBar.vertical: ScrollBar {}

                    Column {
                        id: sections

                        width: list.width - (list.contentHeight > list.height ? 9 : 0)
                        spacing: 4

                        SectionTitle {
                            visible: bluetooth.monitor.devices.count > 0
                            text: ColorSchemes.translate("bluetooth.savedGroup")
                        }

                        Repeater {
                            objectName: "known"
                            model: bluetooth.monitor.devices
                            delegate: DeviceRow {}
                        }

                        SectionTitle {
                            visible: bluetooth.monitor.nearby.count > 0
                            text: ColorSchemes.translate("bluetooth.nearby")
                        }

                        Repeater {
                            objectName: "nearby"
                            model: bluetooth.monitor.nearby
                            delegate: DeviceRow {}
                        }
                    }
                }

                PillButton {
                    id: settingsButton
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    implicitHeight: 36
                    text: ColorSchemes.translate("common.windowsSettings")
                    contentItem: Item {
                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: settingsButton.text
                                font: settingsButton.font
                                color: bluetooth.settings.popupTextColor
                            }
                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "\ue89e"
                                iconFont: bluetooth.settings.popupIconFont
                                font.pixelSize: 14
                                color: bluetooth.settings.popupTextColor
                            }
                        }
                    }
                    onClicked: bluetooth.openSettings()
                }
            }
        }
    }
}
