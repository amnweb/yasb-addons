pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../FrameNotifications"

// Caelestia's status icons: sound (with the microphone), network, Bluetooth and battery stacked in one pill on a vertical bar. Each icon has
// its own popout in the bar's shared panel (Popout.qml, via `popoutParts` in frame.qml), shown beside it. Scroll over
// the sound icon to change the volume, click it to mute. The battery and Bluetooth hide on PCs without them;
// FrameNotifications sits at the end of the pill with its own popout.
Item {
    id: statusIcons

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int iconSize: 16
    property int itemSize: 30
    property int padding: 4
    property color pillColor: theme.colors.card
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color textOnAccentColor: theme.colors.textOnAccent
    property color trackColor: theme.colors.hover
    property font font
    font.family: theme.popup.font.family
    font.pixelSize: 12
    property font iconFont
    iconFont.family: theme.bar.iconFont.family

    readonly property list<Item> popoutParts: [soundPart, networkPart, bluetoothPart, batteryPart, notificationsPart]
    // Whether Windows lists a Bluetooth adapter; BluetoothMonitor reads the radio as off on PCs without one
    property bool bluetoothPresent: false
    readonly property var primary: network.primary

    function volumeGlyph(volume: int, muted: bool): string {
        return muted ? "volume_off" : volume === 0 ? "volume_mute" : volume < 34 ? "volume_down" : volume < 67 ? "volume_down" : "volume_up"
    }

    readonly property string networkGlyph: primary.kind === "wifi" ? "wifi"
        : primary.kind === "ethernet" || primary.kind === "other" ? "lan" : primary.kind === "mobile" ? "signal_cellular_alt" : "signal_disconnected"
    readonly property bool online: primary.connectivity === "internet"

    readonly property string batteryGlyph: {
        const data = battery.data
        const percent = data?.percent ?? 0
        if (data?.charging)
            return "battery_charging_full"
        return percent >= 100 ? "battery_full" : `battery_${Math.round(percent * 6 / 100)}_bar`
    }

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    AudioOutput {
        id: audio
    }

    AudioInput {
        id: microphone
    }

    NetworkConnections {
        id: network
    }

    WifiNetworks {
        id: wifi
    }

    BluetoothMonitor {
        id: bluetooth
    }

    BatteryMonitor {
        id: battery
    }

    Process {
        id: settings
    }

    // Looks once for a Bluetooth adapter
    Process {
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
            "(Get-PnpDevice -Class Bluetooth -PresentOnly -ErrorAction SilentlyContinue | Measure-Object).Count"]
        Component.onCompleted: run()
        onFinished: statusIcons.bluetoothPresent = parseInt(output) > 0
    }

    function openSettings(page: string) {
        settings.command = ["explorer.exe", "ms-settings:" + page]
        settings.start()
    }

    component Label: Text {
        color: statusIcons.textColor
        font.family: statusIcons.font.family
        font.pixelSize: statusIcons.font.pixelSize
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component Glyph: Text {
        color: statusIcons.textColor
        font.family: statusIcons.iconFont.family
        font.pixelSize: statusIcons.iconSize
    }

    // One icon in the pill
    component Part: Item {
        id: part

        required property string glyph
        property color tint: statusIcons.textColor
        property Component popout

        implicitWidth: statusIcons.itemSize
        implicitHeight: statusIcons.itemSize

        Glyph {
            anchors.centerIn: parent
            text: part.glyph
            color: part.tint
        }
    }

    // A level from 0 to 100 to drag, with its icon (click to mute) and its value
    component Level: RowLayout {
        id: level

        required property int value
        required property bool muted
        required property string glyph

        signal moved(int value)
        signal iconClicked

        Layout.preferredWidth: 260
        spacing: 10

        Glyph {
            text: level.glyph
            color: level.muted ? statusIcons.tertiaryColor : statusIcons.textColor

            TapHandler {
                onTapped: level.iconClicked()
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 18

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                radius: 3
                color: statusIcons.trackColor

                Rectangle {
                    width: parent.width * level.value / 100
                    height: parent.height
                    radius: 3
                    color: level.muted ? statusIcons.tertiaryColor : statusIcons.accentColor
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: (parent.width - width) * level.value / 100
                width: 14
                height: 14
                radius: 7
                color: level.muted ? statusIcons.tertiaryColor : statusIcons.accentColor
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                function set(x: real) {
                    level.moved(Math.round(Math.max(0, Math.min(1, x / width)) * 100))
                }

                onPressed: mouse => set(mouse.x)
                onPositionChanged: mouse => set(mouse.x)
            }
        }

        Label {
            Layout.preferredWidth: 32
            horizontalAlignment: Text.AlignRight
            text: level.value
            color: statusIcons.secondaryColor
        }
    }

    // A switch like Windows': a pill with a knob that slides right while on
    component Switch: Rectangle {
        id: toggle

        property bool on: false

        signal toggled

        implicitWidth: 40
        implicitHeight: 22
        radius: height / 2
        color: on ? statusIcons.accentColor : "transparent"
        border.width: on ? 0 : 1
        border.color: statusIcons.secondaryColor

        Rectangle {
            x: toggle.on ? toggle.width - width - 5 : 5
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: toggle.on ? statusIcons.textOnAccentColor : statusIcons.secondaryColor

            Behavior on x {
                NumberAnimation { duration: 150; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
            }
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: toggle.toggled()
        }
    }

    // A row to click in a list, marked while `current`
    component Row: Rectangle {
        id: row

        required property string text
        property string detail: ""
        property bool current: false

        signal clicked

        Layout.fillWidth: true
        implicitWidth: rowLayout.implicitWidth + 20
        implicitHeight: 34
        radius: 10
        color: current ? Qt.alpha(statusIcons.accentColor, 0.18) : rowHover.hovered ? statusIcons.theme.colors.hover : "transparent"

        RowLayout {
            id: rowLayout

            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10

            Label {
                Layout.fillWidth: true
                Layout.maximumWidth: 220
                text: row.text
                color: row.current ? statusIcons.accentColor : statusIcons.textColor
                font.weight: row.current ? 600 : 400
            }

            Label {
                visible: text !== ""
                text: row.detail
                color: statusIcons.tertiaryColor
                font.pixelSize: 11
            }
        }

        HoverHandler {
            id: rowHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: row.clicked()
        }
    }

    component Header: RowLayout {
        id: header

        required property string title
        property string subtitle: ""

        Layout.fillWidth: true
        spacing: 10

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                text: header.title
                font.pixelSize: 14
                font.weight: 600
            }

            Label {
                Layout.maximumWidth: 240
                visible: text !== ""
                text: header.subtitle
                color: statusIcons.secondaryColor
            }
        }
    }

    component SettingsLink: Label {
        id: link

        required property string page

        Layout.topMargin: 4
        text: qsTr("More settings")
        color: linkHover.hovered ? statusIcons.accentColor : statusIcons.secondaryColor
        font.underline: linkHover.hovered

        HoverHandler {
            id: linkHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: statusIcons.openSettings(link.page)
        }
    }

    Rectangle {
        id: pill

        anchors.centerIn: parent
        implicitWidth: column.implicitWidth + 2 * statusIcons.padding
        implicitHeight: column.implicitHeight + 2 * statusIcons.padding
        radius: width / 2
        color: statusIcons.pillColor

        Column {
            id: column

            anchors.centerIn: parent

            Part {
                id: soundPart

                glyph: statusIcons.volumeGlyph(audio.volume, audio.muted)
                tint: audio.muted ? statusIcons.tertiaryColor : statusIcons.textColor
                visible: audio.available

                TapHandler {
                    onTapped: audio.toggleMute()
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => audio.setVolume(Math.max(0, Math.min(100, audio.volume + (event.angleDelta.y > 0 ? 2 : -2))))
                }

                popout: Component {
                    ColumnLayout {
                        spacing: 10

                        Header {
                            title: qsTr("Sound")
                            subtitle: audio.deviceName
                        }

                        Level {
                            value: audio.volume
                            muted: audio.muted
                            glyph: statusIcons.volumeGlyph(audio.volume, audio.muted)
                            onMoved: value => audio.setVolume(value)
                            onIconClicked: audio.toggleMute()
                        }

                        Label {
                            Layout.topMargin: 4
                            visible: audio.devices.length > 1
                            text: qsTr("Output")
                            color: statusIcons.tertiaryColor
                            font.pixelSize: 11
                        }

                        Repeater {
                            model: audio.devices.length > 1 ? audio.devices : []

                            delegate: Row {
                                required property var modelData

                                text: modelData.name
                                current: modelData.current
                                onClicked: audio.setDevice(modelData.id)
                            }
                        }

                        Header {
                            Layout.topMargin: 8
                            visible: microphone.available
                            title: qsTr("Microphone")
                            subtitle: microphone.deviceName
                        }

                        Level {
                            visible: microphone.available
                            value: microphone.volume
                            muted: microphone.muted
                            glyph: microphone.muted ? "mic_off" : "mic"
                            onMoved: value => microphone.setVolume(value)
                            onIconClicked: microphone.toggleMute()
                        }

                        Label {
                            Layout.topMargin: 4
                            visible: microphone.devices.length > 1
                            text: qsTr("Input")
                            color: statusIcons.tertiaryColor
                            font.pixelSize: 11
                        }

                        Repeater {
                            model: microphone.devices.length > 1 ? microphone.devices : []

                            delegate: Row {
                                required property var modelData

                                text: modelData.name
                                current: modelData.current
                                onClicked: microphone.setDevice(modelData.id)
                            }
                        }

                        SettingsLink {
                            page: "sound"
                        }
                    }
                }
            }

            Part {
                id: networkPart

                glyph: statusIcons.networkGlyph
                tint: statusIcons.online ? statusIcons.textColor : statusIcons.tertiaryColor

                popout: Component {
                    ColumnLayout {
                        spacing: 10

                        Header {
                            title: qsTr("Network")
                            subtitle: statusIcons.primary.kind === "none" ? qsTr("Not connected")
                                : statusIcons.primary.ssid || statusIcons.primary.name
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: 14
                            rowSpacing: 4
                            visible: statusIcons.primary.kind !== "none"

                            Repeater {
                                model: [
                                    qsTr("Type"), statusIcons.primary.kind === "wifi" ? "Wi-Fi"
                                        : statusIcons.primary.kind === "ethernet" ? "Ethernet" : statusIcons.primary.kind,
                                    qsTr("Internet"), statusIcons.online ? qsTr("Connected")
                                        : statusIcons.primary.connectivity === "local" ? qsTr("Local only") : qsTr("Limited"),
                                    qsTr("Adapter"), statusIcons.primary.adapter,
                                    qsTr("IP"), statusIcons.primary.ipAddress
                                ]

                                delegate: Label {
                                    required property string modelData
                                    required property int index

                                    Layout.maximumWidth: 200
                                    text: modelData
                                    color: index % 2 === 0 ? statusIcons.tertiaryColor : statusIcons.textColor
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: wifi.available

                            Label {
                                Layout.fillWidth: true
                                text: "Wi-Fi"
                            }

                            Switch {
                                on: wifi.enabled
                                onToggled: wifi.setEnabled(!wifi.enabled)
                            }
                        }

                        SettingsLink {
                            page: "network"
                        }
                    }
                }
            }

            Part {
                id: bluetoothPart

                visible: statusIcons.bluetoothPresent
                glyph: "bluetooth"
                tint: !bluetooth.radioOn ? statusIcons.tertiaryColor
                    : bluetooth.connected.length > 0 ? statusIcons.accentColor : statusIcons.textColor

                popout: Component {
                    ColumnLayout {
                        spacing: 10

                        // Devices are only read while this shows
                        Component.onCompleted: bluetooth.watching = true
                        Component.onDestruction: bluetooth.watching = false

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 260

                            Header {
                                title: "Bluetooth"
                                subtitle: !bluetooth.radioOn ? qsTr("Off")
                                    : bluetooth.connected.length > 0 ? bluetooth.connected.join(", ") : qsTr("No devices connected")
                            }

                            Switch {
                                on: bluetooth.radioOn
                                enabled: !bluetooth.busy
                                onToggled: bluetooth.setRadio(!bluetooth.radioOn)
                            }
                        }

                        Repeater {
                            model: bluetooth.radioOn ? bluetooth.devices : []

                            delegate: Row {
                                required property var modelData

                                text: modelData.name
                                current: modelData.connected
                                detail: bluetooth.pending === modelData.address ? "…"
                                    : modelData.battery >= 0 ? `${modelData.battery}%` : ""
                                onClicked: {
                                    if (modelData.connected)
                                        bluetooth.disconnectDevice(modelData.address)
                                    else if (modelData.canConnect)
                                        bluetooth.connectDevice(modelData.address)
                                }
                            }
                        }

                        Label {
                            visible: bluetooth.error !== ""
                            text: bluetooth.error
                            color: statusIcons.theme.colors.critical
                        }

                        SettingsLink {
                            page: "bluetooth"
                        }
                    }
                }
            }

            Part {
                id: batteryPart

                visible: battery.available
                glyph: statusIcons.batteryGlyph
                tint: battery.data?.charging ? statusIcons.accentColor
                    : (battery.data?.percent ?? 100) <= 15 ? statusIcons.theme.colors.critical : statusIcons.textColor

                popout: Component {
                    ColumnLayout {
                        spacing: 6

                        Header {
                            title: qsTr("Battery")
                            subtitle: `${battery.data?.percent ?? 0}% · ${battery.data?.charging ? qsTr("Charging")
                                : battery.data?.pluggedIn ? qsTr("Plugged in") : qsTr("On battery")}`
                        }

                        Label {
                            visible: text !== ""
                            text: battery.data?.timeNatural ?? ""
                            color: statusIcons.secondaryColor
                        }

                        Label {
                            visible: battery.data?.health != null
                            text: qsTr("Health %1%").arg(Math.round(battery.data?.health ?? 0))
                            color: statusIcons.tertiaryColor
                        }

                        SettingsLink {
                            page: "batterysaver"
                        }
                    }
                }
            }

            Item {
                implicitWidth: statusIcons.itemSize
                implicitHeight: statusIcons.itemSize

                FrameNotifications {
                    id: notificationsPart

                    anchors.centerIn: parent
                    bar: statusIcons.bar
                }
            }
        }
    }
}
