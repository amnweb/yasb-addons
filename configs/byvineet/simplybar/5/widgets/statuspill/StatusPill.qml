pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../bus"

// StatusPill — Live Wi-Fi, Bluetooth & Volume Bar Strip
Item {
    id: center

    required property BarBase bar
    property real popoutCornerRadius: bar.theme.popup.radius
    readonly property Theme theme: bar.theme

    // The shared popout holds back while the edge panel is open
    readonly property bool suppressPopout: ControlBus.ccOpen

    component Icons: QtObject {
        property string wifi
        property string wifi1
        property string wifi2
        property string wifi3
        property string wifiError
        property string ethernet
        property string ethernetError
        property string networkOffline
        property string bluetooth
        property string bluetoothConnected
        property string bluetoothDisabled
        property string volumeMuted
        property string volume0
        property string volume1
        property string volume2
        property string volume3
        property string chevron
        property string settings
    }

    component Settings: QtObject {
        required property Theme theme

        // Bar icon
        property string icon: "tune"
        property int iconSize: theme.bar.iconFont.pixelSize
        property color textColor: theme.colors.text
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes

        // Fonts and colours the popout panel uses
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        property color accentColor: theme.colors.accent
        property color controlColor: theme.colors.control
        property int tileRadius: 12
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupCardTitleFont
        popupCardTitleFont.family: theme.popup.font.family
        popupCardTitleFont.pixelSize: 13
        popupCardTitleFont.weight: Font.DemiBold
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes

        readonly property Icons icons: Icons {
            wifi: "wifi"
            wifi1: "network_wifi_1_bar"
            wifi2: "network_wifi_2_bar"
            wifi3: "network_wifi_3_bar"
            wifiError: "signal_wifi_bad"
            ethernet: "lan"
            ethernetError: "link_off"
            networkOffline: "wifi_off"
            bluetooth: "bluetooth"
            bluetoothConnected: "bluetooth_connected"
            bluetoothDisabled: "bluetooth_disabled"
            volumeMuted: "volume_off"
            volume0: "volume_off"
            volume1: "volume_mute"
            volume2: "volume_down"
            volume3: "volume_up"
            chevron: "chevron_right"
            settings: "settings"
        }
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: center.settings.popupTextColor
        font.family: center.settings.popupIconFont.family
        font.weight: center.settings.popupIconFont.weight
        font.variableAxes: center.settings.popupIconFont.variableAxes
    }

    readonly property Settings settings: Settings {
        theme: center.theme
    }

    readonly property bool effectiveWifiOn: ControlBus.wifiPendingState !== -1
        ? (ControlBus.wifiPendingState === 1)
        : (wifi?.enabled ?? false)
    readonly property bool effectiveBtOn: ControlBus.btPendingState !== -1
        ? (ControlBus.btPendingState === 1)
        : (bluetooth?.radioOn ?? false)

    function barNetworkIcon(): string {
        const icons = settings.icons
        if (ControlBus.wifiPendingState === 0)
            return icons.networkOffline
        const primary = network?.primary
        if (!primary)
            return (ControlBus.wifiPendingState === 1 || (wifi?.enabled ?? false)) ? icons.wifi : icons.networkOffline
        if (primary.kind === "ethernet")
            return primary.connectivity === "internet" ? icons.ethernet : icons.ethernetError
        if (primary.kind === "wifi") {
            if (primary.connectivity !== "internet")
                return icons.wifiError
            return primary.signal >= 70 ? icons.wifi
                : primary.signal >= 40 ? icons.wifi3
                : primary.signal >= 15 ? icons.wifi2 : icons.wifi1
        }
        if (primary.kind !== "none")
            return primary.connectivity === "internet" ? icons.ethernet : icons.ethernetError
        if (ControlBus.wifiPendingState === 1 || (wifi?.enabled ?? false))
            return icons.wifi
        return icons.networkOffline
    }

    function volumeIcon(level: int, muted: bool): string {
        const icons = settings.icons
        return muted ? icons.volumeMuted : level === 0 ? icons.volume0 : level < 34 ? icons.volume1
            : level < 67 ? icons.volume2 : icons.volume3
    }

    function wifiName(): string {
        const primary = network.primary
        if (primary.kind === "wifi")
            return primary.ssid || primary.name || qsTr("Wi-Fi")
        if (primary.kind === "ethernet")
            return primary.name || qsTr("Ethernet")
        return qsTr("Offline")
    }

    function wifiStatus(): string {
        if (!effectiveWifiOn)
            return qsTr("Off")
        const primary = network.primary
        if (primary.kind === "none")
            return qsTr("Not connected")
        if (primary.connectivity === "internet") {
            if (primary.kind === "wifi" && primary.signal > 0)
                return qsTr("Connected · %1%").arg(primary.signal)
            return qsTr("Connected")
        }
        return qsTr("No internet")
    }

    function bluetoothStatus(): string {
        if (!effectiveBtOn)
            return qsTr("Off")
        if (bluetooth.connected.length > 0)
            return bluetooth.connected.join(", ")
        return qsTr("On · no devices")
    }

    visible: ControlBus.controlCenterPillEnabled
    implicitWidth: ControlBus.controlCenterPillEnabled ? Math.round(barIconsRow.implicitWidth + 16) : 0
    implicitHeight: ControlBus.controlCenterPillEnabled ? 28 : 0
    Component.onCompleted: ControlBus.registerTheme(center.theme)
    Component.onDestruction: ControlBus.unregisterTheme(center.theme)
    Accessible.role: Accessible.Button
    Accessible.name: ControlBus.controlCenterEnabled ? qsTr("Control Center") : qsTr("Connectivity")
    Accessible.onPressAction: ControlBus.toggle(center.Screen.name)

    NetworkConnections { id: fallbackNetwork }
    WifiNetworks { id: fallbackWifi; watching: ControlBus.sharedWifi === null }
    BluetoothMonitor { id: fallbackBt; watching: ControlBus.sharedBluetooth === null }
    AudioOutput { id: fallbackSpeakers }

    readonly property var network: ControlBus.sharedNetwork ?? fallbackNetwork
    readonly property var wifi: ControlBus.sharedWifi ?? fallbackWifi
    readonly property var bluetooth: ControlBus.sharedBluetooth ?? fallbackBt
    readonly property var speakers: ControlBus.sharedSpeakers ?? fallbackSpeakers

    // THE PILL — live network, Bluetooth and volume glyphs
    Rectangle {
        anchors.fill: parent
        radius: center.settings.tileRadius
        color: "transparent"
        border.width: 0
        scale: triggerArea.pressed ? 0.96 : 1
        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        Behavior on scale {
            NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic }
        }

        Row {
            id: barIconsRow
            readonly property int gap: ControlBus.prefs.pillSpacing

            anchors.centerIn: parent
            spacing: gap || 7

            // A Row lays out in child order, so re-add the icons in the chosen one
            readonly property var order: ControlBus.prefs.pillOrder
            function arrange(): void {
                const icons = { network: barNetworkIconView, bluetooth: barBtIconBox, volume: barVolIconBox }
                const names = Array.from(order).filter(n => icons[n])
                const sorted = names.concat(Object.keys(icons).filter(n => !names.includes(n)))
                for (const name of sorted)
                    icons[name].parent = null
                for (const name of sorted)
                    icons[name].parent = barIconsRow
            }
            onOrderChanged: arrange()
            Component.onCompleted: arrange()

            Text {
                id: barNetworkIconView
                visible: ControlBus.prefs.pillNetwork

                readonly property bool connected: ControlBus.wifiPendingState !== 0
                    && (((network?.primary?.kind ?? "none") !== "none" && network?.primary?.connectivity === "internet")
                        || ControlBus.wifiPendingState === 1
                        || (wifi?.enabled ?? false))
                readonly property bool hasWarning: ControlBus.wifiPendingState === -1
                    && (network?.primary?.kind ?? "none") !== "none" && network?.primary?.connectivity !== "internet"

                anchors.verticalCenter: parent.verticalCenter
                text: center.barNetworkIcon()
                textFormat: Text.PlainText
                color: center.suppressPopout
                    ? center.settings.textColor
                    : barNetworkIconView.hasWarning
                        ? center.theme.colors.warning
                        : barNetworkIconView.connected
                            ? center.settings.textColor
                            : center.theme.colors.textSecondary
                opacity: barNetworkIconView.connected || barNetworkIconView.hasWarning ? 1.0 : 0.48
                font.family: center.settings.iconFont.family
                font.weight: center.settings.iconFont.weight
                font.variableAxes: center.settings.iconFont.variableAxes
                font.pixelSize: center.settings.iconSize

                Behavior on color {
                    ColorAnimation { duration: ControlBus.ms(60) }
                }
                Behavior on opacity {
                    NumberAnimation { duration: ControlBus.ms(60) }
                }
            }

            Item {
                id: barBtIconBox
                visible: ControlBus.prefs.pillBluetooth

                readonly property bool isOn: center.effectiveBtOn
                readonly property bool hasDevice: isOn && ((bluetooth?.connected?.length ?? 0) > 0)

                anchors.verticalCenter: parent.verticalCenter
                width: barBtIconView.implicitWidth
                height: barBtIconView.implicitHeight

                Text {
                    id: barBtIconView

                    anchors.centerIn: parent
                    text: barBtIconBox.hasDevice
                        ? center.settings.icons.bluetoothConnected
                        : barBtIconBox.isOn
                            ? center.settings.icons.bluetooth
                            : center.settings.icons.bluetoothDisabled
                    textFormat: Text.PlainText
                    color: barBtIconBox.isOn
                            ? center.settings.textColor
                            : center.theme.colors.textSecondary
                    opacity: barBtIconBox.isOn ? 1.0 : 0.48
                    font.family: center.settings.iconFont.family
                    font.weight: center.settings.iconFont.weight
                    font.variableAxes: center.settings.iconFont.variableAxes
                    font.pixelSize: center.settings.iconSize

                    Behavior on color {
                        ColorAnimation { duration: ControlBus.ms(60) }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: ControlBus.ms(60) }
                    }
                }
            }

            Item {
                id: barVolIconBox
                visible: ControlBus.prefs.pillVolume

                readonly property bool isMuted: speakers?.muted ?? false
                readonly property int level: speakers?.volume ?? 0

                anchors.verticalCenter: parent.verticalCenter
                width: barVolIconView.implicitWidth + (volText.visible ? volText.implicitWidth + 4 : 0)
                height: barVolIconView.implicitHeight

                SbRollingText {
                    id: volText
                    visible: ControlBus.prefs.pillVolumeText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: barVolIconBox.level + "%"
                    color: center.settings.textColor
                    font.family: center.theme.bar.font.family
                    font.pixelSize: ControlBus.fs(12)
                }

                Text {
                    id: barVolIconView

                    anchors.verticalCenter: parent.verticalCenter
                    text: center.volumeIcon(barVolIconBox.level, barVolIconBox.isMuted)
                    textFormat: Text.PlainText
                    color: barVolIconBox.isMuted
                        ? center.theme.colors.warning
                        : center.settings.textColor
                    opacity: barVolIconBox.isMuted ? 0.85 : 1.0
                    font.family: center.settings.iconFont.family
                    font.weight: center.settings.iconFont.weight
                    font.variableAxes: center.settings.iconFont.variableAxes
                    font.pixelSize: center.settings.iconSize

                    Behavior on color {
                        ColorAnimation { duration: ControlBus.ms(150) }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: ControlBus.ms(150) }
                    }
                }
            }
        }
    }

    // THE HOVER POPOUT — the bar's shared panel (layouts/Popout.qml) grows
    // out of the bar under the pill, with the spring squash-and-stretch,
    // and holds the live Wi-Fi connection, Bluetooth status and volume
    SbHotkey {
        action: "statusPillHotkey"
        keys: ControlBus.controlCenterPillEnabled ? ControlBus.statusPillHotkey.trim() : ""
        onActivated: if (!center.suppressPopout) center.bar.popout?.togglePin(center)
    }

    property Component popout: Component {
        Item {
            implicitWidth: 220
            implicitHeight: Math.ceil(col.implicitHeight)

            ColumnLayout {
                id: col

                width: parent.width
                spacing: 6

                // Wi-Fi connection
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: center.settings.tileRadius
                    color: center.settings.popupCardColor
                    border.width: 1
                    border.color: center.settings.popupCardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: network.primary.kind !== "none"
                                ? center.settings.accentColor
                                : center.settings.controlColor

                            Glyph {
                                anchors.centerIn: parent
                                text: center.barNetworkIcon()
                                color: network.primary.kind !== "none"
                                    ? center.theme.colors.textOnAccent
                                    : center.settings.popupTextColor
                                font.pixelSize: 16
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                width: parent.width
                                text: center.wifiName()
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: center.settings.popupTextColor
                                font: center.settings.popupCardTitleFont
                            }

                            Text {
                                width: parent.width
                                text: center.wifiStatus()
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: center.settings.popupSecondaryTextColor
                                font: center.settings.popupSmallFont
                            }
                        }
                    }
                }

                // Bluetooth status
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: center.settings.tileRadius
                    color: center.settings.popupCardColor
                    border.width: 1
                    border.color: center.settings.popupCardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: center.effectiveBtOn && bluetooth.connected.length > 0
                                ? center.settings.accentColor
                                : center.settings.controlColor

                            Glyph {
                                anchors.centerIn: parent
                                text: center.effectiveBtOn && bluetooth.connected.length > 0
                                    ? center.settings.icons.bluetoothConnected
                                    : center.effectiveBtOn
                                        ? center.settings.icons.bluetooth
                                        : center.settings.icons.bluetoothDisabled
                                color: center.effectiveBtOn && bluetooth.connected.length > 0
                                    ? center.theme.colors.textOnAccent
                                    : center.settings.popupTextColor
                                font.pixelSize: 16
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
    width: parent.width
    text: center.bluetoothStatus()
    textFormat: Text.PlainText
    elide: Text.ElideRight
    color: center.settings.popupTextColor
    font: center.settings.popupCardTitleFont
}

Repeater {
    model: bluetooth.devices

    delegate: Text {
        required property bool connected
        required property int battery

        visible: connected && battery >= 0

        text: qsTr("Battery · %1%").arg(battery)
        textFormat: Text.PlainText
        color: center.settings.popupSecondaryTextColor
        font: center.settings.popupSmallFont
    }
}
                        }
                    }
                }

                // Volume
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: center.settings.tileRadius
                    color: center.settings.popupCardColor
                    border.width: 1
                    border.color: center.settings.popupCardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 17
                            color: center.settings.controlColor

                            Glyph {
                                anchors.centerIn: parent
                                text: center.volumeIcon(speakers.volume, speakers.muted)
                                color: speakers.muted ? center.theme.colors.warning : center.settings.popupTextColor
                                font.pixelSize: 16
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                width: parent.width
                                text: qsTr("Volume")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: center.settings.popupTextColor
                                font: center.settings.popupCardTitleFont
                            }

                            Text {
                                width: parent.width
                                text: speakers.muted
                                    ? qsTr("Muted")
                                    : (speakers.available ? qsTr("%1%").arg(speakers.volume) : qsTr("No output device"))
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: speakers.muted ? center.theme.colors.warning : center.settings.popupSecondaryTextColor
                                font: center.settings.popupSmallFont
                            }
                        }

                        // Slim level bar
                        Item {
                            Layout.preferredWidth: 52
                            Layout.preferredHeight: 6

                            Rectangle {
                                anchors.fill: parent
                                radius: 3
                                color: center.settings.controlColor
                            }

                            Rectangle {
                                width: Math.round(parent.width * Math.max(0, Math.min(100, speakers.volume)) / 100)
                                height: parent.height
                                radius: 3
                                color: speakers.muted ? center.theme.colors.warning : center.settings.accentColor
                            }
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        id: triggerArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: ControlBus.controlCenterEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: ControlBus.toggle(center.Screen.name)
    }
}
