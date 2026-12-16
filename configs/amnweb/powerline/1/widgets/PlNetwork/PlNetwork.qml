pragma ComponentBehavior: Bound

// The network as a powerline segment: the connection's icon and name, such as Ethernet or the Wi-Fi network, red
// when offline. A click opens the connection's details and both speeds over the last two minutes.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Icons: QtObject {
        property string wifi
        property string ethernet
        property string offline
        property string noInternet
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 5
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // The adapter, as Windows names it, such as "Wi-Fi"; "auto" for the one Windows uses for the internet
        property string interfaceName: "auto"
        property int updateInterval: 2000
        // {name} is the Wi-Fi network, or the adapter, such as "Ethernet"; {ip} is the adapter's address
        property string label: "{name}"
        // The label's width at most, in pixels; a longer name ends in an ellipsis
        property int maxWidth: 140
        property string offlineLabel: qsTr("offline")
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            wifi: "\ue701"
            ethernet: "\ue839"
            offline: "\uf384"
            noInternet: "\ue7ba"
        }
        property int popupWidth: 340
        property color downColor: theme.colors.accent
        property color upColor: theme.colors.success
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property var net: traffic.data
    readonly property bool online: net.connected === true
    property list<real> downHistory: []
    property list<real> upHistory: []
    readonly property real historyMax: Math.max(1024, ...downHistory, ...upHistory)

    // Bytes as a short size, such as 1.2M or 64K
    function size(bytes: real): string {
        const units = ["B", "K", "M", "G", "T"]
        let value = Math.max(0, bytes)
        let unit = 0
        while (value >= 1000 && unit < units.length - 1) {
            value /= 1024
            ++unit
        }
        return (unit > 0 && value < 10 ? value.toFixed(1) : value.toFixed(0)) + units[unit]
    }

    // The connection's name for the bar: the Wi-Fi network, or the adapter
    readonly property string name: (net.isWifi ? net.profileName : net.adapterName) || net.profileName || ""

    function duration(seconds: int): string {
        const hours = Math.floor(seconds / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        return hours > 0 ? `${hours}h ${minutes}m` : `${minutes}m`
    }

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    Component.onDestruction: popup.hide()

    NetworkTrafficMonitor {
        id: traffic

        interfaceName: root.settings.interfaceName
        updateInterval: root.settings.updateInterval
        onDataChanged: {
            root.downHistory = [...root.downHistory, traffic.data.downloadRate].slice(-60)
            root.upHistory = [...root.upHistory, traffic.data.uploadRate].slice(-60)
        }
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        alert: !root.online && !traffic.loading
        acceptedButtons: Qt.LeftButton
        showToolTip: !popup.visible
        toolTip: root.online ? `${root.net.profileName} · ${root.net.ipAddress}` : ""
        onClicked: popup.toggle()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: !root.online ? root.settings.icons.offline
                : root.net.internetAvailable === false ? root.settings.icons.noInternet
                : root.net.isWifi ? root.settings.icons.wifi : root.settings.icons.ethernet
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            width: Math.min(implicitWidth, root.settings.maxWidth)
            elide: Text.ElideRight
            text: root.online ? root.settings.label.replace("{name}", root.name).replace("{ip}", root.net.ipAddress).trim()
                : traffic.loading ? "" : root.settings.offlineLabel
            textFormat: Text.PlainText
            color: segment.shownInk
        }
    }

    PlPopup {
        id: popup

        host: root
        bar: root.bar
        theme: root.theme
        font: root.settings.popupFont
        tone: root.settings.tone
        glyph: root.net.isWifi ? root.settings.icons.wifi : root.settings.icons.ethernet
        heading: qsTr("net")
        detail: root.online ? root.net.profileName : root.settings.offlineLabel
        popupWidth: root.settings.popupWidth

        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            Repeater {
                model: [
                    { name: qsTr("down"), rate: root.net.downloadRate, color: root.settings.downColor },
                    { name: qsTr("up"), rate: root.net.uploadRate, color: root.settings.upColor }
                ]

                delegate: ColumnLayout {
                    id: speed

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: speed.modelData.name.toUpperCase()
                        textFormat: Text.PlainText
                        color: speed.modelData.color
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1
                    }

                    Text {
                        text: `${root.size(speed.modelData.rate)}/s`
                        textFormat: Text.PlainText
                        color: root.theme.colors.text
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }
                }
            }
        }

        // Both speeds on one scale
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 60

            Sparkline {
                anchors.fill: parent
                count: 60
                maximum: root.historyMax
                values: root.downHistory
                color: root.settings.downColor
            }

            Sparkline {
                anchors.fill: parent
                count: 60
                maximum: root.historyMax
                values: root.upHistory
                color: root.settings.upColor
                fillOpacity: 0.12
            }
        }

        Caption {
            theme: root.theme
            text: qsTr("connection")
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Adapter")
            value: root.net.adapterName || "-"
        }

        InfoRow {
            theme: root.theme
            label: qsTr("IPv4")
            value: root.net.ipAddress || "-"
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Internet")
            value: root.net.internetAvailable === true ? qsTr("yes") : root.net.internetAvailable === false ? qsTr("no") : "-"
        }

        InfoRow {
            theme: root.theme
            label: qsTr("This session")
            value: `↓${root.size(root.net.sessionDownloaded)}  ↑${root.size(root.net.sessionUploaded)}`
                + `  ·  ${root.duration(root.net.sessionSeconds)}`
        }
    }
}
