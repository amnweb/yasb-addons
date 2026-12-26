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
    id: root
    required property BarBase bar
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property string edge: bar.edge
    readonly property var net: network.primary
    property string subPage: ""
    property string transitionPage: "bluetooth"
    readonly property bool bluetoothPage: subPage === "bluetooth"
    readonly property bool wifiPage: subPage === "wifi"
    function showSubPage(name) { transitionPage = name; subPage = name }

    property string pairingAddress: ""
    property string pairingMessage: ""
    readonly property string pairingScript: decodeURIComponent(Qt.resolvedUrl("pair-device.ps1").toString().replace(/^file:\/\/\//,""))
    function pairDevice(address) {
        if (pairing.running || pairingAddress !== "") return
        if (!/^[0-9a-fA-F:-]{12,17}$/.test(address)) {
            pairingMessage = Strings.tr("Cannot read the device address. Try Windows settings.")
            return
        }
        pairingAddress = address
        pairingMessage = Strings.tr("Waiting for Windows pairing confirmation…")
        pairing.run()
    }
    Process {
        id: pairing
        command: [Environment.value("SystemRoot") + "/System32/WindowsPowerShell/v1.0/powershell.exe","-NoProfile","-NonInteractive","-WindowStyle","Hidden","-ExecutionPolicy","Bypass","-File",root.pairingScript,"-Address",root.pairingAddress]
        shell: false
        interval: 0
        timeout: 80000
        format: "json"
        encoding: "utf-8"
        onFinished: code => {
            const result = pairing.data
            root.pairingMessage = result && result.ok ? Strings.tr("Device paired. Turn it on to connect.") :
                Strings.tr("Pairing did not finish (%1). Try again or use Windows settings.").arg(result?.status || "Windows")
            root.pairingAddress = ""
            if (panel.visible && bt.radioOn) bt.scan()
        }
        onFailed: error => {
            root.pairingAddress = ""
            root.pairingMessage = Strings.tr("Pairing did not finish. Try again or use Windows settings.")
        }
    }
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready
    readonly property bool focusMode: dnd.status === "priority" || dnd.status === "alarms"
    implicitWidth: 26
    implicitHeight: 26
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("Control Center")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    function openSetting(url) {
        Qt.openUrlExternally(url)
        panel.close()
    }
    function togglePopup() {
        if (panel.visible) {
            panel.close()
        } else {
            root.subPage = ""
            panel.place(root, root.edge, theme.popup.gap, "right")
            panel.open()
        }
    }

    AudioOutput { id: audio }
    WindowsTheme { id: windowsAppearance }
    DisplayBrightness {
        id: brightness
        window: root.Window.window
        pollInterval: 2000
    }
    DoNotDisturb { id: dnd }
    BluetoothMonitor { id: bt; watching: panel.visible && root.bluetoothPage }
    NetworkConnections { id: network; signalInterval: 5000 }
    WifiNetworks { id: wifiService; watching: panel.visible && !panel.closing && root.wifiPage }
    // Use YASB's native Windows media-session provider; no separate player polling script.
    NowPlaying { id: player; positionInterval: 1000 }

    Rectangle {
        anchors.centerIn: parent
        width: 27
        height: 27
        radius: 13.5
        color: panel.visible ? Qt.alpha("#ffffff",0.065) : "transparent"
        border.width: 0
        border.color: theme.colors.border
        Text {
            anchors.centerIn: parent
            text: root.useRounded ? "\ue429" : "\ue9e9"
            font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
            font.pixelSize: 17
            color: root.theme.colors.text
        }
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }
    ToolTip {
        visible: hit.containsMouse && !panel.visible
        delay: 450
        text: Strings.tr("Control Center")
    }

    // Desktop rhythm: 16 outer, 12 card, 8 group, 4 micro.
    component GlassTile: Button {
        id: tile
        property real opticalCornerRadius: 18
        required property string glyph
        required property string heading
        required property string detail
        property string accessibleDetail: detail
        property bool isOn: false
        property bool navigation: false
        Accessible.name: heading + ", " + accessibleDetail
        ToolTip.visible: hovered && (tileDetail.truncated || accessibleDetail !== detail)
        ToolTip.text: accessibleDetail
        ToolTip.delay: 500
        Accessible.description: navigation ? Strings.tr("Open settings") : Strings.tr("Toggle setting")
        implicitWidth: 145
        implicitHeight: 72
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: 72
        padding: 10
        leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
        scale: root.reducedMotion ? 1 : (hovered ? 1.015 : 1.0)
        Behavior on scale { NumberAnimation { duration: root.reducedMotion ? 0 : 150; easing.type: Easing.OutCubic } }
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        background: Rectangle {
            radius: 18
            color: tile.down ? Qt.alpha("#ffffff", tile.isOn ? 0.20 : 0.14) : tile.isOn ? Qt.alpha("#ffffff", 0.16) : Qt.alpha("#ffffff", 0.065)
            border.width: tile.visualFocus ? 2 : 1
            border.color: Qt.alpha("#ffffff", tile.visualFocus ? 0.53 : tile.isOn ? 0.30 : 0.10)
            Behavior on color { ColorAnimation { duration: root.reducedMotion ? 0 : 120 } }
        }
        contentItem: RowLayout {
            spacing: 6
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: tile.isOn ? root.theme.colors.accent : Qt.alpha("#ffffff",0.09)
                Text {
                    anchors.centerIn: parent
                    text: tile.glyph
                    font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
                    font.pixelSize: 16
                    color: tile.isOn ? root.theme.colors.textOnAccent : root.theme.colors.text
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 4
                Label {
                    Layout.fillWidth: true
                    text: tile.heading
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: root.theme.colors.text
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                Label {
                    Layout.fillWidth: true
                    id: tileDetail
                text: tile.detail
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.theme.colors.textSecondary
                    font.pixelSize: 11
                }
            }
            Text {
                Layout.preferredWidth: 12
                visible: tile.navigation
                text: root.useRounded ? "\ue5cc" : "\ue76c"
                font.family: root.useRounded ? roundedFont.name : root.theme.popup.iconFont.family
                font.pixelSize: 12
                color: root.theme.colors.textSecondary
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    component LevelCard: Rectangle {
        id: level
        property bool opticalHover: true
        property real opticalCornerRadius: radius
        required property string heading
        required property string glyph
        required property real current
        property bool available: true
        signal levelMoved(real value)
        Layout.fillWidth: true
        implicitHeight: 76
        readonly property Item levelSlider: slider
        radius: 18
        color: Qt.alpha("#ffffff", 0.065)
        border.width: 1
        border.color: Qt.alpha("#ffffff",0.095)
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: level.glyph
                    color: root.theme.colors.text
                    font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
                    font.pixelSize: 14
                }
                Label {
                    text: level.heading
                    color: root.theme.colors.text
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                    Layout.fillWidth: true
                }
                Label {
                    text: level.available ? Math.round(level.current)+"%" : "—"
                    horizontalAlignment: Text.AlignRight
                    color: root.theme.colors.textSecondary
                    font.pixelSize: 12
                }
            }
            Glass.GlassSlider { systemReducedMotion: root.reducedMotion; 
                accent: root.theme.colors.accent
                darkSurface: root.theme.dark
                id: slider
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                Accessible.name: level.heading
                focusPolicy: Qt.StrongFocus
                from: 0; to: 100; stepSize: 1
                enabled: level.available
                value: level.current
                onMoved: level.levelMoved(Math.round(value))
            }
        }
    }

    component CenterAction: Glass.GlassAction { systemReducedMotion: root.reducedMotion; 
        textColor: root.theme.colors.text
        offTextColor: root.theme.colors.textTertiary
        font.family: root.theme.popup.font.family
        font.pixelSize: 12
        opticalKind: "center-action"
        focusPolicy: Qt.StrongFocus
    }

    component MediaAction: CenterAction {
        id: mediaAction
        required property string glyph
        required property string actionName
        Layout.preferredWidth: 32
        Layout.minimumWidth: 32
        Layout.preferredHeight: 32
        padding: 0
        leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
        opticalKind: "media-action"
        opticalCornerRadius: 16
        quiet: !primary
        Accessible.name: actionName
        ToolTip.visible: hovered
        ToolTip.text: actionName
        ToolTip.delay: 500
        contentItem: Text {
            text: mediaAction.glyph
            font.family: root.useRounded ? roundedFont.name : root.theme.popup.iconFont.family
            font.pixelSize: mediaAction.primary ? 19 : 17
            color: mediaAction.enabled ? root.theme.colors.text : root.theme.colors.textTertiary
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component NowPlayingCard: Rectangle {
        id: mediaCard

        property bool opticalHover: true
        property string opticalKind: "media-card"
        property real opticalCornerRadius: radius
        Layout.fillWidth: true
        implicitHeight: 96
        radius: 18
        color: Qt.alpha("#ffffff",0.065)
        border.width: 1
        border.color: Qt.alpha("#ffffff",0.095)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: player.playing ? Strings.tr("Now playing") : Strings.tr("Media")
                    color: root.theme.colors.textSecondary
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                Label {
                    Layout.maximumWidth: 112
                    text: player.appName
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.theme.colors.textTertiary
                    font.pixelSize: 10
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 10
                    color: Qt.alpha("#ffffff",0.09)
                    Text {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: root.useRounded ? "" : ""
                        font.family: root.useRounded ? roundedFont.name : root.theme.popup.iconFont.family
                        font.pixelSize: 21
                        color: root.theme.colors.textSecondary
                    }
                    Image {
                        id: art
                        anchors.fill: parent
                        source: panel.visible && player.available ? player.thumbnail : ""
                        sourceSize: Qt.size(82,82)
                        fillMode: Image.PreserveAspectCrop
                        visible: status === Image.Ready
                        layer.enabled: visible
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: artMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1
                        }
                    }
                    Rectangle {
                        id: artMask
                        anchors.fill: parent
                        radius: parent.radius
                        visible: false
                        layer.enabled: true
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 4
                    Label {
                        Layout.fillWidth: true
                        text: player.title || player.appName || Strings.tr("Media")
                        textFormat: Text.PlainText
                        color: root.theme.colors.text
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.fillWidth: true
                        text: player.artist || player.appName
                        visible: text !== ""
                        textFormat: Text.PlainText
                        color: root.theme.colors.textSecondary
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
                RowLayout {
                    spacing: 4
                    MediaAction {
                        id: previousMedia
                        glyph: root.useRounded ? "" : ""
                        actionName: Strings.tr("Previous")
                        enabled: player.canPrevious
                        onClicked: player.previous()
                    }
                    MediaAction {
                        id: playMedia
                        glyph: player.playing ? (root.useRounded ? "" : "") : (root.useRounded ? "" : "")
                        actionName: player.playing ? Strings.tr("Pause") : Strings.tr("Play")
                        primary: true
                        enabled: player.canPlayPause
                        onClicked: player.playPause()
                    }
                    MediaAction {
                        id: nextMedia
                        glyph: root.useRounded ? "" : ""
                        actionName: Strings.tr("Next")
                        enabled: player.canNext
                        onClicked: player.next()
                    }
                }
            }
        }
    }

    component BluetoothRow: Rectangle {
        id: device
        property bool opticalHover: true
        property real opticalCornerRadius: radius
        required property string address
        required property string name
        required property string kind
        required property bool connected
        required property bool known
        required property bool canConnect
        required property int battery
        readonly property bool working: bt.pending === address || root.pairingAddress === address
        width: parent?.width ?? 0
        height: 64
        radius: 14
        color: Qt.alpha("#ffffff", device.connected ? 0.105 : 0.045)
        border.width: 1
        border.color: Qt.alpha("#ffffff",device.connected ? 0.17 : 0.075)
        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
            Text {
                Layout.preferredWidth: 24
                text: root.useRounded ? ({controller:"\uea28",headphones:"\uf01f",headset:"\uf01f",speaker:"\ue32d",keyboard:"\ue312",mouse:"\ue323",phone:"\uf2db"})[device.kind] || "\ue1a7" : "\ue702"
                font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
                font.pixelSize: 19
                color: device.connected ? root.theme.colors.success : root.theme.colors.text
                horizontalAlignment: Text.AlignHCenter
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 4
                Label { Layout.fillWidth: true; text: device.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13; font.weight: Font.Medium; color: root.theme.colors.text }
                Label { Layout.fillWidth: true; text: device.connected ? Strings.tr("Connected")+(device.battery>=0?"  ·  "+device.battery+"%":"") : device.known ? Strings.tr("Paired") : Strings.tr("Nearby"); color: root.theme.colors.textSecondary; font.pixelSize: 11; elide: Text.ElideRight }
            }
            CenterAction {
                id: actionButton
                Layout.preferredWidth: 88
                Layout.minimumWidth: 88
                Layout.preferredHeight: 36
                padding: 4; leftPadding: 4; rightPadding: 4
                enabled: !device.working && bt.pending === "" && root.pairingAddress === ""
                visible: !device.known || device.canConnect || !device.connected
                text: device.working ? Strings.tr("Wait…") : !device.known ? Strings.tr("Pair") : !device.canConnect ? Strings.tr("Manage") : device.connected ? Strings.tr("Disconnect") : Strings.tr("Connect")
                opticalCornerRadius: 18
                font.pixelSize: 12
                onClicked: {
                    if (!device.known) root.pairDevice(device.address)
                    else if (!device.canConnect) root.openSetting("ms-settings:bluetooth")
                    else if (device.connected) bt.disconnectDevice(device.address)
                    else bt.connectDevice(device.address)
                }
            }
        }
    }

    component BluetoothPage: ColumnLayout {
        id: btPage

        spacing: 8
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            spacing: 8
            CenterAction {
                id: backButton
                Layout.preferredWidth: 36; Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                opticalCornerRadius: 18
                contentItem: Text { text: root.useRounded?"\ue5c4":"\ue72b"; font.family: root.useRounded?roundedFont.name:root.theme.bar.iconFont.family; font.pixelSize: 17; color: root.theme.colors.text; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                Accessible.name: Strings.tr("Back")
                onClicked: root.subPage = ""
            }
            Label { id: btTitle; Layout.fillWidth: true; Layout.preferredHeight: 36; Layout.alignment: Qt.AlignVCenter; verticalAlignment: Text.AlignVCenter; text: "Bluetooth"; font.pixelSize: 20; font.weight: Font.DemiBold; color: root.theme.colors.text }
            Switch {
                id: radioSwitch
                focusPolicy: Qt.StrongFocus
                Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                checked: bt.radioOn
                Accessible.name: "Bluetooth"
                onToggled: { bt.setRadio(checked); checked = Qt.binding(() => bt.radioOn) }
            }
        }
        LoadingLine { Layout.fillWidth: true; running: bt.busy || bt.pending !== "" || pairing.running; trackColor: root.theme.colors.divider }
        Label { Layout.fillWidth: true; visible: bt.error !== ""; text: bt.error; textFormat: Text.PlainText; wrapMode: Text.WordWrap; color: root.theme.colors.critical; font.pixelSize: 11 }
        Label { Layout.fillWidth: true; visible: root.pairingMessage !== ""; text: root.pairingMessage; wrapMode: Text.WordWrap; color: root.theme.colors.textSecondary; font.pixelSize: 11 }
        Label {
            Layout.fillWidth: true
            visible: !deviceList.visible
            text: !bt.radioOn ? Strings.tr("Bluetooth is off") : bt.busy ? Strings.tr("Searching for devices…") : Strings.tr("No devices found yet.")
            color: root.theme.colors.textSecondary
            horizontalAlignment: Text.AlignHCenter
            topPadding: 16; bottomPadding: 16
        }
        Flickable {
            id: deviceList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(315,deviceSections.implicitHeight)
            visible: bt.radioOn && bt.devices.count+bt.nearby.count > 0
            clip: true
            contentHeight: deviceSections.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column {
                id: deviceSections
                width: deviceList.width
                spacing: 4
                Label { visible: bt.devices.count>0; text: Strings.tr("MY DEVICES"); topPadding: 3; bottomPadding: 3; color: root.theme.colors.textSecondary; font.pixelSize: 10; font.letterSpacing: 1 }
                Repeater { model: bt.devices; delegate: BluetoothRow {} }
                Label { visible: bt.nearby.count>0; text: Strings.tr("NEARBY"); topPadding: 7; bottomPadding: 3; color: root.theme.colors.textSecondary; font.pixelSize: 10; font.letterSpacing: 1 }
                Repeater { model: bt.nearby; delegate: BluetoothRow {} }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CenterAction { id: scanButton; Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1; Layout.preferredHeight: 36; text: Strings.tr("Scan"); enabled: bt.radioOn && !bt.busy && !pairing.running; onClicked: bt.scan() }
            CenterAction { id: settingsButton; Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1; Layout.preferredHeight: 36; text: Strings.tr("Windows settings"); onClicked: root.openSetting("ms-settings:bluetooth") }
        }
        Label { Layout.fillWidth: true; text: Strings.tr("Put your device in pairing mode, then choose Scan."); wrapMode: Text.WordWrap; color: root.theme.colors.textTertiary; font.pixelSize: 11 }
    }
    BackdropPopup {
        id: panel
        property real reveal: 0
        property real expansion: 0
        title: Strings.tr("Control Center")
        width: 362
        height: Math.min(panelContent.implicitHeight + 32, viewport.limit)
        anchor: root
        theme: root.theme
        font: root.theme.popup.font
        backdropItem: surface
        enter: ParallelAnimation {
            NumberAnimation { target: panel; property: "reveal"; to: 1; duration: root.reducedMotion ? 0 : 195; easing.type: Easing.OutCubic }
            NumberAnimation { target: panel; property: "expansion"; to: 1; duration: root.reducedMotion ? 0 : 310; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
        }
        exit: ParallelAnimation {
            NumberAnimation { target: panel; property: "reveal"; to: 0; duration: root.reducedMotion ? 0 : 170; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "expansion"; to: 0; duration: root.reducedMotion ? 0 : 170; easing.type: Easing.InCubic }
            onFinished: panel.hide()
        }
        onClosingChanged: {
            if (!closing && !visible) { reveal = 0; expansion = 0 }
        }
        Rectangle {
            id: surface
            anchors.fill: parent
            radius: root.theme.popup.radius
            color: root.theme.popup.background
            border.width: 1
            border.color: root.theme.popup.border
            opacity: panel.reveal
            scale: 0.82 + 0.18*panel.expansion
            transformOrigin: Item.TopRight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                color: "transparent"
                radius: surface.radius-1
                border.width: 1
                border.color: Qt.alpha("#ffffff",0.06)
            }
            Glass.PopupViewport {
                id: viewport
                trigger: root
                gap: root.theme.popup.gap
                contentHeight: panelContent.implicitHeight + 32
                Connections {
                    target: root
                    function onSubPageChanged() { viewport.contentY = 0 }
                }
                Item {
                    id: panelContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    property real pageProgress: root.subPage !== "" ? 1 : 0
                    Behavior on pageProgress {
                        enabled: panel.visible && !panel.opening
                        NumberAnimation { duration: root.reducedMotion ? 0 : 290; easing.type: Easing.OutCubic }
                    }
                    implicitHeight: mainContent.implicitHeight*(1-pageProgress)+(root.transitionPage === "wifi" ? wifiContent.implicitHeight : bluetoothContent.implicitHeight)*pageProgress
                    height: implicitHeight
                    clip: true
                    BluetoothPage {
                        id: bluetoothContent
                        width: parent.width
                        x: (1-panelContent.pageProgress)*24
                        opacity: panelContent.pageProgress
                        visible: opacity>0.001 && root.transitionPage === "bluetooth"
                        enabled: root.bluetoothPage
                    }
                    WifiPage {
                        systemReducedMotion: root.reducedMotion
                        id: wifiContent
                        width: parent.width
                        x: (1-panelContent.pageProgress)*24
                        opacity: panelContent.pageProgress
                        visible: opacity>0.001 && root.transitionPage === "wifi"
                        enabled: root.wifiPage
                        theme: root.theme
                        wifi: wifiService
                        primary: root.net
                        pageActive: panel.visible && !panel.closing && root.wifiPage
                        iconFamily: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family
                        roundedIcons: root.useRounded
                        onBack: root.subPage = ""
                        onOpenSettings: url => root.openSetting(url)
                    }
                    ColumnLayout {
                        id: mainContent
                        width: parent.width
                        x: -24*panelContent.pageProgress
                        opacity: 1-panelContent.pageProgress
                        visible: opacity>0.001
                        enabled: root.subPage === ""
                        spacing: 8
                    RowLayout {
                        id: homeHeader
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        spacing: 8
                        Label {
                            id: homeTitle
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
                            text: Strings.tr("Control Center")
                            color: root.theme.colors.text
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                        }
                        CenterAction {
                            id: homeGear
                            Layout.preferredWidth: 36; Layout.preferredHeight: 36
                            Layout.alignment: Qt.AlignVCenter
                            padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                            opticalCornerRadius: 18
                            contentItem: Text { text: root.useRounded ? "\ue8b8" : "\ue713"; font.family: root.useRounded ? roundedFont.name : root.theme.bar.iconFont.family; font.pixelSize: 16; color: root.theme.colors.text; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                            Accessible.name: Strings.tr("Windows settings")
                            ToolTip.visible: hovered
                            ToolTip.text: Strings.tr("Windows settings")
                            ToolTip.delay: 500
                            onClicked: root.openSetting("ms-settings:")
                        }
                    }
                    GridLayout {
                        id: tileGrid
                        columns: 2
                        uniformCellWidths: true
                        uniformCellHeights: true
                        columnSpacing: 8
                        rowSpacing: 8
                        Layout.fillWidth: true
                        GlassTile {
                            glyph: root.useRounded ? (root.net.kind === "ethernet" ? "\ueb2f" : "\ue63e") : (root.net.kind === "ethernet" ? "\ue839" : "\ue701")
                            id: networkTile; navigation: true; heading: root.net.kind === "wifi" ? Strings.tr("Wi-Fi") : Strings.tr("Network")
                            detail: root.net.kind === "wifi" ? (root.net.ssid || (root.net.connectivity === "internet" ? Strings.tr("Connected") : root.net.connectivity === "constrained" ? Strings.tr("Sign in") : root.net.connectivity === "local" ? Strings.tr("Local only") : Strings.tr("Not connected"))) : root.net.kind === "ethernet" ? "Ethernet" : root.net.kind === "none" ? Strings.tr("Not connected") : Strings.tr("Settings")
                                accessibleDetail: root.net.kind === "wifi" ? (root.net.ssid || "") + (root.net.ssid ? " · " : "") + (root.net.connectivity === "internet" ? Strings.tr("Connected") : root.net.connectivity === "constrained" ? Strings.tr("Sign-in required") : root.net.connectivity === "local" ? Strings.tr("Local network only") : Strings.tr("Not connected")) : detail
                            isOn: root.net.kind !== "none"
                            onClicked: root.showSubPage("wifi")
                        }
                        GlassTile {
                            glyph: root.useRounded ? (bt.radioOn ? "\ue1a7" : "\ue1a9") : "\ue702"; id: bluetoothTile; navigation: true; heading: "Bluetooth"; detail: !bt.radioOn ? Strings.tr("Off") : bt.connected.length > 0 ? Strings.tr("%1 connected").arg(bt.connected.length) : Strings.tr("Devices")
                            isOn: bt.radioOn
                            onClicked: root.showSubPage("bluetooth")
                        }
                        GlassTile {
                            glyph: root.useRounded ? "\uf08f" : "\uf4bd"; id: focusTile; heading: Strings.tr("Do not disturb")
                            detail: !dnd.available ? Strings.tr("Unavailable") : root.focusMode ? Strings.tr("On") : Strings.tr("Off")
                            isOn: root.focusMode
                            enabled: dnd.available
                            onClicked: dnd.toggle("priority")
                        }
                        GlassTile {
                            glyph: root.useRounded ? (windowsAppearance.dark ? "\ue51c" : "\ue518") : (windowsAppearance.dark ? "\ue708" : "\ue706")
                            id: appearanceTile; heading: Strings.tr("Appearance")
                            detail: windowsAppearance.dark ? Strings.tr("Dark mode") : Strings.tr("Light mode")
                            isOn: windowsAppearance.dark
                            onClicked: if (panel.visible && !panel.closing && root.subPage === "") windowsAppearance.toggle()
                        }
                    }
                    LevelCard { id: volumeCard; heading: Strings.tr("Volume"); glyph: root.useRounded ? "\ue050" : "\ue767"; current: audio.volume; available: audio.available; onLevelMoved: value => audio.setVolume(value) }
                    LevelCard { id: brightnessCard; heading: Strings.tr("Brightness"); glyph: root.useRounded ? "\ue518" : "\ue706"; current: brightness.brightness; available: brightness.available; onLevelMoved: value => brightness.setBrightness(value) }
                    NowPlayingCard {
                        id: nowCard
                        visible: player.available
                        enabled: player.available

                    }
                    }
                }
            }
            Glass.PopupLight { systemReducedMotion: root.reducedMotion; }
        }
    }

}



