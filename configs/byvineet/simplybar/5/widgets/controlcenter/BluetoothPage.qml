pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Common
import "../bus"

Item {

    required property var center
    required property var pageHost
    required property var bluetooth

    width: pageHost.width
    height: pageHost.height
    clip: true
    visible: opacity > 0.01
    opacity: center.page === "bt" ? 1 : 0
    x: center.page === "bt" ? 0 : 18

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
                boxSize: 34
                cornerRadius: 17
                tip: qsTr("Back")
                onClicked: {
                    center.page = "main"
                    center.btFilter = ""
                }
            }

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 18
                color: center.effectiveBtOn
                    ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.12)
                    : center.settings.controlColor

                SbGlyph {
                        theme: center.theme
                    anchors.centerIn: parent
                    text: !center.effectiveBtOn
                        ? center.settings.icons.bluetoothDisabled
                        : bluetooth.connected.length > 0
                            ? center.settings.icons.bluetoothConnected
                            : center.settings.icons.bluetooth
                    color: center.effectiveBtOn ? center.settings.accentColor : center.settings.popupSecondaryTextColor
                    font.pixelSize: 16
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Bluetooth")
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
                    font.pixelSize: ControlBus.fs(11)
                    text: {
                        if (!center.effectiveBtOn)
                            return qsTr("Turned off")
                        if (bluetooth.busy)
                            return qsTr("Scanning for devices…")
                        if (bluetooth.connected.length === 1)
                            return qsTr("Connected to %1").arg(bluetooth.connected[0])
                        if (bluetooth.connected.length > 1)
                            return qsTr("%1 devices connected").arg(bluetooth.connected.length)
                        return qsTr("On · No devices connected")
                    }
                }
            }

            SbIconButton {
                        theme: center.theme
                enabled: bluetooth.radioOn && !bluetooth.busy
                glyph: center.settings.icons.refresh
                iconSize: 14
                boxSize: 34
                cornerRadius: 17
                tip: qsTr("Scan devices")
                onClicked: bluetooth.scan()
            }

            SbIconButton {
                id: btMore
                theme: center.theme
                glyph: "more_vert"
                iconSize: 15
                boxSize: 34
                cornerRadius: 17
                tip: qsTr("More")
                onClicked: btMenu.openFrom(btMore)

                SbMenu {
                    id: btMenu
                    theme: center.theme
                    actions: [{ value: "settings", label: qsTr("Bluetooth settings"), icon: center.settings.icons.settings }]
                    onPicked: center.openUrl("ms-settings:bluetooth")
                }
            }

            SbPillSwitch {
                        theme: center.theme
                enabled: true
                checked: center.effectiveBtOn
                onToggled: center.setBtEnabled(checked)
            }
        }

        LoadingLine {
            Layout.fillWidth: true
            running: bluetooth.busy || bluetooth.pending !== ""
            trackColor: center.settings.popupDividerColor
        }

        // Error banner
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 8
            visible: bluetooth.error !== ""
            implicitHeight: btErrorRow.implicitHeight + 14
            radius: center.settings.pillRadius
            color: Qt.alpha(center.settings.errorColor, center.theme.dark ? 0.16 : 0.10)
            border.width: 1
            border.color: Qt.alpha(center.settings.errorColor, 0.35)

            RowLayout {
                id: btErrorRow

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
                    font.pixelSize: 14
                }

                Text {
                    Layout.fillWidth: true
                    text: bluetooth.error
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
            visible: bluetooth.radioOn && (bluetooth.devices.count + bluetooth.nearby.count) > 6
            height: 32
            radius: 15
            color: center.settings.controlColor
            border.width: 1
            border.color: btSearchField.activeFocus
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
                    id: btSearchField

                    Layout.fillWidth: true
                    text: center.btFilter
                    font: center.settings.popupSmallFont
                    color: center.settings.popupTextColor
                    clip: true
                    selectByMouse: true
                    verticalAlignment: TextInput.AlignVCenter
                    onTextChanged: center.btFilter = text

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: qsTr("Filter devices…")
                        color: center.settings.popupTertiaryTextColor
                        font: center.settings.popupSmallFont
                        visible: btSearchField.text === ""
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
                    visible: center.btFilter !== ""
                    glyph: center.settings.icons.cancel
                    iconSize: 12
                    boxSize: 24
                    tip: qsTr("Clear filter")
                    onClicked: {
                        center.btFilter = ""
                        btSearchField.text = ""
                    }
                }
            }
        }

        // Empty / disabled state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !bluetooth.radioOn || (bluetooth.devices.count === 0 && bluetooth.nearby.count === 0)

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
                        text: !bluetooth.radioOn
                            ? center.settings.icons.bluetoothDisabled
                            : center.settings.icons.bluetooth
                        color: center.settings.popupSecondaryTextColor
                        font.pixelSize: 22
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: !bluetooth.radioOn
                        ? qsTr("Bluetooth is turned off")
                        : bluetooth.busy
                            ? qsTr("Scanning for devices…")
                            : qsTr("No devices found")
                    color: center.settings.popupTextColor
                    font: center.settings.popupCardTitleFont
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: !bluetooth.radioOn
                        ? qsTr("Turn on Bluetooth to connect to headphones, keyboards, and other devices.")
                        : bluetooth.busy
                            ? qsTr("Make sure your device is in pairing mode.")
                            : qsTr("Put your accessory in pairing mode and scan again.")
                    color: center.settings.popupSecondaryTextColor
                    font: center.settings.popupSmallFont
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !bluetooth.radioOn || !bluetooth.busy
                    width: btActionBtnLabel.implicitWidth + 28
                    height: 32
                    radius: 20
                    color: btActionBtnArea.containsMouse
                        ? Qt.alpha(center.settings.accentColor, 0.88)
                        : center.settings.accentColor
                    scale: btActionBtnArea.pressed ? 0.94 : 1

                    Behavior on scale {
                        NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: btActionBtnLabel

                        anchors.centerIn: parent
                        text: !bluetooth.radioOn ? qsTr("Turn on Bluetooth") : qsTr("Scan for devices")
                        color: center.settings.onAccentColor
                        font: center.settings.popupSmallFont
                    }

                    MouseArea {
                        id: btActionBtnArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!bluetooth.radioOn) {
                                center.setBtEnabled(true)
                            } else {
                                bluetooth.scan()
                            }
                        }
                    }
                }
            }
        }

        // Device lists
        Flickable {
            id: btScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: bluetooth.radioOn && (bluetooth.devices.count > 0 || bluetooth.nearby.count > 0)
            clip: true
            contentWidth: width
            contentHeight: btColumn.implicitHeight + 16
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            ColumnLayout {
                id: btColumn

                // Rises into place as the page slides in
                transform: Translate {
                    y: center.page === "bt" ? 0 : 14
                    Behavior on y { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                }

                x: 10
                y: 8
                width: Math.max(0, btScroll.width - 20)
                spacing: 6

                // Connected devices
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Layout.leftMargin: 4
                    visible: bluetooth.connected.length > 0
                    text: qsTr("Connected")
                    textFormat: Text.PlainText
                    color: center.settings.popupTertiaryTextColor
                    font: center.settings.popupMetaFont
                }

                Repeater {
                    model: bluetooth.devices

                    delegate: Rectangle {
                        id: btConnectedRow

                        required property string address
                        required property string name
                        required property string kind
                        required property bool connected
                        required property bool known
                        required property int battery
                        required property bool canConnect

                        readonly property bool isPending: bluetooth.pending === address
                        readonly property bool matchesFilter: center.btFilter.trim() === ""
                            || name.toLowerCase().indexOf(center.btFilter.trim().toLowerCase()) !== -1

                        Layout.fillWidth: true
                        visible: connected && matchesFilter
                        implicitHeight: btConnContent.implicitHeight + 18
                        radius: 18
                        color: center.settings.popupCardColor
                        border.width: 1
                        border.color: center.settings.popupCardBorderColor

                        RowLayout {
                            id: btConnContent

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                radius: 18
                                color: center.settings.accentColor

                                SbGlyph {
                        theme: center.theme
                                    anchors.centerIn: parent
                                    text: center.bluetoothKindIcon(btConnectedRow.kind)
                                    color: center.settings.onAccentColor
                                    font.pixelSize: 18
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: btConnectedRow.name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupCardTitleFont
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: center.settings.accentColor
                                        font.family: center.settings.popupFont.family
                                        font.pixelSize: ControlBus.fs(11)
                                        text: btConnectedRow.isPending
                                            ? qsTr("Disconnecting…")
                                            : qsTr("Connected · %1").arg(center.bluetoothKindLabel(btConnectedRow.kind))
                                    }

                                    Rectangle {
                                        visible: btConnectedRow.battery >= 0
                                        Layout.preferredWidth: btConnBatRow.implicitWidth + 10
                                        Layout.preferredHeight: 18
                                        radius: 9
                                        color: btConnectedRow.battery <= 20
                                            ? Qt.alpha(center.settings.errorColor, 0.18)
                                            : Qt.alpha(center.settings.popupTextColor, center.theme.dark ? 0.10 : 0.08)

                                        Row {
                                            id: btConnBatRow

                                            anchors.centerIn: parent
                                            spacing: 2

                                            SbGlyph {
                        theme: center.theme
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: btConnectedRow.battery <= 15 ? "battery_0_bar"
                                                    : btConnectedRow.battery <= 35 ? "battery_2_bar"
                                                    : btConnectedRow.battery <= 65 ? "battery_4_bar"
                                                    : btConnectedRow.battery <= 90 ? "battery_6_bar" : "battery_full"
                                                color: btConnectedRow.battery <= 20
                                                    ? center.settings.errorColor
                                                    : center.settings.popupSecondaryTextColor
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: qsTr("%1%").arg(btConnectedRow.battery)
                                                color: btConnectedRow.battery <= 20
                                                    ? center.settings.errorColor
                                                    : center.settings.popupSecondaryTextColor
                                                font: center.settings.popupMetaFont
                                            }
                                        }
                                    }
                                }
                            }

                            SbButton {
                                theme: center.theme
                                enabled: !btConnectedRow.isPending
                                text: btConnectedRow.isPending ? qsTr("Working…") : qsTr("Disconnect")
                                onClicked: bluetooth.disconnectDevice(btConnectedRow.address)
                            }
                        }
                    }
                }

                // Paired and nearby share the space, one at a time
                Rectangle {
                    id: btTabs
                    property int current: 0

                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.preferredHeight: 32
                    radius: 15
                    color: center.settings.popupCardColor
                    border.width: 1
                    border.color: center.settings.popupCardBorderColor

                    SbSlidingHighlight {
                        x: 3 + btTabs.current * width
                        y: 3
                        width: (btTabs.width - 6) / 2
                        height: 26
                        radius: 12
                        color: center.settings.accentColor
                        border.width: 0
                    }

                    Row {
                        x: 3
                        y: 3
                        Repeater {
                            model: [qsTr("Paired"), qsTr("Nearby")]
                            delegate: Text {
                                required property string modelData
                                required property int index
                                width: (btTabs.width - 6) / 2
                                height: 26
                                text: modelData
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: btTabs.current === index ? center.settings.onAccentColor : center.settings.popupSecondaryTextColor
                                font.family: center.settings.popupFont.family
                                font.pixelSize: ControlBus.fs(11)
                                font.weight: Font.DemiBold

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: btTabs.current = parent.index
                                }
                            }
                        }
                    }
                }

                SbEmptyState {
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    visible: btTabs.current === 0 ? bluetooth.devices.count <= bluetooth.connected.length : bluetooth.nearby.count === 0
                    glyph: center.settings.icons.bluetooth
                    title: btTabs.current === 0 ? qsTr("No other paired devices") : qsTr("No devices nearby. Put one in pairing mode and scan.")
                    color: center.settings.popupSecondaryTextColor
                }

                // Paired (disconnected) devices
                

                Repeater {
                    model: bluetooth.devices

                    delegate: Rectangle {
                        id: btRow

                        NumberAnimation on opacity { from: 0; to: 1; duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }

                        required property string address
                        required property string name
                        required property string kind
                        required property bool connected
                        required property bool known
                        required property int battery
                        required property bool canConnect

                        readonly property bool isPending: bluetooth.pending === address
                        readonly property bool matchesFilter: center.btFilter.trim() === ""
                            || name.toLowerCase().indexOf(center.btFilter.trim().toLowerCase()) !== -1

                        Layout.fillWidth: true
                        visible: btTabs.current === 0 && !connected && matchesFilter
                        implicitHeight: btPairedContent.implicitHeight + 14
                        radius: 18
                        color: btArea.containsMouse
                            ? center.settings.popupHoverColor
                            : center.settings.popupCardColor
                        border.width: 1
                        border.color: btArea.containsMouse
                            ? center.settings.controlBorderColor
                            : center.settings.popupCardBorderColor

                        Behavior on color {
                            ColorAnimation { duration: ControlBus.ms(150) }
                        }

                        MouseArea {
                            id: btArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !btRow.isPending
                            onClicked: {
                                if (btRow.canConnect)
                                    bluetooth.connectDevice(btRow.address)
                                else
                                    center.openUrl("ms-settings:bluetooth")
                            }
                        }

                        RowLayout {
                            id: btPairedContent

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 15
                                color: center.settings.controlColor

                                SbGlyph {
                        theme: center.theme
                                    anchors.centerIn: parent
                                    text: center.bluetoothKindIcon(btRow.kind)
                                    color: btRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                    font.pixelSize: 16
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: btRow.name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: btRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(13)
                                    font.weight: Font.Medium
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: btRow.isPending ? center.settings.accentColor : center.settings.popupTertiaryTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(11)
                                    text: btRow.isPending
                                        ? qsTr("Connecting…")
                                        : center.bluetoothKindLabel(btRow.kind)
                                            + (btRow.battery >= 0 ? qsTr(" · %1%").arg(btRow.battery) : "")
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: btConnectLabel.implicitWidth + 16
                                Layout.preferredHeight: 26
                                radius: 13
                                color: btRow.isPending
                                    ? Qt.alpha(center.settings.accentColor, 0.16)
                                    : btArea.containsMouse
                                        ? center.settings.accentColor
                                        : center.settings.controlColor
                                border.width: btArea.containsMouse && !btRow.isPending ? 0 : 1
                                border.color: center.settings.controlBorderColor

                                Text {
                                    id: btConnectLabel

                                    anchors.centerIn: parent
                                    text: btRow.isPending
                                        ? qsTr("Connecting…")
                                        : btRow.canConnect ? qsTr("Connect") : qsTr("Settings")
                                    color: btRow.isPending
                                        ? center.settings.accentColor
                                        : btArea.containsMouse
                                            ? center.settings.onAccentColor
                                            : center.settings.popupSecondaryTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(11)
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }

                // Nearby (unpaired) devices
                

                Repeater {
                    model: bluetooth.nearby

                    delegate: Rectangle {
                        id: nearbyRow

                        NumberAnimation on opacity { from: 0; to: 1; duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }

                        required property string address
                        required property string name
                        required property string kind
                        required property bool connected
                        required property bool known
                        required property int battery
                        required property bool canConnect

                        readonly property bool isPending: bluetooth.pending === address
                        readonly property string displayName: name !== "" ? name : address
                        readonly property bool matchesFilter: center.btFilter.trim() === ""
                            || displayName.toLowerCase().indexOf(center.btFilter.trim().toLowerCase()) !== -1

                        Layout.fillWidth: true
                        visible: btTabs.current === 1 && matchesFilter
                        implicitHeight: btNearbyContent.implicitHeight + 14
                        radius: 18
                        color: nearbyArea.containsMouse
                            ? center.settings.popupHoverColor
                            : center.settings.popupCardColor
                        border.width: 1
                        border.color: nearbyArea.containsMouse
                            ? center.settings.controlBorderColor
                            : center.settings.popupCardBorderColor

                        Behavior on color {
                            ColorAnimation { duration: ControlBus.ms(150) }
                        }

                        MouseArea {
                            id: nearbyArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !nearbyRow.isPending
                            onClicked: {
                                if (nearbyRow.canConnect)
                                    bluetooth.connectDevice(nearbyRow.address)
                                else
                                    center.openUrl("ms-settings:bluetooth")
                            }
                        }

                        RowLayout {
                            id: btNearbyContent

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 15
                                color: center.settings.controlColor

                                SbGlyph {
                        theme: center.theme
                                    anchors.centerIn: parent
                                    text: center.bluetoothKindIcon(nearbyRow.kind)
                                    color: nearbyRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                    font.pixelSize: 16
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: nearbyRow.displayName
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: nearbyRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(13)
                                    font.weight: Font.Medium
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: nearbyRow.isPending ? center.settings.accentColor : center.settings.popupTertiaryTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(11)
                                    text: nearbyRow.isPending
                                        ? qsTr("Pairing…")
                                        : qsTr("Ready to pair · %1").arg(center.bluetoothKindLabel(nearbyRow.kind))
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: pairPillRow.implicitWidth + 14
                                Layout.preferredHeight: 26
                                radius: 13
                                color: nearbyRow.isPending
                                    ? Qt.alpha(center.settings.accentColor, 0.16)
                                    : nearbyArea.containsMouse
                                        ? center.settings.accentColor
                                        : center.settings.controlColor
                                border.width: nearbyArea.containsMouse && !nearbyRow.isPending ? 0 : 1
                                border.color: center.settings.controlBorderColor

                                Row {
                                    id: pairPillRow

                                    anchors.centerIn: parent
                                    spacing: 3

                                    SbGlyph {
                        theme: center.theme
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !nearbyRow.isPending
                                        text: center.settings.icons.plus
                                        color: nearbyArea.containsMouse
                                            ? center.settings.onAccentColor
                                            : center.settings.popupSecondaryTextColor
                                        font.pixelSize: 12
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: nearbyRow.isPending ? qsTr("Pairing…") : qsTr("Pair")
                                        color: nearbyRow.isPending
                                            ? center.settings.accentColor
                                            : nearbyArea.containsMouse
                                                ? center.settings.onAccentColor
                                                : center.settings.popupSecondaryTextColor
                                        font.family: center.settings.popupFont.family
                                        font.pixelSize: ControlBus.fs(11)
                                        font.weight: Font.Medium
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
