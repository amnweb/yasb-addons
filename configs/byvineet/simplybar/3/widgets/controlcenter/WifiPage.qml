pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Common
import "../bus"

Item {
    id: wifiPage

    required property var center
    required property var pageHost
    required property var wifi
    required property var network

    // No anchors: x slides the page while it cross-fades
    width: pageHost.width
    height: pageHost.height
    clip: true
    visible: opacity > 0.01
    opacity: center.page === "wifi" ? 1 : 0
    x: center.page === "wifi" ? 0 : 18

    Behavior on opacity {
        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
    }
    Behavior on x {
        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 10
            Layout.bottomMargin: 8
            spacing: 8

            SbIconButton {
                        theme: center.theme
                glyph: center.settings.icons.back
                iconSize: 13
                boxSize: 28
                tip: qsTr("Back")
                onClicked: {
                    center.page = "main"
                    center.wifiPasswordSsid = ""
                    center.wifiFilter = ""
                }
            }

            Rectangle {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 10
                color: center.effectiveWifiOn
                    ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.12)
                    : center.settings.controlColor

                SbGlyph {
                        theme: center.theme
                    anchors.centerIn: parent
                    text: center.effectiveWifiOn ? center.settings.icons.wifi : center.settings.icons.networkOffline
                    color: center.effectiveWifiOn ? center.settings.accentColor : center.settings.popupSecondaryTextColor
                    font.pixelSize: 16
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Wi-Fi")
                    color: center.settings.popupTextColor
                    font: center.settings.popupTitleFont
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: center.settings.popupSecondaryTextColor
                    font.family: center.settings.popupFont.family
                    font.pixelSize: 11
                    text: {
                        if (!wifi.available)
                            return qsTr("Adapter unavailable")
                        if (!center.effectiveWifiOn)
                            return qsTr("Turned off")
                        if (wifi.connecting)
                            return qsTr("Connecting…")
                        const primary = network.primary
                        if (primary.kind === "wifi") {
                            if (primary.connectivity !== "internet")
                                return qsTr("No internet · %1").arg(primary.ssid || qsTr("Connected"))
                            return primary.signal > 0
                                ? qsTr("Connected · %1%").arg(primary.signal)
                                : qsTr("Connected")
                        }
                        if (wifi.scanning)
                            return qsTr("Scanning nearby…")
                        return wifi.networks.count > 0
                            ? qsTr("%1 networks nearby").arg(wifi.networks.count)
                            : qsTr("Not connected")
                    }
                }
            }

            SbIconButton {
                        theme: center.theme
                enabled: wifi.enabled && !wifi.scanning
                glyph: center.settings.icons.refresh
                iconSize: 14
                boxSize: 28
                tip: qsTr("Scan networks")
                onClicked: wifi.scan()
            }

            SbIconButton {
                        theme: center.theme
                glyph: center.settings.icons.settings
                iconSize: 14
                boxSize: 28
                tip: qsTr("Network settings")
                onClicked: center.openUrl("ms-settings:network-wifi")
            }

            SbPillSwitch {
                        theme: center.theme
                enabled: wifi.available
                checked: center.effectiveWifiOn
                onToggled: center.setWifiEnabled(checked)
            }
        }

        LoadingLine {
            Layout.fillWidth: true
            running: wifi.scanning || wifi.connecting
            trackColor: center.settings.popupDividerColor
        }

        // Error banner
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 8
            visible: wifi.error !== ""
            implicitHeight: wifiErrorRow.implicitHeight + 14
            radius: center.settings.pillRadius
            color: Qt.alpha(center.settings.errorColor, center.theme.dark ? 0.16 : 0.10)
            border.width: 1
            border.color: Qt.alpha(center.settings.errorColor, 0.35)

            RowLayout {
                id: wifiErrorRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                SbGlyph {
                        theme: center.theme
                    text: center.settings.icons.warning
                    color: center.settings.errorColor
                    font.pixelSize: 15
                }

                Text {
                    Layout.fillWidth: true
                    text: center.wifiErrorText(wifi.error)
                    color: center.settings.errorColor
                    font: center.settings.popupSmallFont
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }
        }

        // Quick filter
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 8
            Layout.bottomMargin: 2
            visible: wifi.enabled && wifi.networks.count > 4
            height: 32
            radius: 10
            color: center.settings.controlColor
            border.width: 1
            border.color: wifiSearchField.activeFocus
                ? center.settings.accentColor
                : center.settings.controlBorderColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 4
                spacing: 6

                SbGlyph {
                        theme: center.theme
                    text: center.settings.icons.search
                    color: center.settings.popupTertiaryTextColor
                    font.pixelSize: 14
                }

                TextInput {
                    id: wifiSearchField

                    Layout.fillWidth: true
                    text: center.wifiFilter
                    font: center.settings.popupSmallFont
                    color: center.settings.popupTextColor
                    clip: true
                    selectByMouse: true
                    verticalAlignment: TextInput.AlignVCenter
                    onTextChanged: center.wifiFilter = text

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: qsTr("Filter networks…")
                        color: center.settings.popupTertiaryTextColor
                        font: center.settings.popupSmallFont
                        visible: wifiSearchField.text === ""
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.IBeamCursor
                        onPressed: mouse => {
                            drawer.open(true)
                            mouse.accepted = false
                        }
                    }
                }

                SbIconButton {
                        theme: center.theme
                    visible: center.wifiFilter !== ""
                    glyph: center.settings.icons.cancel
                    iconSize: 12
                    boxSize: 24
                    tip: qsTr("Clear filter")
                    onClicked: {
                        center.wifiFilter = ""
                        wifiSearchField.text = ""
                    }
                }
            }
        }

        // Empty / disabled state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !wifi.enabled || wifi.networks.count === 0

            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - 40, 260)
                spacing: 10

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 48
                    height: 48
                    radius: 24
                    color: center.settings.controlColor

                    SbGlyph {
                        theme: center.theme
                        anchors.centerIn: parent
                        text: !wifi.enabled ? center.settings.icons.networkOffline : center.settings.icons.wifi
                        color: center.settings.popupSecondaryTextColor
                        font.pixelSize: 22
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: !wifi.available
                        ? qsTr("No Wi-Fi adapter detected")
                        : !wifi.enabled
                            ? qsTr("Wi-Fi is turned off")
                            : wifi.scanning
                                ? qsTr("Scanning nearby networks…")
                                : qsTr("No networks found")
                    color: center.settings.popupTextColor
                    font: center.settings.popupCardTitleFont
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: !wifi.available
                        ? qsTr("Check your network hardware or Windows settings.")
                        : !wifi.enabled
                            ? qsTr("Turn on Wi-Fi to view and connect to nearby networks.")
                            : wifi.scanning
                                ? qsTr("This only takes a moment.")
                                : qsTr("Make sure your router is in range and try scanning again.")
                    color: center.settings.popupSecondaryTextColor
                    font: center.settings.popupSmallFont
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: wifi.available && (!wifi.enabled || !wifi.scanning)
                    width: wifiActionBtnLabel.implicitWidth + 28
                    height: 32
                    radius: 16
                    color: wifiActionBtnArea.containsMouse
                        ? Qt.alpha(center.settings.accentColor, 0.88)
                        : center.settings.accentColor
                    scale: wifiActionBtnArea.pressed ? 0.94 : 1

                    Behavior on scale {
                        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: wifiActionBtnLabel

                        anchors.centerIn: parent
                        text: !wifi.enabled ? qsTr("Turn on Wi-Fi") : qsTr("Scan again")
                        color: center.settings.onAccentColor
                        font: center.settings.popupSmallFont
                    }

                    MouseArea {
                        id: wifiActionBtnArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!wifi.enabled) {
                                center.setWifiEnabled(true)
                            } else {
                                wifi.scan()
                            }
                        }
                    }
                }
            }
        }

        // Network list
        Flickable {
            id: wifiScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: wifi.enabled && wifi.networks.count > 0
            clip: true
            contentWidth: width
            contentHeight: wifiColumn.implicitHeight + 16
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            ColumnLayout {
                id: wifiColumn

                x: 10
                y: 8
                width: Math.max(0, wifiScroll.width - 20)
                spacing: 6

                // Connected network hero card
                Repeater {
                    model: wifi.networks

                    delegate: Rectangle {
                        id: connectedNetCard

                        required property string ssid
                        required property bool hidden
                        required property int quality
                        required property bool secured
                        required property bool connected
                        required property bool known
                        required property bool autoConnect

                        readonly property bool noInternet: network.primary.kind === "wifi"
                            && network.primary.connectivity !== "internet"

                        function qualityIcon(): string {
                            const icons = center.settings.icons
                            return quality >= 70 ? icons.wifi : quality >= 40 ? icons.wifi3
                                : quality >= 15 ? icons.wifi2 : icons.wifi1
                        }

                        Layout.fillWidth: true
                        visible: connected
                        implicitHeight: connectedNetRow.implicitHeight + 18
                        radius: 14
                        color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.16 : 0.10)
                        border.width: 1
                        border.color: Qt.alpha(center.settings.accentColor, 0.35)

                        RowLayout {
                            id: connectedNetRow

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                radius: 11
                                color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.24 : 0.16)

                                SbGlyph {
                        theme: center.theme
                                    anchors.centerIn: parent
                                    text: connectedNetCard.qualityIcon()
                                    color: connectedNetCard.noInternet
                                        ? center.settings.errorColor
                                        : center.settings.accentColor
                                    font.pixelSize: 18
                                }

                                SbGlyph {
                        theme: center.theme
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.rightMargin: 3
                                    anchors.bottomMargin: 3
                                    visible: connectedNetCard.secured
                                    text: center.settings.icons.lock
                                    color: center.settings.accentColor
                                    font.pixelSize: 9
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: connectedNetCard.hidden ? qsTr("Hidden network") : connectedNetCard.ssid
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupCardTitleFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: connectedNetCard.noInternet
                                        ? center.settings.errorColor
                                        : center.settings.accentColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: 11
                                    text: (connectedNetCard.noInternet ? qsTr("No internet") : qsTr("Connected"))
                                        + qsTr(" · %1 (%2%)").arg(center.wifiSignalLabel(connectedNetCard.quality)).arg(connectedNetCard.quality)
                                        + (connectedNetCard.secured ? qsTr(" · Secured") : qsTr(" · Open"))
                                }
                            }

                            Rectangle {
                                id: disconnectNetBtn

                                Layout.preferredWidth: disconnectNetLabel.implicitWidth + 18
                                Layout.preferredHeight: 28
                                radius: 14
                                color: disconnectNetArea.containsMouse
                                    ? center.settings.controlHoverColor
                                    : center.settings.controlColor
                                border.width: 1
                                border.color: center.settings.controlBorderColor
                                scale: disconnectNetArea.pressed ? 0.94 : 1

                                Behavior on scale {
                                    NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                }

                                Text {
                                    id: disconnectNetLabel

                                    anchors.centerIn: parent
                                    text: qsTr("Disconnect")
                                    color: center.settings.popupTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: disconnectNetArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: wifi.disconnectNetwork()
                                }
                            }
                        }
                    }
                }

                // Section label for other networks
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.leftMargin: 4
                    text: center.wifiFilter !== ""
                        ? qsTr("MATCHING NETWORKS")
                        : qsTr("AVAILABLE NETWORKS")
                    textFormat: Text.PlainText
                    color: center.settings.popupTertiaryTextColor
                    font: center.settings.popupMetaFont
                }

                // Other networks
                Repeater {
                    model: wifi.networks

                    delegate: Rectangle {
                        id: netRow

                        required property string ssid
                        required property bool hidden
                        required property int quality
                        required property bool secured
                        required property bool connected
                        required property bool known
                        required property bool autoConnect

                        property bool showPassword: false
                        readonly property bool isConnecting: wifi.connecting && wifi.connectingTo === ssid
                        readonly property bool askingPassword: !connected && secured && !known && !hidden && ssid !== "" && center.wifiPasswordSsid === ssid
                        readonly property string displayName: hidden ? qsTr("Hidden network") : ssid
                        readonly property bool matchesFilter: center.wifiFilter.trim() === ""
                            || displayName.toLowerCase().indexOf(center.wifiFilter.trim().toLowerCase()) !== -1

                        function qualityIcon(): string {
                            const icons = center.settings.icons
                            return quality >= 70 ? icons.wifi : quality >= 40 ? icons.wifi3
                                : quality >= 15 ? icons.wifi2 : icons.wifi1
                        }

                        Layout.fillWidth: true
                        visible: !connected && matchesFilter
                        implicitHeight: netColumn.implicitHeight + 14
                        radius: 12
                        color: askingPassword
                            ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.12 : 0.08)
                            : netArea.containsMouse
                                ? center.settings.popupHoverColor
                                : center.settings.popupCardColor
                        border.width: 1
                        border.color: askingPassword
                            ? Qt.alpha(center.settings.accentColor, 0.40)
                            : netArea.containsMouse
                                ? center.settings.controlBorderColor
                                : center.settings.popupCardBorderColor

                        Behavior on color {
                            ColorAnimation { duration: 150 }
                        }

                        MouseArea {
                            id: netArea

                            anchors.fill: parent
                            anchors.bottomMargin: netRow.askingPassword ? passwordDrawer.height + 8 : 0
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !netRow.isConnecting
                            onClicked: {
                                if (netRow.secured && !netRow.known && !netRow.hidden) {
                                    center.wifiPasswordSsid = netRow.askingPassword ? "" : netRow.ssid
                                    if (center.wifiPasswordSsid === netRow.ssid)
                                        drawer.open(true)
                                } else {
                                    wifi.connectTo(netRow.ssid, "", true)
                                }
                            }
                        }

                        ColumnLayout {
                            id: netColumn

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 10
                                    color: center.settings.controlColor

                                    SbGlyph {
                        theme: center.theme
                                        anchors.centerIn: parent
                                        text: netRow.qualityIcon()
                                        color: netRow.isConnecting ? center.settings.accentColor : center.settings.popupTextColor
                                        font.pixelSize: 16
                                    }

                                    SbGlyph {
                        theme: center.theme
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.rightMargin: 2
                                        anchors.bottomMargin: 2
                                        visible: netRow.secured
                                        text: center.settings.icons.lock
                                        color: center.settings.popupSecondaryTextColor
                                        font.pixelSize: 8
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: netRow.displayName
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: netRow.isConnecting ? center.settings.accentColor : center.settings.popupTextColor
                                        font.family: center.settings.popupFont.family
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: netRow.isConnecting ? center.settings.accentColor : center.settings.popupTertiaryTextColor
                                        font.family: center.settings.popupFont.family
                                        font.pixelSize: 11
                                        text: netRow.isConnecting
                                            ? qsTr("Connecting…")
                                            : qsTr("%1 (%2%)").arg(center.wifiSignalLabel(netRow.quality)).arg(netRow.quality)
                                                + (netRow.secured ? qsTr(" · Secured") : qsTr(" · Open"))
                                    }
                                }

                                Rectangle {
                                    visible: !netRow.isConnecting && (netRow.known || netRow.autoConnect)
                                    Layout.preferredWidth: savedTagLabel.implicitWidth + 12
                                    Layout.preferredHeight: 20
                                    radius: 10
                                    color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.16 : 0.10)

                                    Text {
                                        id: savedTagLabel

                                        anchors.centerIn: parent
                                        text: qsTr("Saved")
                                        color: center.settings.accentColor
                                        font: center.settings.popupMetaFont
                                    }
                                }

                                SbIconButton {
                        theme: center.theme
                                    visible: netRow.known && !netRow.isConnecting && !netRow.askingPassword
                                    glyph: center.settings.icons.trash
                                    iconSize: 13
                                    boxSize: 26
                                    tip: qsTr("Forget network")
                                    iconColor: center.settings.popupSecondaryTextColor
                                    onClicked: wifi.forget(netRow.ssid)
                                }

                                SbGlyph {
                        theme: center.theme
                                    visible: !netRow.known && !netRow.isConnecting && !netRow.askingPassword
                                    text: center.settings.icons.chevron
                                    color: center.settings.popupTertiaryTextColor
                                    font.pixelSize: 14
                                }
                            }

                            // Inline password prompt with show/hide & Connect/Cancel
                            ColumnLayout {
                                id: passwordDrawer

                                Layout.fillWidth: true
                                visible: netRow.askingPassword
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    TextField {
                                        id: passwordField

                                        Layout.fillWidth: true
                                        echoMode: netRow.showPassword ? TextInput.Normal : TextInput.Password
                                        placeholderText: qsTr("Enter password")
                                        font: center.settings.popupSmallFont
                                        color: center.settings.popupTextColor
                                        selectByMouse: true
                                        leftPadding: 10
                                        rightPadding: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        onPressed: drawer.open(true)
                                        onAccepted: {
                                            if (text.length > 0 && !netRow.isConnecting)
                                                wifi.connectTo(netRow.ssid, text, true)
                                        }

                                        background: Rectangle {
                                            implicitHeight: 34
                                            radius: 10
                                            color: center.settings.controlColor
                                            border.width: 1
                                            border.color: passwordField.activeFocus
                                                ? center.settings.accentColor
                                                : center.settings.controlBorderColor
                                        }
                                    }

                                    SbIconButton {
                        theme: center.theme
                                        glyph: netRow.showPassword
                                            ? center.settings.icons.visibilityOff
                                            : center.settings.icons.visibility
                                        iconSize: 15
                                        boxSize: 32
                                        cornerRadius: 10
                                        tip: netRow.showPassword ? qsTr("Hide password") : qsTr("Show password")
                                        onClicked: netRow.showPassword = !netRow.showPassword
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 1
                                    }

                                    Rectangle {
                                        width: cancelPwdLabel.implicitWidth + 18
                                        height: 28
                                        radius: 14
                                        color: cancelPwdArea.containsMouse
                                            ? center.settings.controlHoverColor
                                            : center.settings.controlColor
                                        border.width: 1
                                        border.color: center.settings.controlBorderColor
                                        scale: cancelPwdArea.pressed ? 0.94 : 1

                                        Behavior on scale {
                                            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            id: cancelPwdLabel

                                            anchors.centerIn: parent
                                            text: qsTr("Cancel")
                                            color: center.settings.popupSecondaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }

                                        MouseArea {
                                            id: cancelPwdArea

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: center.wifiPasswordSsid = ""
                                        }
                                    }

                                    Rectangle {
                                        readonly property bool canSubmit: passwordField.text.length > 0 && !netRow.isConnecting

                                        width: submitPwdLabel.implicitWidth + 20
                                        height: 28
                                        radius: 14
                                        opacity: canSubmit ? 1 : 0.45
                                        color: submitPwdArea.containsMouse && canSubmit
                                            ? Qt.alpha(center.settings.accentColor, 0.88)
                                            : center.settings.accentColor
                                        scale: submitPwdArea.pressed && canSubmit ? 0.94 : 1

                                        Behavior on scale {
                                            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                        }

                                        Text {
                                            id: submitPwdLabel

                                            anchors.centerIn: parent
                                            text: netRow.isConnecting ? qsTr("Connecting…") : qsTr("Connect")
                                            color: center.settings.onAccentColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                        }

                                        MouseArea {
                                            id: submitPwdArea

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: parent.canSubmit
                                            onClicked: wifi.connectTo(netRow.ssid, passwordField.text, true)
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
