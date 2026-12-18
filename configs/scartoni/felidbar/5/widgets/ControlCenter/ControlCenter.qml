pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"
import "../Bluetooth"
import "../Displays" as Displays
import "../Displays/displays-logic.js" as DisplayLogic

Item {
    id: center

    component Icons: QtObject {
        property string settings
        property string power
        // The arrow on a tile that opens its page in Windows Settings
        property string chevron
        property string wifi
        property string ethernet
        property string bluetooth
        property string microphone
        property string microphoneOff
        property string volumeMuted
        property string previous
        property string play
        property string pause
        property string next
        // The button at the end of a slider that picks its screen or device
        property string sourceSelector
    }

    component Settings: QtObject {
        required property Theme theme

        property string icon: "\udb80\udd1b"
        property int iconSize: 20
        property color textColor: theme.colors.accent
        property font iconFont
        iconFont.family: "JetBrainsMono NFP"
        iconFont.weight: theme.bar.iconFont.weight
        // Hotkey that opens the popup, such as "alt+shift+c"
        property string hotkey: ""
        // A button at the end of the brightness, volume and microphone sliders that picks the screen or device
        property bool sourceSelector: true
        property bool showBrightness: true
        readonly property Icons icons: Icons {
            settings: "\ue8b8"
            power: "\uf8c7"
            chevron: "\ue5cc"
            wifi: "\ue63e"
            ethernet: "\ueb2f"
            bluetooth: "\ue1a7"
            microphone: "\ue31d"
            microphoneOff: "\ue02b"
            volumeMuted: "\ue04f"
            previous: "\ue045"
            play: "\ue037"
            pause: "\ue034"
            next: "\ue044"
            sourceSelector: "\ue5d7"
        }
        property int popupWidth: 394
        readonly property int tileHeight: 70
        readonly property int tileGap: 8
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupCardColor: theme.colors.card
        property color errorColor: theme.colors.critical
        property real popupRadius: 28
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color controlHoverColor: theme.colors.controlHover
        // A tile that is on, the sliders and the loading line
        property color accentColor: theme.colors.accent
        property color onAccentColor: theme.colors.textOnAccent
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        // Your name in the header, and the tiles' and the media's titles
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 13
        popupTitleFont.weight: Font.DemiBold
        property font headingFont
        headingFont.family: theme.popup.font.family
        headingFont.pixelSize: 21
        headingFont.weight: Font.DemiBold
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    component PanelText: Text {
        textFormat: Text.PlainText
        color: center.settings.popupTextColor
        font: center.settings.popupFont
    }

    function tr(key: string): string {
        return ColorSchemes.translate("controlCenter." + key)
    }

    function tonal(base: color, tint: color, amount: real): color {
        return Qt.tint(Qt.rgba(base.r, base.g, base.b, 1), Qt.alpha(tint, amount))
    }

    component Glyph: Text {
        color: center.settings.popupTextColor
        font.family: center.settings.popupIconFont.family
        font.weight: center.settings.popupIconFont.weight
        font.variableAxes: center.settings.popupIconFont.variableAxes
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    component ToneButton: Button {
        id: control

        property string glyph: ""
        property string hint: ""
        property bool selected: false
        property color tone: center.settings.accentColor
        property real restRadius: height / 2
        property int glyphSize: 16

        readonly property color ink: selected ? center.settings.onAccentColor : center.settings.popupTextColor

        implicitWidth: Math.max(36, implicitContentWidth + leftPadding + rightPadding)
        implicitHeight: 36
        leftPadding: text ? 10 : 0
        rightPadding: leftPadding
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.42
        Accessible.name: hint || text

        background: Rectangle {
            radius: control.down ? 11 : control.restRadius
            color: control.selected ? control.tone : control.hovered || control.down
                ? center.settings.controlHoverColor : center.settings.popupCardColor
            border.width: control.visualFocus ? 1 : 0
            border.color: control.ink
            Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        contentItem: Item {
            implicitWidth: buttonContent.implicitWidth
            implicitHeight: buttonContent.implicitHeight
            RowLayout {
                id: buttonContent

                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width)
                spacing: 6
                Glyph {
                    visible: control.glyph !== ""
                    text: control.glyph
                    color: control.ink
                    font.pixelSize: control.glyphSize
                    Accessible.ignored: true
                }
                PanelText {
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    visible: control.text !== ""
                    text: control.text
                    color: control.ink
                    font: control.selected ? center.settings.popupTitleFont : center.settings.popupFont
                    elide: Text.ElideRight
                }
            }
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component QuickTile: Rectangle {
        id: tile

        required property string heading
        required property string glyph
        required property string detail
        property string accessibleHeading: heading
        property color tone: center.settings.accentColor
        property string settingsPage: ""
        property bool highlighted: false
        property bool drillDown: false
        property bool toggleable: false
        property bool available: true
        signal triggered(bool keyboardFocus)

        readonly property color ink: highlighted ? center.settings.onAccentColor
            : available ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: center.settings.tileHeight
        radius: 17
        color: highlighted ? tone : (main.enabled && main.hovered) || (open.visible && open.hovered)
                ? center.tileHoverFill : center.tileIdleFill
        Behavior on color { ColorAnimation { duration: 160 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 2

            Button {
                id: main
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                enabled: tile.available
                leftPadding: 5
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
                Accessible.role: tile.toggleable ? Accessible.CheckBox : Accessible.Button
                Accessible.checked: tile.toggleable && tile.highlighted
                Accessible.name: `${tile.accessibleHeading}, ${tile.detail}`
                onClicked: tile.triggered(main.visualFocus)

                background: Rectangle {
                    radius: 14
                    color: "transparent"
                    border.width: main.visualFocus ? 1 : 0
                    border.color: tile.ink
                }
                contentItem: RowLayout {
                    spacing: 9
                    Glyph {
                        Layout.preferredWidth: 28
                        text: tile.glyph
                        font.pixelSize: 24
                        color: tile.ink
                        Accessible.ignored: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        PanelText {
                            Layout.fillWidth: true
                            text: tile.heading
                            color: tile.ink
                            font: center.settings.popupTitleFont
                            elide: Text.ElideRight
                        }
                        PanelText {
                            Layout.fillWidth: true
                            text: tile.detail
                            color: tile.highlighted ? tile.ink : center.settings.popupSecondaryTextColor
                            font: center.settings.popupSmallFont
                            elide: Text.ElideRight
                        }
                    }
                    Glyph {
                        visible: tile.drillDown && tile.available
                        text: center.settings.icons.chevron
                        color: tile.ink
                        font.pixelSize: 12
                        Accessible.ignored: true
                    }
                }
                HoverHandler {
                    enabled: main.enabled
                    cursorShape: Qt.PointingHandCursor
                }
            }

            Button {
                id: open
                visible: tile.settingsPage !== ""
                Layout.preferredWidth: 24
                implicitHeight: 36
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
                Accessible.name: ColorSchemes.translate("controlCenter.settings").arg(tile.heading)
                onClicked: center.openUrl(tile.settingsPage)

                background: Rectangle {
                    radius: 11
                    color: open.hovered || open.down ? center.tonal(tile.color, tile.ink, 0.14) : tile.color
                    border.width: open.visualFocus ? 1 : 0
                    border.color: tile.ink
                }
                contentItem: Glyph {
                    text: center.settings.icons.chevron
                    color: tile.ink
                    font.pixelSize: 13
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }

    component LevelControl: GridLayout {
        id: level

        required property string heading
        required property int value
        property string detail: ""
        property string muteGlyph: ""
        property string muteHint: ""
        property string selectorHint: ""
        property bool available: true
        property bool muted: false
        property bool wheelAdjustable: false
        property color tone: center.settings.accentColor
        signal levelMoved(int value)
        signal wheelAdjusted(real delta)
        signal muteClicked()
        signal selectorClicked(Item button)

        Layout.fillWidth: true
        columns: 2
        rowSpacing: 2
        columnSpacing: 9

        ToneButton {
            visible: level.muteGlyph !== ""
            Layout.rowSpan: 2
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44
            restRadius: 14
            glyphSize: 22
            enabled: level.available
            glyph: level.muteGlyph
            hint: level.muteHint
            selected: level.muted
            tone: level.tone
            Accessible.checkable: true
            Accessible.checked: level.muted
            onClicked: level.muteClicked()

            AudioWheel {
                enabled: level.wheelAdjustable && level.available
                onAdjust: delta => level.wheelAdjusted(delta)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.columnSpan: level.muteGlyph === "" ? 2 : 1
            spacing: 8
            PanelText {
                text: level.heading
                font: center.settings.popupTitleFont
            }
            PanelText {
                Layout.fillWidth: true
                text: level.detail
                elide: Text.ElideRight
                color: center.settings.popupSecondaryTextColor
                font: center.settings.popupSmallFont
            }
            PanelText {
                text: level.available ? ColorSchemes.translate("format.percent").arg(Math.round(slider.value)) : "—"
                color: level.available && !level.muted ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor
                font: center.settings.popupTitleFont
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.columnSpan: level.muteGlyph === "" ? 2 : 1
            spacing: 8

            Slider {
                id: slider
                Layout.fillWidth: true
                enabled: level.available
                value: Math.max(0, level.value)
                from: 0
                to: 100
                stepSize: 1
                implicitHeight: 34
                leftPadding: 2
                rightPadding: 2
                topPadding: 0
                bottomPadding: 0
                opacity: enabled ? 1 : 0.4
                wheelEnabled: false
                Accessible.name: level.heading
                onMoved: level.levelMoved(Math.round(value))

                background: Item {
                    id: track

                    x: slider.leftPadding
                    y: (slider.height - height) / 2
                    width: slider.availableWidth
                    height: 12
                    readonly property real split: slider.handle.x + slider.handle.width / 2 - x

                    Rectangle {
                        width: track.width
                        height: parent.height
                        radius: height / 2
                        color: center.tonal(center.settings.popupCardColor, center.settings.popupTextColor, 0.16)
                    }
                    Rectangle {
                        width: track.split
                        height: parent.height
                        radius: height / 2
                        color: level.muted ? center.settings.popupSecondaryTextColor : level.tone
                    }
                }

                handle: Rectangle {
                    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                    y: (slider.height - height) / 2
                    width: slider.pressed ? 20 : 18
                    height: width
                    radius: width / 2
                    color: level.muted ? center.settings.popupSecondaryTextColor : level.tone
                    border.width: slider.visualFocus ? 2 : 1
                    border.color: slider.visualFocus ? center.settings.popupTextColor : center.settings.popupCardColor
                    Behavior on x {
                        enabled: popup.visible && !slider.pressed
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                }
                AudioWheel {
                    enabled: level.wheelAdjustable && slider.enabled && !slider.pressed
                    onAdjust: delta => level.wheelAdjusted(delta)
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }

            ToneButton {
                id: selector
                visible: center.settings.sourceSelector && level.selectorHint !== ""
                glyph: center.settings.icons.sourceSelector
                hint: level.selectorHint
                onClicked: level.selectorClicked(selector)
            }
        }
    }

    component DetailRow: Button {
        id: detailRow
        property string detail: ""
        property string glyph: ""
        property bool selected: false
        property string actionLabel: ""
        property bool externalAction: false

        Layout.fillWidth: true
        implicitHeight: detail ? 46 : 39
        leftPadding: 11
        rightPadding: 11
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.62
        Accessible.name: detail ? `${text}, ${detail}` : text

        background: Rectangle {
            radius: detailRow.selected ? 17 : 11
            color: detailRow.hovered || detailRow.down ? center.settings.controlHoverColor
                : detailRow.selected ? center.tonal(center.settings.popupCardColor, center.settings.accentColor, 0.22)
                : center.settings.popupCardColor
            border.width: detailRow.visualFocus ? 2 : 0
            border.color: center.settings.accentColor
        }
        contentItem: RowLayout {
            spacing: 8
            Glyph {
                visible: detailRow.glyph !== ""
                text: detailRow.glyph
                color: center.settings.accentColor
                Accessible.ignored: true
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                PanelText {
                    Layout.fillWidth: true
                    text: detailRow.text
                    font: center.settings.popupTitleFont
                    elide: Text.ElideRight
                }
                PanelText {
                    Layout.fillWidth: true
                    visible: detailRow.detail !== ""
                    text: detailRow.detail
                    color: center.settings.popupSecondaryTextColor
                    font: center.settings.popupSmallFont
                    elide: Text.ElideRight
                }
            }
            Glyph {
                visible: detailRow.externalAction || (detailRow.selected && !detailRow.actionLabel)
                text: detailRow.externalAction ? "\ue89e" : "\ue5ca"
                color: center.settings.accentColor
                Accessible.ignored: true
            }
            PanelText {
                visible: detailRow.actionLabel !== ""
                text: detailRow.actionLabel
                font: center.settings.popupSmallFont
                Accessible.ignored: true
            }
        }
    }

    component BluetoothDevice: DetailRow {
        id: device

        required property string address
        required property string name
        required property string kind
        required property bool connected
        required property bool known
        required property int battery
        required property var profiles
        required property bool canConnect

        readonly property string statusText: BluetoothState.deviceStatus(address, connected, known, profiles)
        readonly property bool pending: center.bluetooth.pending === address
        readonly property string actionKey: BluetoothState.actionKey(connected, known, canConnect)
        text: name
        detail: known && !canConnect ? `${statusText} · ${ColorSchemes.translate("bluetooth.connectionUnavailable")}`
            : device.battery >= 0 ? `${statusText} · ${ColorSchemes.translate("format.percent").arg(device.battery)}` : statusText
        glyph: BluetoothState.deviceIcons[kind] ?? BluetoothState.deviceIcons.generic
        selected: connected
        enabled: center.bluetooth.radioOn && !pending && (!known || canConnect) && !BluetoothState.working
        actionLabel: known && !canConnect ? "" : ColorSchemes.translate("bluetooth." + actionKey)
        Accessible.name: actionLabel ? `${actionLabel}: ${text}, ${detail}` : `${text}, ${detail}`
        onClicked: {
            if (!known)
                center.pairing.start(address, name, center)
            else
                BluetoothState.activateDevice(address, connected, known, canConnect, null)
        }
        onActiveFocusChanged: {
            if (activeFocus)
                popup.revealControl(device)
        }
    }

    component PairingField: TextField {
        id: field

        Layout.fillWidth: true
        implicitHeight: 38
        leftPadding: 11
        rightPadding: 11
        maximumLength: 256
        font: center.settings.popupFont
        color: center.settings.popupTextColor
        placeholderTextColor: center.settings.popupSecondaryTextColor
        selectByMouse: true
        Accessible.name: placeholderText
        background: Rectangle {
            radius: 11
            color: center.settings.popupCardColor
            border.width: field.activeFocus ? 1 : 0
            border.color: center.settings.accentColor
        }
    }

    component PageNote: PanelText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: center.settings.popupSecondaryTextColor
        font: center.settings.popupSmallFont
    }

    component PanelMenu: Menu {
        property int separators: 0
        popupType: Popup.Item
        width: Math.min(326, surface.width - 16)
        height: Math.min(12 + Math.max(0, count * 40 - 2 - separators * 28), Math.max(0, surface.height - 16))
        padding: 6
        spacing: 2
        topInset: 0
        leftInset: 0
        rightInset: 0
        bottomInset: 0
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            radius: 17
            color: center.settings.popupCardColor
            border.width: (center.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: center.theme.colors.cardBorder
        }
    }

    component MenuOption: MenuItem {
        id: option
        property bool current: false
        property bool warning: false
        property string trailingGlyph: current ? "\ue668" : ""
        readonly property color ink: warning ? center.settings.errorColor
            : current ? center.settings.accentColor : center.settings.popupTextColor

        implicitHeight: 36
        height: implicitHeight
        leftPadding: 10
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        Accessible.checked: current

        contentItem: RowLayout {
            spacing: 6
            PanelText {
                Layout.fillWidth: true
                text: option.text
                color: option.ink
                elide: Text.ElideRight
            }
            Glyph {
                visible: option.trailingGlyph !== ""
                text: option.trailingGlyph
                color: option.ink
                font.pixelSize: 13
            }
        }
        background: Rectangle {
            radius: 10
            color: option.highlighted ? center.settings.controlHoverColor : "transparent"
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component PowerChoice: Button {
        id: choice

        required property string heading
        required property var options
        required property string selectedId
        property string placeholder: ColorSchemes.translate("common.unavailable")
        signal selected(string id)

        Layout.fillWidth: true
        implicitHeight: 55
        leftPadding: 12
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        enabled: !center.powerBusy && options.length > 0
        readonly property string selection: options.find(option => option.id === selectedId)?.name ?? placeholder
        Accessible.name: `${heading}, ${selection}`
        onClicked: {
            choiceMenu.owner = choice
            Qt.callLater(() => { if (popup.visible && choice.visible) center.toggleMenu(choiceMenu, choice) })
        }
        onActiveFocusChanged: {
            if (activeFocus)
                popup.revealControl(choice)
        }

        background: Rectangle {
            radius: 15
            color: choice.hovered ? center.settings.controlHoverColor : center.settings.popupCardColor
            border.width: choice.visualFocus ? 1 : 0
            border.color: center.settings.accentColor
        }
        contentItem: RowLayout {
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                PanelText {
                    Layout.fillWidth: true
                    text: choice.heading
                    color: center.settings.popupSecondaryTextColor
                    font: center.settings.popupSmallFont
                    elide: Text.ElideRight
                }
                PanelText {
                    Layout.fillWidth: true
                    text: choice.selection
                    font: center.settings.popupTitleFont
                    elide: Text.ElideRight
                }
            }
            Glyph {
                visible: choice.enabled
                text: "\ue5cf"
                font.pixelSize: 12
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: center.theme
    }
    // Bring low-contrast tile surfaces forward while preserving palettes that already separate them.
    readonly property bool liftTileSurfaces: ((theme as Themes.FelidbarTheme)?.contrastRatio(settings.popupCardColor, surface.color) ?? 1.2) < 1.2
    readonly property color tileIdleFill: liftTileSurfaces
        ? tonal(settings.popupCardColor, settings.popupTextColor, 0.08) : settings.popupCardColor
    readonly property color tileHoverFill: liftTileSurfaces
        ? tonal(settings.controlHoverColor, settings.popupTextColor, 0.12) : settings.controlHoverColor

    readonly property string edge: bar.edge
    readonly property string activePlanId: PowerPlans.activeId
    readonly property string planPlaceholder: tr(PowerPlans.loading ? "loading" : "noPlanAvailable")
    readonly property bool powerBusy: PowerPlans.loading || PowerModes.loading
    // The plan the power modes were read for; they belong to the active plan
    property string modesPlanId: ""
    property bool refreshModesPending: false
    property int brightnessMonitor: 0
    property var brightnessTargets: []
    readonly property var brightnessTarget: brightnessTargets.find(item => item.monitor === brightnessMonitor)
        ?? brightnessTargets[0] ?? null
    readonly property var monitors: DisplayLogic.monitorsOf(Displays.DisplaysState.state)
    readonly property var displayMonitors: monitors.filter(monitor => monitor.active && monitor.display)
    readonly property var hdrMonitors: displayMonitors.filter(monitor => monitor.display.hdrSupported)
    readonly property bool hdrActive: hdrMonitors.some(monitor => monitor.display.hdrOn)
    readonly property var mainDisplay: DisplayLogic.mainMonitor(Displays.DisplaysState.state)?.display ?? null
    readonly property var projectionModes: [
        { id: "pc", label: tr("projectPc") }, { id: "clone", label: tr("projectClone") },
        { id: "extend", label: tr("projectExtend") }, { id: "second", label: tr("projectSecond") }
    ]
    readonly property var focusModes: [
        { id: "disabled", label: ColorSchemes.translate("common.disabled") },
        { id: "priority", label: tr("priorityOnly") }, { id: "alarms", label: tr("alarmsOnly") }
    ]
    readonly property string focusLabel: focusModes.find(mode => mode.id === dnd.status)?.label
        ?? ColorSchemes.translate("common.unavailable")
    readonly property var connectivityTiles: ["airplane", "hotspot", "vpn"]
    readonly property string windowsDetail: tr("openInWindows")
    readonly property string unavailableDetail: ColorSchemes.translate("common.unavailable")
    readonly property var hotspotState: quickTiles.state?.hotspot ?? null
    readonly property bool hotspotOn: hotspotState?.state === "On"
    readonly property bool hotspotReady: hotspotOn || hotspotState?.state === "Off"
    readonly property string hotspotDetail: hotspotReady ? powerState(hotspotOn)
        : !hotspotState || hotspotState.state === "InTransition" ? tr("checking")
        : hotspotState.reason === "noConnection" ? tr("hotspotNeedsConnection")
        : hotspotState.reason === "serviceInactive" ? tr("hotspotServiceInactive") : unavailableDetail
    readonly property var vpnState: quickTiles.state?.vpn ?? null
    readonly property var vpnProfiles: vpnState?.profiles ?? []
    readonly property int vpnConnectedCount: vpnProfiles.filter(profile => profile.status === "Connected").length
    readonly property string vpnDetail: vpnConnectedCount > 0 ? tr("vpnConnected").arg(vpnConnectedCount)
        : vpnProfiles.length > 0 ? tr("vpnConfigured").arg(vpnProfiles.length)
        : !vpnState ? tr("checking") : vpnState.partial ? unavailableDetail : tr("vpnNone")
    readonly property string batterySaverDetail: !battery.available ? tr("noBattery")
        : quickTiles.state?.batterySaver === "On" ? ColorSchemes.translate("common.powerOn")
        : quickTiles.state?.batterySaver === "Off" ? ColorSchemes.translate("common.powerOff") : windowsDetail
    readonly property var cards: ({
        ethernet: { title: tr("ethernet"), glyph: settings.icons.ethernet,
            detail: ethernetLinked ? ColorSchemes.translate("common.connected") : tr("ethernetSettings"),
            active: ethernetLinked, action: () => openUrl("ms-settings:network-ethernet") },
        wifi: { title: tr("wiFi"), glyph: settings.icons.wifi,
            detail: wifi.available && wifi.enabled ? (network.primary.kind === "wifi" ? network.primary.ssid || tr("wifiOn") : tr("wifiOn"))
                : wifi.available ? ColorSchemes.translate("common.powerOff") : ColorSchemes.translate("common.unavailable"),
            active: wifi.available && wifi.enabled, action: keyboardFocus => popup.openPage("wifi", keyboardFocus) },
        bluetooth: { title: ColorSchemes.translate("common.bluetooth"), glyph: settings.icons.bluetooth,
            detail: bluetooth.connected[0] || ColorSchemes.translate(bluetooth.radioOn ? "common.powerOn" : "common.powerOff"),
            active: bluetooth.radioOn, action: keyboardFocus => popup.openPage("bluetooth", keyboardFocus) },
        energy: { title: ColorSchemes.translate("common.power"), glyph: "\uea0b",
            detail: PowerPlans.plans.find(plan => plan.id === activePlanId)?.name ?? planPlaceholder,
            active: activePlanId !== "",
            action: keyboardFocus => popup.openPage("energy", keyboardFocus) },
        focus: { title: tr("focus"), glyph: "\ue39e", detail: focusLabel, active: dnd.active,
            action: keyboardFocus => popup.openPage("focus", keyboardFocus) },
        nightLight: { title: tr("nightLight"), glyph: "\uf03d",
            detail: nightLight.toggling ? tr("changing") : !nightLight.state ? tr("checking")
                : !nightLight.state.available ? ColorSchemes.translate("common.unavailable")
                : ColorSchemes.translate(nightLight.state.enabled ? "common.enabledFeminine" : "common.disabledFeminine"),
            active: nightLight.state?.enabled ?? false, toggle: true,
            enabled: (nightLight.state?.available ?? false) && !nightLight.toggling,
            action: () => nightLight.request(true) },
        projection: { title: tr("projection"), glyph: "\ue307",
            detail: !Displays.DisplaysState.state ? ColorSchemes.translate("displays.reading")
                : monitors.length < 2 ? tr("singleDisplay") : DisplayLogic.layoutName(Displays.DisplaysState.state, ColorSchemes.translate),
            action: keyboardFocus => popup.openPage("projection", keyboardFocus) },
        capture: { title: tr("screenshot"), glyph: "\ue3c2", detail: tr("screenSnip"),
            action: () => { popup.hide(); Qt.callLater(() => Qt.openUrlExternally("ms-screenclip:")) } },
        darkMode: { title: tr("darkMode"), glyph: "\ue51c",
            detail: ColorSchemes.translate(windowsTheme.dark ? "common.enabled" : "common.disabled"),
            active: windowsTheme.dark, toggle: true, action: () => windowsTheme.toggle() },
        airplane: nativeTile("airplane", "\ue539", quickTiles.state?.airplane === false ? tr("noRadio") : windowsDetail,
            "network-airplanemode", false),
        hotspot: { title: tr("hotspot"), glyph: "\ue1e2", detail: hotspotDetail, active: hotspotOn,
            toggle: hotspotReady, drillDown: !hotspotReady, enabled: !hotspotReady || !quickTiles.running,
            action: keyboardFocus => {
                if (hotspotReady)
                    quickTiles.act("Hotspot", hotspotOn ? "Off" : "On", "")
                else
                    popup.openPage("hotspot", keyboardFocus)
            } },
        vpn: { title: tr("vpn"), glyph: "\ue0da", detail: vpnDetail, active: vpnConnectedCount > 0,
            drillDown: true, action: keyboardFocus => popup.openPage("vpn", keyboardFocus) },
        nearbySharing: Object.assign(nativeTile("nearbySharing", "\ue6b7", windowsDetail, "crossdevice", false),
            { shortTitle: tr("nearbyShort") }),
        batterySaver: Object.assign(nativeTile("batterySaver", "\uefde", batterySaverDetail, "batterysaver",
            battery.available && quickTiles.state?.batterySaver === "On"),
            { shortTitle: tr("batterySaverShort"), enabled: battery.available }),
        hdr: { title: "HDR", glyph: hdrActive ? "\ue3ee" : "\ue3ed", active: hdrActive, drillDown: true,
            detail: ColorSchemes.translate(hdrActive ? "common.powerOn" : "common.powerOff"),
            action: keyboardFocus => popup.openPage("hdr", keyboardFocus) },
        refreshRate: { title: ColorSchemes.translate("displays.refreshRate"), shortTitle: tr("refreshRateShort"),
            glyph: "\ue9e4", drillDown: true, detail: mainDisplay ? tr("displayHertz").arg(mainDisplay.hz) : windowsDetail,
            action: keyboardFocus => popup.openPage("refreshRate", keyboardFocus) },
        location: nativeTile("location", "\ue55f", windowsDetail, "privacy-location", false),
        gameMode: nativeTile("gameMode", "\ue338", windowsDetail, "gaming-gamemode", false),
        accessibility: { title: tr("accessibility"), glyph: "\ue92c", detail: tr("accessibilityTools"),
            drillDown: true, action: keyboardFocus => popup.openPage("accessibility", keyboardFocus) },
        onScreenKeyboard: { title: tr("onScreenKeyboard"), glyph: "\ue312", detail: toolDetail("Keyboard"),
            active: toolState("Keyboard") === "On", toggle: toolReady("Keyboard"),
            enabled: toolReady("Keyboard") && !quickTiles.running,
            settingsPage: toolState("Keyboard") === "Unknown" || toolState("Keyboard") === "Unavailable"
                || (quickTiles.feedbackSource === "Tools" && quickTiles.feedbackTarget === "Keyboard" && quickTiles.feedback?.error)
                ? "ms-settings:easeofaccess-keyboard" : "",
            action: () => toggleTool("Keyboard") },
        clipboard: { title: tr("clipboard"), shortTitle: tr("clipboardShort"), glyph: "\ue14f",
            detail: tr("clipboardOpenHistory"), drillDown: true,
            action: keyboardFocus => popup.openPage("clipboard", keyboardFocus) },
        audio: { title: tr("audioLevels"), component: audioCard },
        media: { title: tr("mediaCard"), component: mediaCard }
    })
    readonly property bool ethernetLinked: network.primary.kind === "ethernet"
    readonly property var visibleCards: CardPreferences.cards.filter(card => card.shown
        && (card.id !== "media" || player.available))
    readonly property var quickCards: visibleCards.filter(card => !CardPreferences.panels.includes(card.id)
        && (card.id !== "hdr" || hdrMonitors.length > 0))
    readonly property var panelCards: visibleCards.filter(card => CardPreferences.panels.includes(card.id))
    readonly property bool wantsDisplayTiles: visibleCards.some(card => card.id === "hdr" || card.id === "refreshRate")

    function nativeTile(key: string, glyph: string, detail: string, page: string, active: bool): var {
        return { title: tr(key), glyph, detail, active, drillDown: true,
            action: () => openWindowsPage(page) }
    }

    function powerState(on: bool): string {
        return ColorSchemes.translate(on ? "common.powerOn" : "common.powerOff")
    }

    function toolState(name: string): string {
        return quickTiles.state?.tools?.[name] ?? ""
    }

    function toolReady(name: string): bool {
        return ["On", "Off"].includes(toolState(name))
    }

    function toolDetail(name: string): string {
        const state = toolState(name)
        return toolReady(name) ? powerState(state === "On") : state ? unavailableDetail : tr("checking")
    }

    function toggleTool(name: string) {
        if (toolReady(name))
            quickTiles.act("Tools", toolState(name) === "On" ? "Off" : "On", name)
    }

    function tileFeedback(operation: var): string {
        if (!operation)
            return ""
        const message = tr(operation.error || "tileStateConfirmed")
        return operation.code ? `${message} (${operation.code})` : message
    }

    function openWindowsPage(page: string) {
        popup.nativeLaunchFailed = !Qt.openUrlExternally("ms-settings:" + page)
        if (!popup.nativeLaunchFailed)
            popup.close()
    }

    function syncBrightnessTargets() {
        const supported = []
        for (let i = 0; i < brightnessDisplays.count; ++i) {
            const item = brightnessDisplays.objectAt(i) as BrightnessDisplay
            if (item?.supported)
                supported.push(item)
        }
        brightnessTargets = supported
    }

    function showProjectionConfirmation() {
        const pending = Displays.DisplaysState.pending
        const mainScreen = center.Screen.virtualX === 0 && center.Screen.virtualY === 0
        if (pending?.id !== "projection" || pending.deadline === Displays.DisplaysState.shownDeadline
                || !mainScreen || !center.Window.window?.visible)
            return
        Displays.DisplaysState.shownDeadline = pending.deadline
        popup.openPage("projection", false)
        placePopup()
        popup.open()
    }
    readonly property bool modesReady: PowerModes.supported && modesPlanId === activePlanId
    readonly property var localizedModes: {
        const labels = { efficiency: ColorSchemes.translate("controlCenter.bestPowerEfficiency"), balanced: ColorSchemes.translate("controlCenter.balanced"), performance: ColorSchemes.translate("controlCenter.bestPerformance") }
        return Array.from(PowerModes.modes, mode => ({ id: mode.id, name: labels[mode.id] ?? mode.name }))
    }

    function syncPowerModes() {
        if (!popup.visible || powerBusy || (!refreshModesPending && modesPlanId === activePlanId))
            return
        refreshModesPending = false
        modesPlanId = activePlanId
        PowerModes.refresh()
    }

    function batteryIcon(percent: int, charging: bool): string {
        const level = Math.round(Math.max(0, Math.min(100, percent)) / 10)
        return charging
            ? ["\uf0a2", "\uf0a2", "\uf0a2", "\uf0a3", "\uf0a3", "\uf0a4",
                "\uf0a5", "\uf0a5", "\uf0a6", "\uf0a7", "\ue1a3"][level]
            : ["\uebdc", "\uebdc", "\uf09c", "\uf09d", "\uf09d", "\uf09e",
                "\uf09f", "\uf09f", "\uf0a0", "\uf0a1", "\ue1a5"][level]
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return ColorSchemes.translate("controlCenter.uptimeDH").arg(days).arg(hours)
        return hours > 0 ? ColorSchemes.translate("controlCenter.uptimeHM").arg(hours).arg(minutes) : ColorSchemes.translate("controlCenter.uptimeM").arg(minutes)
    }

    function openUrl(url: string) {
        popup.close()
        Qt.openUrlExternally(url)
    }

    function toggleMenu(menu: Menu, button: Item) {
        if (menu.visible) {
            menu.close()
            return
        }
        popup.closeMenus()
        const point = button.mapToItem(surface, 0, 0)
        const x = Math.max(8, Math.min(point.x + button.width - menu.width, surface.width - menu.width - 8))
        const below = point.y + button.height + 4
        const above = point.y - menu.height - 4
        const limit = Math.max(8, surface.height - menu.height - 8)
        const y = below <= limit ? below : above >= 8 ? above : limit
        menu.popup(surface, x, y)
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - popup.width - gap : start.x + (width - popup.width) / 2
        const py = edge === "top" ? popup.topBound
            : edge === "bottom" ? popup.bottomBound - popup.height : start.y + (height - popup.height) / 2
        const screen = center.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(Math.max(popup.topBound, Math.min(py, popup.bottomBound - popup.height)))
    }

    function togglePopup() {
        popup.hoverPreview?.dismissForClick(popup)
        if (popup.visible) {
            popup.close()
            return
        }
        session.refresh()
        refreshModesPending = true
        if (!PowerPlans.loading)
            PowerPlans.refresh()
        placePopup()
        popup.open()
        Qt.callLater(syncPowerModes)
    }

    implicitWidth: Math.max(34, label.implicitWidth)
    implicitHeight: bar.vertical ? Math.max(34, label.height) : label.height
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("controlCenter.controlCenter")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    onActivePlanIdChanged: Qt.callLater(syncPowerModes)
    onPowerBusyChanged: Qt.callLater(syncPowerModes)
    onWantsDisplayTilesChanged: {
        if (wantsDisplayTiles && popup.visible)
            Displays.DisplaysState.refresh()
    }

    // The popup is a window of its own, so it goes when the widget does
    Component.onDestruction: {
        if (pairing?.owner === center)
            pairing.cancel()
        BluetoothState.watch?.(center, false)
        popup.hide()
    }
    Component.onCompleted: Qt.callLater(showProjectionConfirmation)

    NetworkConnections { id: network }
    WifiNetworks {
        id: wifi
        watching: popup.visible && (popup.page === "wifi"
            || (popup.mainPage && center.quickCards.some(card => card.id === "wifi")))
    }

    function openWindowsNetworks() {
        const wifiAvailable = wifi.available
        popup.close()
        if (!wifiAvailable) {
            Qt.openUrlExternally("ms-settings:network-status")
        } else if (!Qt.openUrlExternally("ms-availablenetworks:")) {
            Qt.openUrlExternally("ms-settings:network-wifi")
        }
    }

    function mediaTime(seconds: real): string {
        const whole = Math.max(0, Math.floor(seconds))
        return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`
    }
    readonly property BluetoothMonitor bluetooth: BluetoothState.monitor
    readonly property BluetoothPairing pairing: BluetoothState.pairing
    DoNotDisturb { id: dnd }
    AudioInput { id: microphone }
    AudioOutput { id: speakers }
    AudioWheelLevel {
        id: speakerWheel
        actual: speakers.volume
        deviceName: speakers.deviceName
        onCommit: value => speakers.setVolume(value)
    }
    AudioWheelLevel {
        id: micWheel
        actual: microphone.volume
        deviceName: microphone.deviceName
        onCommit: value => microphone.setVolume(value)
    }
    DisplayBrightness { id: screenBrightness; window: center.Window.window }
    component BrightnessDisplay: QtObject {
        required property int monitor
        required property string name
        required property int brightness
        readonly property var display: {
            const matches = center.monitors.filter(item => item.active && item.hmonitor === monitor)
            return matches.length === 1 ? matches[0] : matches.find(item => item.name === name)
        }
        readonly property bool supported: !!display && DisplayLogic.levelControls(display, monitor, brightness, -1).brightness
        onSupportedChanged: Qt.callLater(center.syncBrightnessTargets)
    }
    Instantiator {
        id: brightnessDisplays
        model: center.settings.showBrightness ? screenBrightness.displays : null
        delegate: BrightnessDisplay {}
        onObjectAdded: Qt.callLater(center.syncBrightnessTargets)
        onObjectRemoved: Qt.callLater(center.syncBrightnessTargets)
    }
    Connections {
        target: Displays.DisplaysState
        function onPendingChanged() { center.showProjectionConfirmation() }
    }
    readonly property NowPlaying player: (bar as Layouts.TopBarServices)?.mediaPlayer ?? localPlayer.createObject(center)
    Component {
        id: localPlayer
        NowPlaying {}
    }
    BatteryMonitor { id: battery }
    PowerSession { id: session }
    User { id: userProfile }
    WindowsTheme { id: windowsTheme }
    readonly property var quickTileCommand: [
        (Environment.value("SystemRoot") || "C:\\Windows") + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
        "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
        "-File", FileStore.resolve(Qt.resolvedUrl("QuickTiles.ps1").toString()), "-Group"
    ]
    QuickTileService {
        id: quickTiles
        baseCommand: center.quickTileCommand
        readArguments: {
            if (!popup.visible)
                return []
            if (popup.page === "hotspot" || popup.page === "vpn")
                return ["Connectivity"]
            if (popup.page === "accessibility")
                return ["Tools"]
            if (!popup.mainPage)
                return []
            const useNetwork = center.quickCards.some(card => center.connectivityTiles.includes(card.id))
            const useBattery = battery.available && center.quickCards.some(card => card.id === "batterySaver")
            const useTools = center.quickCards.some(card => card.id === "onScreenKeyboard")
            const group = useNetwork ? (useBattery ? "Both" : "Connectivity") : useBattery ? "Battery" : ""
            return group ? [group].concat(useTools ? ["-IncludeTools"] : []) : useTools ? ["Tools"] : []
        }
    }
    Timer {
        interval: 7000
        repeat: true
        running: quickTiles.readKey !== ""
        onTriggered: quickTiles.read()
    }

    NightLightService { id: nightLight }
    Timer {
        interval: 4500
        repeat: true
        running: popup.visible && popup.mainPage && center.quickCards.some(card => card.id === "nightLight")
        triggeredOnStart: true
        onTriggered: nightLight.request(false)
    }

    Hotkey {
        keys: center.settings.hotkey
        onActivated: center.togglePopup()
    }

    Connections {
        target: center.Window.window
        function onVisibleChanged() {
            if (!center.Window.window?.visible)
                popup.hide()
            else
                Qt.callLater(center.showProjectionConfirmation)
        }
        function onXChanged() { if (popup.visible) center.placePopup() }
        function onYChanged() { if (popup.visible) center.placePopup() }
        function onHeightChanged() { if (popup.visible) center.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) center.placePopup() }
    }

    Rectangle {
        readonly property int sideInset: center.bar.pillFormat === true ? 6 : 4
        readonly property real outerRadius: center.bar.pillFormat === true ? radius
            : Math.min(radius, Math.max(0, center.bar.radius - sideInset))

        anchors.centerIn: parent
        width: center.bar.vertical ? Math.max(0, parent.width - 2 * sideInset) : parent.width
        height: center.bar.vertical ? parent.height : Math.max(0, parent.height - 2 * sideInset)
        radius: Math.min(width, height) / 2
        topLeftRadius: outerRadius
        topRightRadius: center.bar.vertical ? outerRadius : radius
        bottomLeftRadius: center.bar.vertical ? radius : outerRadius
        color: triggerHover.hovered || popup.visible ? center.theme.colors.accent
            : Qt.alpha(center.theme.colors.accent, 0.18)
        Behavior on color { ColorAnimation { duration: 125 } }
    }

    Text {
        id: label

        readonly property bool drawCat: center.settings.icon === "\udb80\udd1b"
            && !Qt.fontFamilies().includes(center.settings.iconFont.family)

        anchors.centerIn: parent
        height: drawCat ? center.settings.iconSize : implicitHeight
        text: drawCat ? "" : center.settings.icon
        textFormat: Text.PlainText
        color: triggerHover.hovered || popup.visible ? center.theme.colors.textOnAccent : center.settings.textColor
        font.family: center.settings.iconFont.family
        font.weight: center.settings.iconFont.weight
        font.variableAxes: center.settings.iconFont.variableAxes
        font.pixelSize: center.settings.iconSize
    }

    Loader {
        anchors.centerIn: parent
        active: label.drawCat
        sourceComponent: Shape {
            width: 20
            height: 20
            scale: center.settings.iconSize / 20
            ShapePath {
                strokeWidth: -1
                fillColor: label.color
                fillRule: ShapePath.OddEvenFill
                PathSvg {
                    path: "M3 4 Q3 3 4 3.6 L8 6 Q10 5.5 12 6 L16 3.6 Q17 3 17 4 L16.5 9"
                        + " Q19 16 10 16 Q1 16 3.5 9 Z"
                        + " M6 9 h1.6 v2 H6 Z M12.4 9 H14 v2 h-1.6 Z M8.5 11.5 h3 L10 13 Z"
                }
            }
        }
    }

    MouseArea {
        id: centerButton

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: center.togglePopup()
    }

    HoverHandler { id: triggerHover }

    BarInfoToolTip {
        id: centerTip

        readonly property bool watchBattery: visible && center.bluetooth.connected.length > 0
        readonly property string networkName: {
            const connection = network.primary
            if (connection.kind === "ethernet")
                return center.tr("ethernet")
            return connection.ssid || connection.name || connection.adapter
                || (connection.kind === "wifi" ? center.tr("wiFi") : ColorSchemes.translate("common.connected"))
        }
        readonly property string networkStatus: {
            const connection = network.primary
            if (connection.kind === "none")
                return center.tr("disconnected")
            const status = connection.connectivity !== "internet" ? center.tr("noInternet")
                : connection.kind === "wifi" && connection.signal >= 0
                    ? ColorSchemes.translate("format.percent").arg(connection.signal)
                    : ColorSchemes.translate("common.connected")
            return ColorSchemes.translate("format.dotSeparated").arg(networkName).arg(status)
        }

        bar: center.bar
        anchorItem: label
        hoverRequested: triggerHover.hovered && !centerButton.pressed && !popup.visible
        text: ColorSchemes.translate("controlCenter.controlCenter")
        onWatchBatteryChanged: BluetoothState.watch(centerTip, watchBattery)
        Component.onDestruction: BluetoothState.watch(centerTip, false)

        extraContent: ColumnLayout {
            spacing: 4

            BarInfoBadge {
                theme: center.theme
                glyph: network.primary.kind === "ethernet" ? center.settings.icons.ethernet : center.settings.icons.wifi
                tone: network.primary.connectivity === "internet" ? center.settings.accentColor : center.theme.colors.warning
                text: centerTip.networkStatus
            }

            BarInfoBadge {
                theme: center.theme
                visible: centerTip.watchBattery
                glyph: center.settings.icons.bluetooth
                text: {
                    const device = batteryRows.count > 0 ? batteryRows.itemAt(0) : null
                    const name = device?.connected ? device.name : center.bluetooth.connected[0] ?? ""
                    if (!device?.connected || device.battery < 0)
                        return name
                    return ColorSchemes.translate("format.dotSeparated").arg(name)
                        .arg(ColorSchemes.translate("format.percent").arg(device.battery))
                }
            }

            Repeater {
                id: batteryRows
                model: centerTip.watchBattery ? center.bluetooth.devices : null

                delegate: Item {
                    required property string name
                    required property bool connected
                    required property int battery
                    visible: false
                }
            }
        }
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading

        property Layouts.PopupHoverPreview hoverPreview
        property real reveal: 0
        property string page: "controls"
        property real controlsHeight: 0
        property bool tileLimitRejected: false
        property bool nativeLaunchFailed: false
        readonly property bool mainPage: page === "controls"
        readonly property real topBound: center.edge === "top" && bar
            ? Math.max(center.Screen.virtualY + 8, bar.y + bar.height + center.settings.popupGap)
            : center.Screen.virtualY + 8
        readonly property real screenBottom: center.Screen.virtualY
            + Math.min(center.Screen.height, center.Screen.desktopAvailableHeight) - 8
        readonly property real bottomBound: center.edge === "bottom" && bar
            ? Math.min(screenBottom, bar.y - center.settings.popupGap) : screenBottom
        readonly property bool displayPage: page === "hdr" || page === "refreshRate"
        readonly property bool showBluetooth: visible && page === "bluetooth"
        property bool bluetoothSearched: false
        readonly property bool menusOpen: pinned || choiceMenu.visible || speakerMenu.visible || microphoneMenu.visible
            || screenMenu.visible || settingsMenu.visible || powerMenu.visible

        Component.onCompleted: Qt.callLater(() => {
            hoverPreview = (center.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => center.togglePopup(),
                () => triggerHover.hovered, () => panelHover.hovered, () => menusOpen) ?? null
        })

        function closeMenus() {
            choiceMenu.close()
            speakerMenu.close()
            microphoneMenu.close()
            screenMenu.close()
            settingsMenu.close()
            powerMenu.close()
        }

        function openPage(next: string, keyboardFocus: bool) {
            if (mainPage && next !== "controls")
                controlsHeight = height
            page = next
            if (!mainPage)
                pageBack.forceActiveFocus(keyboardFocus ? Qt.TabFocusReason : Qt.OtherFocusReason)
            if (next === "projection" && Displays.DisplaysState.pending === null)
                Displays.DisplaysState.refresh()
            if (displayPage && !Displays.DisplaysState.busy)
                Displays.DisplaysState.refresh()
            if (next === "wifi" && wifi.enabled && !wifi.scanning)
                wifi.scan()
        }

        function revealControl(control: Item) {
            const top = control.mapToItem(popupContent, 0, 0).y
            if (top < scroll.contentY)
                scroll.contentY = top
            else if (top + control.height > scroll.contentY + scroll.height)
                scroll.contentY = Math.min(Math.max(0, scroll.contentHeight - scroll.height),
                    top + control.height - scroll.height)
        }

        objectName: "popup"
        title: ColorSchemes.translate("controlCenter.controlCenter")
        pinned: center.pairing.active && center.pairing.owner === center
        width: Math.min(center.settings.popupWidth, center.Screen.width - 16)
        height: Math.min(page === "customize" && controlsHeight > 0 ? controlsHeight : popupContent.implicitHeight + 28,
            Math.max(1, bottomBound - topBound))
        anchor: center
        font: center.settings.popupFont
        theme: center.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: center.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onPageChanged: {
            closeMenus()
            tileLimitRejected = false
            nativeLaunchFailed = false
            scroll.contentY = 0
        }
        onShowBluetoothChanged: {
            if (!showBluetooth && center.pairing.owner === center)
                center.pairing.cancel()
            BluetoothState.watch(center, showBluetooth)
            if (!showBluetooth) {
                bluetoothSearched = false
                if (!center.pairing.active)
                    center.pairing.status = ""
            }
        }
        Connections {
            target: center.bluetooth
            function onRadioOnChanged() {
                if (!center.bluetooth.radioOn)
                    popup.bluetoothSearched = false
            }
        }
        onVisibleChanged: {
            if (visible) {
                if (center.wantsDisplayTiles && !Displays.DisplaysState.busy)
                    Displays.DisplaysState.refresh()
            } else {
                reveal = 0
                closeMenus()
                nativeLaunchFailed = false
                page = "controls"
                scroll.contentY = 0
            }
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: (center.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? center.settings.popupRadius
            border.width: (center.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: center.theme.popup.border
            color: ColorSchemes.popupSurface(center.tonal(center.settings.popupColor, center.settings.accentColor, 0.035))
            opacity: popup.reveal
            scale: 0.94 + popup.reveal * 0.06
            transformOrigin: center.edge === "bottom" ? Item.Bottom : Item.Top
            HoverHandler { id: panelHover }

            Flickable {
                id: scroll

                anchors.fill: parent
                anchors.margins: 14
                contentWidth: width
                contentHeight: popupContent.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                onContentYChanged: { if (popup.menusOpen) popup.closeMenus() }
                ScrollBar.vertical: ThemedScrollBar {
                    ink: center.settings.popupSecondaryTextColor
                    policy: popup.page === "customize" && scroll.contentHeight > scroll.height + 0.5
                        ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
                }

                ColumnLayout {
                    id: popupContent

                    width: scroll.width - (scroll.contentHeight > scroll.height + 0.5 ? 9 : 0)
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: 14
                            color: center.tonal(center.settings.popupCardColor, center.settings.accentColor, 0.23)
                            PanelText {
                                anchors.centerIn: parent
                                visible: avatar.status !== Image.Ready
                                text: userProfile.name.charAt(0).toUpperCase()
                                color: center.settings.accentColor
                                font: center.settings.popupTitleFont
                            }
                            RoundedImage {
                                id: avatar
                                anchors.fill: parent
                                source: userProfile.picture
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            PanelText {
                                id: panelHeading
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("controlCenter.controlCenter")
                                font: center.settings.headingFont
                                elide: Text.ElideRight
                            }
                            PanelText {
                                Layout.fillWidth: true
                                text: userProfile.name
                                color: center.settings.popupSecondaryTextColor
                                font: center.settings.popupSmallFont
                                elide: Text.ElideRight
                            }
                        }

                        ToneButton {
                            glyph: "\ue3c9"
                            hint: center.tr("customize")
                            selected: popup.page === "customize"
                            onClicked: popup.openPage(selected ? "controls" : "customize", visualFocus)
                        }
                        ToneButton {
                            id: settingsButton
                            glyph: center.settings.icons.settings
                            hint: ColorSchemes.translate("common.windowsSettings")
                            selected: settingsMenu.visible
                            Accessible.expanded: settingsMenu.visible
                            onClicked: center.toggleMenu(settingsMenu, settingsButton)
                        }
                        ToneButton {
                            id: powerButton
                            glyph: center.settings.icons.power
                            hint: ColorSchemes.translate("controlCenter.powerActions")
                            selected: powerMenu.visible
                            tone: powerMenu.visible ? center.settings.errorColor : center.settings.accentColor
                            onClicked: center.toggleMenu(powerMenu, powerButton)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.page === "controls"
                        spacing: 10

                        PageNote {
                            visible: center.quickCards.length === 0 && center.panelCards.length === 0
                            text: center.tr("noCards")
                        }
                        PageNote {
                            visible: popup.nativeLaunchFailed
                            text: center.tr("windowsLaunchFailed")
                            color: center.settings.errorColor
                        }
                        PageNote {
                            visible: !!quickTiles.feedback && (quickTiles.feedbackSource === "Hotspot"
                                || quickTiles.feedbackTarget === "Keyboard" || quickTiles.feedbackSource === "ClipboardShortcut")
                            text: center.tileFeedback(quickTiles.feedback)
                            color: quickTiles.feedback?.error ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                        }
                        GridLayout {
                            visible: center.quickCards.length > 0
                            Layout.fillWidth: true
                            Layout.maximumWidth: Math.floor(popupContent.width / 2) * 2
                            Layout.alignment: Qt.AlignHCenter
                            columns: 2
                            columnSpacing: center.settings.tileGap
                            rowSpacing: center.settings.tileGap
                            uniformCellWidths: true

                            Repeater {
                                model: center.quickCards
                                delegate: QuickTile {
                                    required property var modelData
                                    required property int index
                                    readonly property var card: center.cards[modelData.id]

                                    Layout.row: Math.floor(index / 2)
                                    Layout.column: index % 2
                                    Layout.minimumHeight: center.settings.tileHeight
                                    Layout.maximumHeight: center.settings.tileHeight
                                    heading: card.shortTitle || card.title
                                    accessibleHeading: card.title
                                    detail: card.detail
                                    glyph: card.glyph
                                    highlighted: card.active ?? false
                                    drillDown: card.drillDown ?? ["wifi", "bluetooth", "energy", "focus", "projection",
                                        "capture", "ethernet"].includes(modelData.id)
                                    toggleable: card.toggle ?? false
                                    available: card.enabled ?? true
                                    settingsPage: card.settingsPage ?? ""
                                    onTriggered: keyboardFocus => card.action(keyboardFocus)
                                }
                            }
                            Item {
                                // Keep both column widths even when the grid has only one tile.
                                visible: center.quickCards.length === 1
                                Layout.row: 0
                                Layout.column: 1
                                Layout.fillWidth: true
                            }
                        }
                        Repeater {
                            model: center.panelCards
                            delegate: Loader {
                                required property var modelData
                                Layout.fillWidth: true
                                sourceComponent: center.cards[modelData.id].component
                            }
                        }
                        Component {
                            id: audioCard
                        Rectangle {
                            implicitHeight: levels.implicitHeight + 16
                            radius: 22
                            color: surface.color

                            ColumnLayout {
                                id: levels
                                x: 12
                                y: 8
                                width: parent.width - 24
                                spacing: 6

                                LevelControl {
                                    visible: center.brightnessTarget !== null
                                    heading: ColorSchemes.translate("controlCenter.brightness")
                                    detail: center.brightnessTarget?.name ?? ""
                                    tone: center.theme.colors.warning
                                    value: center.brightnessTarget?.brightness ?? 0
                                    available: visible
                                    selectorHint: center.brightnessTargets.length > 1 ? center.tr("chooseMonitor") : ""
                                    onLevelMoved: value => {
                                        const target = center.brightnessTarget
                                        if (target?.supported)
                                            screenBrightness.setDisplayBrightness(target.monitor, value)
                                    }
                                    onSelectorClicked: button => center.toggleMenu(screenMenu, button)
                                }
                                LevelControl {
                                    heading: ColorSchemes.translate("common.volume")
                                    detail: speakers.deviceName
                                    selectorHint: speakers.devices.length > 0 ? ColorSchemes.translate("controlCenter.chooseAudioOutput") : ""
                                    value: speakerWheel.displayLevel
                                    available: speakers.available
                                    muted: speakers.muted
                                    muteGlyph: speakers.muted ? center.settings.icons.volumeMuted : "\ue050"
                                    muteHint: speakers.muted ? ColorSchemes.translate("common.unmute") : ColorSchemes.translate("controlCenter.mute")
                                    onMuteClicked: {
                                        speakerWheel.reset()
                                        speakers.toggleMute()
                                    }
                                    wheelAdjustable: true
                                    onWheelAdjusted: delta => speakerWheel.adjust(delta)
                                    onLevelMoved: value => {
                                        speakerWheel.reset()
                                        speakers.setVolume(value)
                                    }
                                    onSelectorClicked: button => center.toggleMenu(speakerMenu, button)
                                }
                                LevelControl {
                                    visible: microphone.available
                                    heading: ColorSchemes.translate("controlCenter.microphone")
                                    detail: microphone.deviceName
                                    selectorHint: microphone.devices.length > 0 ? ColorSchemes.translate("controlCenter.chooseAudioInput") : ""
                                    value: micWheel.displayLevel
                                    available: microphone.available
                                    muted: microphone.muted
                                    muteGlyph: microphone.muted ? center.settings.icons.microphoneOff : center.settings.icons.microphone
                                    muteHint: microphone.muted ? ColorSchemes.translate("controlCenter.unmuteMicrophone") : ColorSchemes.translate("controlCenter.muteMicrophone")
                                    onMuteClicked: {
                                        micWheel.reset()
                                        microphone.toggleMute()
                                    }
                                    wheelAdjustable: true
                                    onWheelAdjusted: delta => micWheel.adjust(delta)
                                    onLevelMoved: value => {
                                        micWheel.reset()
                                        microphone.setVolume(value)
                                    }
                                    onSelectorClicked: button => center.toggleMenu(microphoneMenu, button)
                                }
                            }
                        }
                        }

                        Component {
                            id: mediaCard
                            Rectangle {
                                implicitHeight: miniPlayerContent.implicitHeight + 24
                                radius: 20
                                color: center.settings.popupCardColor

                                ColumnLayout {
                                    id: miniPlayerContent

                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumHeight: 52
                                        spacing: 6
                                        RoundedImage {
                                            Layout.preferredWidth: 52
                                            Layout.preferredHeight: 52
                                            Layout.rightMargin: 3
                                            radius: 10
                                            source: popup.visible && popup.mainPage ? center.player.thumbnail : ""
                                            visible: status === Image.Ready
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: center.player.title
                                                elide: Text.ElideRight
                                                font: center.settings.popupTitleFont
                                            }
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: center.player.artist || center.player.appName
                                                elide: Text.ElideRight
                                                font: center.settings.popupSmallFont
                                                color: center.settings.popupSecondaryTextColor
                                            }
                                        }
                                        ToneButton {
                                            glyph: center.settings.icons.previous
                                            glyphSize: 20
                                            hint: ColorSchemes.translate("controlCenter.previousTrack")
                                            enabled: center.player.canPrevious
                                            onClicked: center.player.previous()
                                        }
                                        ToneButton {
                                            Layout.preferredWidth: 42
                                            Layout.preferredHeight: 42
                                            glyph: center.player.playing ? center.settings.icons.pause : center.settings.icons.play
                                            glyphSize: 20
                                            hint: center.player.playing ? ColorSchemes.translate("common.pause") : ColorSchemes.translate("common.play")
                                            enabled: center.player.canPlayPause
                                            selected: true
                                            onClicked: center.player.playPause()
                                        }
                                        ToneButton {
                                            glyph: center.settings.icons.next
                                            glyphSize: 20
                                            hint: ColorSchemes.translate("controlCenter.nextTrack")
                                            enabled: center.player.canNext
                                            onClicked: center.player.next()
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        visible: center.player.duration > 0
                                        spacing: 9
                                        PanelText {
                                            text: center.mediaTime(center.player.position)
                                            font: center.settings.popupSmallFont
                                            color: center.settings.popupSecondaryTextColor
                                        }
                                         Item {
                                             id: mediaProgress

                                             Layout.fillWidth: true
                                             implicitHeight: 4
                                             property real fraction: center.player.duration > 0
                                                 ? Math.max(0, Math.min(1, center.player.position / center.player.duration)) : 0

                                             Behavior on fraction {
                                                 id: progressMotion
                                                 enabled: mediaProgress.visible && center.player.playing
                                                 NumberAnimation {
                                                     duration: Math.abs(progressMotion.targetValue - mediaProgress.fraction) < 0.035 ? 160 : 0
                                                     easing.type: Easing.OutCubic
                                                 }
                                             }

                                             Canvas {
                                                 anchors.verticalCenter: parent.verticalCenter
                                                 width: parent.width
                                                 height: 12
                                                 readonly property color ink: center.settings.accentColor
                                                 readonly property color trackColor: center.tonal(
                                                     center.settings.popupCardColor, center.settings.popupTextColor, 0.23)
                                                 readonly property real knobCenter: positionDot.x + positionDot.width / 2
                                                 onKnobCenterChanged: requestPaint()
                                                 onInkChanged: requestPaint()
                                                 onTrackColorChanged: requestPaint()
                                                 onWidthChanged: requestPaint()
                                                 onVisibleChanged: { if (visible) requestPaint() }

                                                 onPaint: {
                                                     const pen = getContext("2d")
                                                     const middle = height / 2
                                                     const start = 2
                                                     const end = width - 2
                                                     const waveEnd = knobCenter - 7
                                                     const remainingStart = knobCenter + 7
                                                     pen.clearRect(0, 0, width, height)
                                                     pen.lineCap = "round"
                                                     pen.lineWidth = 3.5

                                                     if (remainingStart < end) {
                                                         pen.strokeStyle = trackColor
                                                         pen.beginPath()
                                                         pen.moveTo(remainingStart, middle)
                                                         pen.lineTo(end, middle)
                                                         pen.stroke()
                                                     }

                                                     if (waveEnd > start) {
                                                         pen.strokeStyle = ink
                                                         pen.beginPath()
                                                         pen.moveTo(start, middle)
                                                         // Match the Media widget's wavelength and taper at both ends.
                                                         for (let x = start + 1; x < waveEnd; ++x) {
                                                             const amplitude = Math.min(3, (x - start) / 2, (waveEnd - x) / 2)
                                                             pen.lineTo(x, middle + Math.sin((x - start) * Math.PI / 10) * amplitude)
                                                         }
                                                         pen.lineTo(waveEnd, middle)
                                                         pen.stroke()
                                                     }
                                                 }
                                             }
                                             Rectangle {
                                                 id: positionDot
                                                 x: Math.max(0, Math.min(mediaProgress.width - width,
                                                     mediaProgress.width * mediaProgress.fraction - width / 2))
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: mediaProgress.width >= width
                                                width: 9
                                                height: width
                                                radius: width / 2
                                                color: center.settings.accentColor
                                            }
                                        }
                                        PanelText {
                                            text: center.mediaTime(center.player.duration)
                                            font: center.settings.popupSmallFont
                                            color: center.settings.popupSecondaryTextColor
                                        }
                                    }
                                }
                            }
                        }

                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !popup.mainPage
                        ToneButton {
                            id: pageBack
                            glyph: "\ue5c4"
                            hint: center.tr("back")
                            onClicked: popup.openPage("controls", visualFocus)
                        }
                        PanelText {
                            Layout.fillWidth: true
                            text: popup.page === "customize" ? center.tr("customize")
                                : center.cards[popup.page]?.title ?? ""
                            font: center.settings.headingFont
                            elide: Text.ElideRight
                            Accessible.role: Accessible.Heading
                        }
                        ToneButton {
                            visible: popup.page === "wifi" && wifi.available && wifi.enabled
                            enabled: !wifi.scanning && !wifi.connecting
                            glyph: "\ue5d5"
                            hint: center.tr("refreshNetworks")
                            onClicked: wifi.scan()
                        }
                        ToneButton {
                            visible: popup.showBluetooth && center.bluetooth.radioOn
                            enabled: !BluetoothState.working
                            glyph: "\ue5d5"
                            text: ColorSchemes.translate("bluetooth.refresh")
                            hint: ColorSchemes.translate("bluetooth.scanForNearbyDevices")
                            onClicked: {
                                popup.bluetoothSearched = true
                                center.pairing.lastPairedAddress = ""
                                center.bluetooth.scan()
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.showBluetooth
                        spacing: 5

                        DetailRow {
                            text: ColorSchemes.translate("common.bluetooth")
                            detail: ColorSchemes.translate(center.bluetooth.radioOn ? "common.powerOn" : "common.powerOff")
                            glyph: center.settings.icons.bluetooth
                            selected: center.bluetooth.radioOn
                            enabled: !BluetoothState.working
                            Accessible.role: Accessible.CheckBox
                            Accessible.checked: center.bluetooth.radioOn
                            onClicked: center.bluetooth.setRadio(!center.bluetooth.radioOn)
                        }
                        PageNote {
                            text: BluetoothState.radioDetail(center.bluetooth.connected.length)
                        }
                        LoadingLine {
                            Layout.fillWidth: true
                            visible: BluetoothState.working
                            running: visible && popup.showBluetooth
                            color: center.settings.accentColor
                        }
                        PageNote {
                            visible: BluetoothState.errorText !== ""
                            text: BluetoothState.errorText
                            color: center.settings.errorColor
                        }
                        PageNote {
                            visible: !center.pairing.active && text !== ""
                            text: {
                                const status = center.pairing.status
                                if (status === "" || status === "PairingCanceled")
                                    return ""
                                if (status === "Paired" || status === "AlreadyPaired")
                                    return ColorSchemes.translate("bluetooth.pairingComplete")
                                if (status === "NotFound")
                                    return ColorSchemes.translate("bluetooth.pairingNotFound")
                                if (status === "TimedOut" || status === "AuthenticationTimeout")
                                    return ColorSchemes.translate("bluetooth.pairingTimeout")
                                return ColorSchemes.translate("bluetooth.pairingFailed").arg(status)
                            }
                        }
                        ColumnLayout {
                            id: pairingPanel

                            Layout.fillWidth: true
                            visible: center.pairing.active && center.pairing.owner === center
                            spacing: 5
                            readonly property string kind: center.pairing.prompt?.kind ?? ""
                            readonly property bool answerNeeded: kind !== "" && !center.pairing.accepted
                            readonly property bool enterPin: answerNeeded && kind === "ProvidePin"
                            readonly property bool enterCredential: answerNeeded && kind === "ProvidePasswordCredential"

                            function submit() {
                                if (!confirmPairing.enabled)
                                    return
                                center.pairing.respond(true, pairingPin.text, pairingUser.text, pairingPassword.text)
                                clearFields()
                            }

                            function clearFields() {
                                pairingPin.clear()
                                pairingUser.clear()
                                pairingPassword.clear()
                            }

                            Connections {
                                target: center.pairing
                                function onPromptChanged() {
                                    pairingPanel.clearFields()
                                    if (!pairingPanel.visible)
                                        return
                                    if (pairingPanel.enterPin)
                                        pairingPin.forceActiveFocus(Qt.OtherFocusReason)
                                    else if (pairingPanel.enterCredential)
                                        pairingUser.forceActiveFocus(Qt.OtherFocusReason)
                                }
                                function onActiveChanged() {
                                    if (!center.pairing.active)
                                        pairingPanel.clearFields()
                                }
                            }
                            PanelText {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("bluetooth.pairingDevice").arg(center.pairing.deviceName)
                                wrapMode: Text.Wrap
                                font: center.settings.popupTitleFont
                                Accessible.role: Accessible.Heading
                            }
                            PageNote {
                                text: {
                                    if (pairingPanel.kind === "DisplayPin")
                                        return ColorSchemes.translate(center.pairing.accepted ? "bluetooth.pairingTypePinOnDevice" : "bluetooth.pairingDisplayPin")
                                    if (!pairingPanel.answerNeeded)
                                        return ColorSchemes.translate("bluetooth.pairingWaiting")
                                    const messages = { ProvidePin: "pairingEnterPin", ConfirmPinMatch: "pairingComparePin",
                                        ConfirmOnly: "pairingAuthorize", ProvidePasswordCredential: "pairingEnterCredentials" }
                                    return ColorSchemes.translate("bluetooth." + (messages[pairingPanel.kind] ?? "pairingWaiting"))
                                }
                            }
                            PanelText {
                                visible: text !== "" && (pairingPanel.kind === "DisplayPin" || pairingPanel.kind === "ConfirmPinMatch")
                                text: center.pairing.prompt?.pin ?? ""
                                font: center.settings.headingFont
                                Accessible.name: ColorSchemes.translate("bluetooth.pairingPin") + ": " + text
                            }
                            PairingField {
                                id: pairingPin
                                visible: pairingPanel.enterPin
                                placeholderText: ColorSchemes.translate("bluetooth.pairingPin")
                                echoMode: TextInput.Password
                                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                onAccepted: pairingPanel.submit()
                            }
                            PairingField {
                                id: pairingUser
                                visible: pairingPanel.enterCredential
                                placeholderText: ColorSchemes.translate("bluetooth.pairingUsername")
                                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                onAccepted: pairingPassword.forceActiveFocus(Qt.TabFocusReason)
                            }
                            PairingField {
                                id: pairingPassword
                                visible: pairingPanel.enterCredential
                                placeholderText: ColorSchemes.translate("bluetooth.pairingPassword")
                                echoMode: TextInput.Password
                                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                onAccepted: pairingPanel.submit()
                            }
                            RowLayout {
                                Layout.alignment: Qt.AlignRight
                                ToneButton {
                                    text: ColorSchemes.translate("common.cancel")
                                    onClicked: center.pairing.cancel()
                                }
                                ToneButton {
                                    id: confirmPairing
                                    visible: pairingPanel.answerNeeded
                                    enabled: visible && !center.pairing.sending
                                        && (!pairingPanel.enterPin || pairingPin.length > 0)
                                        && (!pairingPanel.enterCredential || (pairingUser.length > 0 && pairingPassword.length > 0))
                                    selected: true
                                    text: ColorSchemes.translate(pairingPanel.kind === "DisplayPin" ? "bluetooth.pairingContinue" : "bluetooth.pairingConfirm")
                                    onClicked: pairingPanel.submit()
                                }
                            }
                        }
                        PageNote {
                            visible: center.bluetooth.radioOn && !center.pairing.active && center.bluetooth.devices.count > 0
                            text: ColorSchemes.translate("bluetooth.savedGroup")
                            Accessible.role: Accessible.Heading
                        }
                        Repeater {
                            model: popup.showBluetooth && center.bluetooth.radioOn && !center.pairing.active ? center.bluetooth.devices : null
                            delegate: BluetoothDevice {}
                        }
                        PageNote {
                            visible: center.bluetooth.radioOn && !center.pairing.active
                            text: ColorSchemes.translate("bluetooth.nearby")
                            Accessible.role: Accessible.Heading
                        }
                        Repeater {
                            model: popup.showBluetooth && center.bluetooth.radioOn && !center.pairing.active ? center.bluetooth.nearby : null
                            delegate: BluetoothDevice {
                                visible: address.replace(/[:-]/g, "").toUpperCase() !== center.pairing.lastPairedAddress
                            }
                        }
                        PageNote {
                            visible: center.bluetooth.radioOn && !center.pairing.active && center.bluetooth.nearby.count === 0
                                && BluetoothState.errorText === ""
                            text: center.bluetooth.busy ? ColorSchemes.translate(popup.bluetoothSearched ? "common.searching" : "bluetooth.loadingDevices")
                                : ColorSchemes.translate(popup.bluetoothSearched ? "bluetooth.noNearbyDevicesFound" : "bluetooth.useRefreshToFindNearby")
                        }
                        ToneButton {
                            id: bluetoothSettingsButton

                            visible: !center.pairing.active
                            Layout.fillWidth: true
                            Layout.topMargin: 3
                            text: ColorSchemes.translate("common.windowsSettings")
                            onClicked: center.openUrl("ms-settings:bluetooth")
                            onActiveFocusChanged: {
                                if (activeFocus)
                                    popup.revealControl(bluetoothSettingsButton)
                            }

                            contentItem: Item {
                                implicitWidth: bluetoothSettingsLabel.implicitWidth

                                RowLayout {
                                    id: bluetoothSettingsLabel

                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width)
                                    spacing: 5

                                    PanelText {
                                        Layout.minimumWidth: 0
                                        Layout.fillWidth: true
                                        text: bluetoothSettingsButton.text
                                        elide: Text.ElideRight
                                    }
                                    Glyph {
                                        text: "\ue89e"
                                        font.pixelSize: 13
                                        Accessible.ignored: true
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.page === "wifi"
                        spacing: 5

                        DetailRow {
                            visible: wifi.available
                            text: center.tr("wiFi")
                            detail: ColorSchemes.translate(wifi.enabled ? "common.powerOn" : "common.powerOff")
                            glyph: center.settings.icons.wifi
                            selected: wifi.enabled
                            Accessible.checkable: true
                            Accessible.checked: wifi.enabled
                            onClicked: wifi.setEnabled(!wifi.enabled)
                        }
                        PageNote {
                            visible: !wifi.available || (wifi.enabled && (wifi.error !== "" || networks.count === 0 || wifi.connecting))
                            text: !wifi.available ? center.tr("wifiUnavailable")
                                : wifi.error === "accessDenied" ? center.tr("wifiLocation")
                                : wifi.error !== "" ? center.tr("wifiFailed")
                                : wifi.connecting ? center.tr("wifiConnecting").arg(wifi.connectingTo)
                                : wifi.scanning ? center.tr("wifiScanning") : center.tr("wifiEmpty")
                        }
                        ListView {
                            id: networks
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.min(contentHeight, 248)
                            visible: wifi.available && wifi.enabled && count > 0
                            model: popup.page === "wifi" && wifi.enabled ? wifi.networks : null
                            clip: true
                            spacing: 4
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar {}

                            delegate: DetailRow {
                                required property string ssid
                                required property int quality
                                required property bool hidden
                                required property bool secured
                                required property bool known
                                required property bool connected
                                required property bool autoConnect
                                readonly property bool needsWindows: hidden || (secured && !known)

                                width: ListView.view.width - 8
                                text: hidden ? center.tr("wifiHidden") : ssid
                                detail: `${connected ? ColorSchemes.translate("common.connected") + " · " : ""}`
                                    + `${center.tr(secured ? "wifiSecured" : "wifiOpen")} · `
                                    + ColorSchemes.translate("format.percent").arg(quality)
                                glyph: secured ? "\ue1d9" : center.settings.icons.wifi
                                selected: connected
                                enabled: !wifi.connecting && !connected
                                Accessible.description: center.tr(needsWindows ? "wifiWindowsHint" : "wifiConnect")
                                onActiveFocusChanged: {
                                    if (activeFocus)
                                        networks.positionViewAtIndex(index, ListView.Contain)
                                }
                                required property int index
                                onClicked: {
                                    if (needsWindows)
                                        center.openWindowsNetworks()
                                    else
                                        wifi.connectTo(ssid, "", known && autoConnect)
                                }
                            }
                        }
                        DetailRow {
                            visible: wifi.error === "accessDenied"
                            text: center.tr("locationSettings")
                            glyph: "\ue0c8"
                            onClicked: center.openUrl("ms-settings:privacy-location")
                        }
                        DetailRow {
                            text: center.tr("windowsNetworks")
                            glyph: "\ue89e"
                            onClicked: center.openWindowsNetworks()
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.page === "focus"
                        spacing: 5
                        Repeater {
                            model: center.focusModes
                            delegate: DetailRow {
                                required property var modelData
                                text: modelData.label
                                selected: dnd.status === modelData.id
                                enabled: dnd.available
                                Accessible.role: Accessible.RadioButton
                                Accessible.checked: selected
                                onClicked: dnd.setStatus(modelData.id)
                            }
                        }
                        PageNote {
                            visible: !dnd.available
                            text: center.tr("focusUnavailable")
                        }
                        DetailRow {
                            text: ColorSchemes.translate("common.notifications")
                            glyph: "\ue89e"
                            onClicked: center.openUrl("ms-settings:notifications")
                        }
                    }

                    ColumnLayout {
                        id: projectionPage
                        Layout.fillWidth: true
                        visible: popup.page === "projection"
                        spacing: 5
                        readonly property bool pending: Displays.DisplaysState.pending?.id === "projection"

                        PageNote {
                            visible: projectionPage.pending
                            text: ColorSchemes.translate("displays.keepPrompt") + " " + (Displays.DisplaysState.pending?.label ?? "")
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: projectionPage.pending
                            ToneButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("displays.keep")
                                selected: true
                                enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                onClicked: Displays.DisplaysState.keep()
                            }
                            ToneButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("displays.revert").arg(Displays.DisplaysState.countdown.seconds)
                                enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                onClicked: Displays.DisplaysState.revert()
                            }
                        }
                        PageNote {
                            visible: !projectionPage.pending && center.monitors.length < 2
                            text: Displays.DisplaysState.state ? center.tr("projectNeedsDisplay") : ColorSchemes.translate("displays.reading")
                        }
                        Repeater {
                            model: center.projectionModes
                            delegate: DetailRow {
                                required property var modelData
                                text: modelData.label
                                enabled: center.monitors.length > 1 && Displays.DisplaysState.canChange
                                selected: (modelData.id === "clone" || modelData.id === "extend")
                                    && modelData.id === DisplayLogic.current(Displays.DisplaysState.state)
                                onClicked: {
                                    if (!selected)
                                        Displays.DisplaysState.project(modelData.id, modelData.label)
                                }
                            }
                        }
                        PageNote {
                            visible: Displays.DisplaysState.error !== ""
                            text: Displays.DisplaysState.error
                            color: center.settings.errorColor
                        }
                        DetailRow {
                            text: center.tr("displaySettings")
                            glyph: "\ue89e"
                            onClicked: center.openUrl("ms-settings:display")
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        active: popup.visible && popup.page === "customize"
                        visible: active
                        sourceComponent: ColumnLayout {
                            id: cardEditor
                            spacing: 5

                            readonly property int cardHeight: 44
                            readonly property int stride: cardHeight + spacing
                            property int sourceIndex: -1
                            property int targetIndex: -1
                            property real pressY: 0
                            property real pointerY: 0
                            property real startScrollY: 0
                            onVisibleChanged: {
                                if (!visible)
                                    sourceIndex = -1
                            }

                            function updateDrag() {
                                if (sourceIndex < 0)
                                    return
                                const delta = pointerY - pressY + scroll.contentY - startScrollY
                                const step = Math.round(delta / stride)
                                const end = Math.max(0, Math.min(cardEdits.count - 1, sourceIndex + step))
                                let target = end
                                while (target !== sourceIndex && !CardPreferences.canMove(sourceIndex, target - sourceIndex))
                                    target -= Math.sign(target - sourceIndex)
                                targetIndex = target
                            }

                            function moveCard(index: int, step: int) {
                                if (!CardPreferences.canMove(index, step))
                                    return
                                const id = CardPreferences.cards[index].id
                                CardPreferences.move(id, step)
                                Qt.callLater(() => {
                                    if (popup.visible && popup.page === "customize") {
                                        const row = CardPreferences.cards.findIndex(card => card.id === id)
                                        cardEdits.itemAt(row)?.reorderButton.forceActiveFocus()
                                    }
                                })
                            }

                            DragAutoScroll {
                                target: scroll
                                dragging: cardEditor.sourceIndex >= 0
                                pointerY: cardEditor.pointerY
                                onScrolled: cardEditor.updateDrag()
                            }
                            PageNote { text: center.tr("customizeHint") }
                            PageNote {
                                id: tileLimitNote
                                text: popup.tileLimitRejected ? center.tr("tileLimitReached")
                                    : center.tr("tileCount").arg(CardPreferences.enabledTileCount).arg(CardPreferences.tileLimit)
                                color: popup.tileLimitRejected ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                                Accessible.role: Accessible.StaticText
                                Accessible.name: text
                            }
                            Repeater {
                                id: cardEdits
                                model: CardPreferences.cards
                                delegate: Rectangle {
                                    id: editRow
                                    required property var modelData
                                    required property int index
                                    readonly property string cardTitle: center.cards[modelData.id].title
                                    readonly property bool shown: modelData.shown
                                    property alias visibilityButton: visibilityToggle
                                    property alias reorderButton: reorder
                                    Layout.fillWidth: true
                                    implicitHeight: cardEditor.cardHeight
                                    z: cardEditor.sourceIndex === index ? 1 : 0
                                    radius: 14
                                    color: shown ? center.tonal(center.settings.popupCardColor, center.settings.accentColor, 0.09)
                                        : center.settings.popupCardColor
                                    transform: Translate {
                                        y: {
                                            const source = cardEditor.sourceIndex
                                            const target = cardEditor.targetIndex
                                            if (source < 0)
                                                return 0
                                            if (source === editRow.index)
                                                return (target - source) * cardEditor.stride
                                            if (source < editRow.index && editRow.index <= target)
                                                return -cardEditor.stride
                                            if (target <= editRow.index && editRow.index < source)
                                                return cardEditor.stride
                                            return 0
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 6
                                        spacing: 4
                                        ToneButton {
                                            id: visibilityToggle
                                            glyph: editRow.shown ? "\ue834" : "\ue835"
                                            selected: editRow.shown
                                            hint: center.tr("showCard").arg(editRow.cardTitle)
                                            Accessible.role: Accessible.CheckBox
                                            Accessible.checked: editRow.shown
                                            onActiveFocusChanged: { if (activeFocus) popup.revealControl(visibilityToggle) }
                                            onClicked: {
                                                const row = editRow.index
                                                popup.tileLimitRejected = !CardPreferences.setShown(editRow.modelData.id, !editRow.shown)
                                                if (popup.tileLimitRejected) {
                                                    popup.revealControl(tileLimitNote)
                                                    return
                                                }
                                                Qt.callLater(() => {
                                                    const target = cardEdits.itemAt(row)
                                                    target?.visibilityButton.forceActiveFocus()
                                                })
                                            }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 4
                                            spacing: 1
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: editRow.cardTitle
                                                font: center.settings.popupTitleFont
                                                elide: Text.ElideRight
                                            }
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: editRow.modelData.id === "hdr" && center.wantsDisplayTiles
                                                        && Displays.DisplaysState.state && center.hdrMonitors.length === 0
                                                    ? center.tr("hdrUnavailable") : center.tr(editRow.shown ? "cardVisible" : "cardHidden")
                                                font: center.settings.popupSmallFont
                                                color: center.settings.popupSecondaryTextColor
                                                elide: Text.ElideRight
                                            }
                                        }
                                        ToneButton {
                                            id: reorder
                                            glyph: "\ue945"
                                            glyphSize: 20
                                            hint: center.tr("reorderCard").arg(editRow.cardTitle)
                                            Accessible.description: center.tr("reorderCardKeys")
                                            selected: cardEditor.sourceIndex === editRow.index
                                            enabled: CardPreferences.canMove(editRow.index, -1) || CardPreferences.canMove(editRow.index, 1)
                                            onActiveFocusChanged: {
                                                if (activeFocus && cardEditor.sourceIndex < 0)
                                                    popup.revealControl(reorder)
                                            }
                                            Keys.onUpPressed: cardEditor.moveCard(editRow.index, -1)
                                            Keys.onDownPressed: cardEditor.moveCard(editRow.index, 1)

                                            MouseArea {
                                                anchors.fill: parent
                                                preventStealing: true
                                                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                                onPressed: mouse => {
                                                    scroll.cancelFlick()
                                                    cardEditor.pressY = mapToItem(scroll, mouse.x, mouse.y).y
                                                    cardEditor.pointerY = cardEditor.pressY
                                                    cardEditor.startScrollY = scroll.contentY
                                                }
                                                onPositionChanged: mouse => {
                                                    if (!pressed)
                                                        return
                                                    cardEditor.pointerY = mapToItem(scroll, mouse.x, mouse.y).y
                                                    if (cardEditor.sourceIndex < 0) {
                                                        if (Math.abs(cardEditor.pointerY - cardEditor.pressY) < Qt.styleHints.startDragDistance)
                                                            return
                                                        cardEditor.sourceIndex = editRow.index
                                                    }
                                                    cardEditor.updateDrag()
                                                }
                                                onReleased: {
                                                    const source = cardEditor.sourceIndex
                                                    const step = cardEditor.targetIndex - source
                                                    cardEditor.sourceIndex = -1
                                                    if (source >= 0)
                                                        cardEditor.moveCard(source, step)
                                                }
                                                onCanceled: cardEditor.sourceIndex = -1
                                            }
                                        }
                                    }
                                }
                            }
                            PageNote {
                                visible: CardPreferences.saveFailed
                                text: center.tr("saveCardsFailed")
                                color: center.settings.errorColor
                            }
                            ToneButton {
                                id: restoreCards
                                Layout.alignment: Qt.AlignRight
                                text: center.tr("restoreCards")
                                onActiveFocusChanged: { if (activeFocus) popup.revealControl(restoreCards) }
                                onClicked: {
                                    popup.tileLimitRejected = false
                                    CardPreferences.restore()
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: historyLoader.active
                        Loader {
                            id: historyLoader
                            Layout.fillWidth: true
                            active: popup.visible && popup.page === "clipboard"
                            sourceComponent: ColumnLayout {
                                spacing: 6

                                ClipboardService {
                                    id: historyWorker
                                    baseCommand: center.quickTileCommand
                                }
                                PageNote {
                                    text: center.tr("clipboardPrivate")
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: historyWorker.status === "Success"
                                    ToneButton {
                                        Layout.fillWidth: true
                                        visible: historyWorker.entries.length > 0
                                        text: center.tr(historyWorker.preview ? "clipboardHidePreviews" : "clipboardShowPreviews")
                                        enabled: !historyWorker.running
                                        onClicked: historyWorker.togglePreview()
                                    }
                                    ToneButton {
                                        glyph: "\ue5d5"
                                        hint: ColorSchemes.translate("clipboard.refreshHistory")
                                        enabled: !historyWorker.running
                                        onClicked: historyWorker.refresh()
                                    }
                                }
                                LoadingLine {
                                    Layout.fillWidth: true
                                    visible: running
                                    running: historyWorker.running
                                    color: center.settings.accentColor
                                }
                                PageNote {
                                    visible: historyWorker.status === "Success" && historyWorker.entries.length === 0
                                    text: ColorSchemes.translate("clipboard.historyIsEmptyCopySomethingTo")
                                    Accessible.role: Accessible.StaticText
                                    Accessible.name: text
                                }
                                PageNote {
                                    visible: historyWorker.copyStatus !== ""
                                    text: ColorSchemes.translate(historyWorker.copyStatus === "Success" ? "clipboard.copiedItem"
                                        : historyWorker.copyStatus === "ItemDeleted" ? "clipboard.thisItemIsNoLongerIn"
                                        : "clipboard.couldNotCopyThisItem")
                                    color: historyWorker.copyStatus === "Success" ? center.settings.popupSecondaryTextColor : center.settings.errorColor
                                    Accessible.role: Accessible.StaticText
                                    Accessible.name: text
                                }
                                Repeater {
                                    model: historyWorker.entries
                                    delegate: DetailRow {
                                        id: historyRow
                                        required property int index
                                        required property var modelData
                                        readonly property string kind: modelData.kind === "other" ? center.tr("clipboardOtherItem")
                                            : ColorSchemes.translate("clipboard." + modelData.kind)
                                        text: modelData.preview || center.tr("clipboardItem").arg(index + 1).arg(kind)
                                        detail: new Date(modelData.time).toLocaleString(Qt.locale(), Locale.ShortFormat)
                                        glyph: modelData.kind === "image" ? "\ue3f4" : "\ue14f"
                                        actionLabel: ColorSchemes.translate("clipboard.copyToClipboard")
                                        enabled: !historyWorker.running
                                        Accessible.name: `${actionLabel}: ${text}, ${detail}`
                                        onClicked: historyWorker.copy(modelData.id)
                                        onActiveFocusChanged: { if (activeFocus) popup.revealControl(historyRow) }
                                    }
                                }
                                PageNote {
                                    visible: historyWorker.fallback
                                    text: ColorSchemes.translate(historyWorker.status === "ClipboardHistoryDisabled"
                                        ? "clipboard.turnOnClipboardHistoryWithWin"
                                        : historyWorker.status === "AccessDenied" ? "clipboard.windowsDeniedAccessToClipboardHistory"
                                        : "clipboard.couldNotOpenHistory")
                                }
                                DetailRow {
                                    visible: historyWorker.fallback
                                    text: center.tr("clipboardWinShortcut")
                                    glyph: "\ue312"
                                    enabled: !quickTiles.running
                                    onClicked: {
                                        popup.close()
                                        quickTiles.act("ClipboardShortcut", "", "")
                                    }
                                }
                                DetailRow {
                                    visible: historyWorker.fallback
                                    text: ColorSchemes.translate("common.windowsSettings")
                                    glyph: "\ue89e"
                                    externalAction: true
                                    onClicked: center.openWindowsPage("clipboard")
                                }
                                PageNote {
                                    visible: popup.nativeLaunchFailed
                                    text: center.tr("windowsLaunchFailed")
                                    color: center.settings.errorColor
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        id: toolsPage
                        Layout.fillWidth: true
                        visible: popup.page === "accessibility"
                        spacing: 6
                        Repeater {
                            model: toolsPage.visible ? [
                                { id: "Magnifier", title: "magnifier", glyph: "\ue8ff", settings: "easeofaccess-magnifier" },
                                { id: "Narrator", title: "narrator", glyph: "\ue050", settings: "easeofaccess-narrator" },
                                { id: "Keyboard", title: "onScreenKeyboard", glyph: "\ue312", settings: "easeofaccess-keyboard" }
                            ] : []
                            delegate: DetailRow {
                                id: toolRow
                                required property var modelData
                                readonly property string reportedState: center.toolState(modelData.id)
                                readonly property bool fallback: reportedState === "Unknown" || reportedState === "Unavailable"
                                    || (quickTiles.feedbackSource === "Tools" && quickTiles.feedbackTarget === modelData.id
                                        && !!quickTiles.feedback?.error)
                                text: center.tr(modelData.title)
                                detail: center.toolDetail(modelData.id)
                                glyph: modelData.glyph
                                selected: reportedState === "On"
                                enabled: !quickTiles.running && (center.toolReady(modelData.id) || fallback)
                                externalAction: fallback
                                Accessible.role: fallback ? Accessible.Button : Accessible.CheckBox
                                Accessible.checked: selected
                                onClicked: {
                                    if (fallback)
                                        center.openWindowsPage(modelData.settings)
                                    else
                                        center.toggleTool(modelData.id)
                                }
                                onActiveFocusChanged: { if (activeFocus) popup.revealControl(toolRow) }
                            }
                        }
                        PageNote {
                            visible: quickTiles.feedbackSource === "Tools" && !!quickTiles.feedback
                            text: center.tileFeedback(quickTiles.feedback)
                            color: quickTiles.feedback?.error ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                        DetailRow {
                            text: center.tr("colorFilters")
                            glyph: "\ue3b7"
                            externalAction: true
                            onClicked: center.openWindowsPage("easeofaccess-colorfilter")
                        }
                        DetailRow {
                            text: center.tr("textSize")
                            glyph: "\ue245"
                            externalAction: true
                            onClicked: center.openWindowsPage("easeofaccess-display")
                        }
                        PageNote {
                            visible: popup.nativeLaunchFailed
                            text: center.tr("windowsLaunchFailed")
                            color: center.settings.errorColor
                        }
                    }

                    ColumnLayout {
                        id: connectionPage
                        Layout.fillWidth: true
                        visible: popup.page === "hotspot" || popup.page === "vpn"
                        spacing: 6
                        readonly property bool hotspotPage: popup.page === "hotspot"
                        readonly property bool showFeedback: !!quickTiles.feedback
                            && quickTiles.feedbackSource === (hotspotPage ? "Hotspot" : "Vpn")

                        PageNote {
                            text: connectionPage.hotspotPage ? center.hotspotDetail : center.tr("vpnNativeOnly")
                        }
                        LoadingLine {
                            Layout.fillWidth: true
                            visible: running
                            running: quickTiles.running && (!quickTiles.state?.vpn || quickTiles.actingOn !== "")
                            color: center.settings.accentColor
                        }
                        DetailRow {
                            visible: connectionPage.hotspotPage && center.hotspotReady
                            text: center.tr("hotspot")
                            detail: center.hotspotDetail
                            glyph: "\ue1e2"
                            selected: center.hotspotOn
                            enabled: !quickTiles.running
                            Accessible.role: Accessible.CheckBox
                            Accessible.checked: selected
                            onClicked: quickTiles.act("Hotspot", selected ? "Off" : "On", "")
                        }
                        PageNote {
                            visible: !connectionPage.hotspotPage && (center.vpnState?.partial === true || center.vpnProfiles.length === 0)
                            text: center.vpnState?.partial ? center.tr("vpnReadFailed") : center.vpnDetail
                        }
                        Repeater {
                            model: popup.page === "vpn" ? center.vpnProfiles : []
                            delegate: DetailRow {
                                id: vpnRow
                                required property var modelData
                                readonly property bool disconnected: modelData.status === "Disconnected"
                                text: modelData.name
                                detail: (selected ? ColorSchemes.translate("common.connected")
                                    : disconnected ? center.tr("vpnDisconnected")
                                    : center.tr("checking")) + (modelData.shared ? " · " + center.tr("vpnAllUsers") : "")
                                glyph: "\ue0da"
                                selected: modelData.status === "Connected"
                                enabled: !quickTiles.running && (selected || disconnected)
                                actionLabel: ColorSchemes.translate(selected ? "bluetooth.disconnect" : "bluetooth.connect")
                                Accessible.name: `${actionLabel}: ${text}, ${detail}`
                                onClicked: quickTiles.act("Vpn", selected ? "Disconnect" : "Connect", modelData.id)
                                onActiveFocusChanged: { if (activeFocus) popup.revealControl(vpnRow) }
                            }
                        }
                        PageNote {
                            visible: connectionPage.showFeedback
                            text: center.tileFeedback(quickTiles.feedback)
                            color: quickTiles.feedback?.error ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                        DetailRow {
                            text: ColorSchemes.translate("common.windowsSettings")
                            glyph: "\ue89e"
                            enabled: quickTiles.actingOn === ""
                            onClicked: center.openWindowsPage(connectionPage.hotspotPage ? "network-mobilehotspot" : "network-vpn")
                        }
                        PageNote {
                            visible: popup.nativeLaunchFailed
                            text: center.tr("windowsLaunchFailed")
                            color: center.settings.errorColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.displayPage
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            visible: popup.page === "refreshRate" && Displays.DisplaysState.pending !== null
                                && Displays.DisplaysState.pending.id !== "projection"
                            PageNote {
                                text: ColorSchemes.translate("displays.keepPrompt")
                            }
                            ToneButton {
                                text: ColorSchemes.translate("displays.keep")
                                enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                onClicked: Displays.DisplaysState.keep()
                            }
                            ToneButton {
                                text: ColorSchemes.translate("displays.revert").arg(Displays.DisplaysState.countdown.seconds)
                                enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                onClicked: Displays.DisplaysState.revert()
                            }
                        }
                        Repeater {
                            model: popup.displayPage ? (popup.page === "hdr" ? center.hdrMonitors : center.displayMonitors) : []
                            delegate: ColumnLayout {
                                required property var modelData
                                readonly property var displayMode: modelData.display
                                readonly property var rates: displayMode.modes.find(mode => mode.width === displayMode.width
                                    && mode.height === displayMode.height)?.rates ?? []
                                Layout.fillWidth: true
                                spacing: 4

                                ToneButton {
                                    Layout.fillWidth: true
                                    visible: popup.page === "hdr"
                                    text: ColorSchemes.translate("displays.hdrOn").arg(modelData.name)
                                    selected: displayMode.hdrOn
                                    enabled: Displays.DisplaysState.canChange
                                    Accessible.role: Accessible.CheckBox
                                    Accessible.checked: selected
                                    onClicked: Displays.DisplaysState.setHdr(modelData.id, !displayMode.hdrOn, modelData.name)
                                }
                                PowerChoice {
                                    visible: popup.page === "refreshRate"
                                    heading: ColorSchemes.translate("displays.refreshRateOf").arg(modelData.name)
                                    options: rates.map(rate => ({ id: String(rate), name: DisplayLogic.rateLabel(rate, rates) }))
                                    selectedId: String(displayMode.rate)
                                    placeholder: center.tr("displayHertz").arg(displayMode.hz)
                                    enabled: rates.length > 1 && Displays.DisplaysState.canChange
                                    onSelected: id => {
                                        const rate = Number(id)
                                        if (rate !== displayMode.rate) {
                                            Displays.DisplaysState.setMode(modelData.id, displayMode.width, displayMode.height,
                                                rate, DisplayLogic.modeLabel(displayMode.width, displayMode.height,
                                                    rate, rates, ColorSchemes.translate))
                                        }
                                    }
                                }
                            }
                        }
                        PageNote {
                            text: Displays.DisplaysState.error || (!Displays.DisplaysState.state
                                ? center.tr("checking") : popup.page === "hdr" && center.hdrMonitors.length === 0
                                ? center.tr("hdrUnavailable") : popup.page === "refreshRate" && center.displayMonitors.length === 0
                                ? center.unavailableDetail : "")
                            visible: text !== ""
                        }
                        DetailRow {
                            text: ColorSchemes.translate("common.windowsSettings")
                            glyph: "\ue89e"
                            enabled: Displays.DisplaysState.canChange
                            onClicked: center.openWindowsPage(popup.page === "hdr" ? "display" : "display-advanced")
                        }
                        PageNote {
                            visible: popup.nativeLaunchFailed
                            text: center.tr("windowsLaunchFailed")
                            color: center.settings.errorColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.page === "energy"
                        spacing: 6

                        PowerChoice {
                            heading: center.tr("powerPlan")
                            options: PowerPlans.plans
                            selectedId: center.activePlanId
                            placeholder: center.planPlaceholder
                            onSelected: id => PowerPlans.selectPlan(id)
                        }
                        PowerChoice {
                            heading: center.tr(battery.available ? "powerModePluggedIn" : "powerMode")
                            options: center.modesReady ? center.localizedModes : []
                            selectedId: PowerModes.acModeId
                            placeholder: center.tr(center.powerBusy ? "loading" : "unavailableForThisPlan")
                            onSelected: id => PowerModes.setMode(id, "ac")
                        }
                        PowerChoice {
                            visible: battery.available && center.modesReady
                            heading: center.tr("powerModeOnBattery")
                            options: center.localizedModes
                            selectedId: PowerModes.dcModeId
                            onSelected: id => PowerModes.setMode(id, "dc")
                        }
                        LoadingLine {
                            Layout.fillWidth: true
                            visible: running
                            running: center.powerBusy
                            color: center.settings.accentColor
                        }
                        PageNote {
                            readonly property string error: PowerPlans.error || PowerModes.error
                            text: error || center.tr("availablePowerModesDependOnThe")
                            color: error ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 31
                        radius: height / 2
                        color: center.settings.popupCardColor
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6
                            Glyph {
                                text: "\ue8b5"
                                color: center.settings.accentColor
                                Accessible.ignored: true
                            }
                            PanelText {
                                Layout.fillWidth: true
                                text: center.uptimeText(session.uptime)
                                elide: Text.ElideRight
                                font: center.settings.popupSmallFont
                                color: center.settings.popupSecondaryTextColor
                            }
                            Glyph {
                                visible: battery.available
                                text: center.batteryIcon(battery.data.percent, battery.data.charging)
                                color: center.theme.colors.success
                                Accessible.ignored: true
                            }
                            PanelText {
                                visible: battery.available
                                text: battery.data.charging ? ColorSchemes.translate("controlCenter.charging").arg(battery.data.percent)
                                    : ColorSchemes.translate("format.percent").arg(battery.data.percent)
                                font: center.settings.popupSmallFont
                                color: center.settings.popupSecondaryTextColor
                            }
                        }
                    }
                }
            }

            PanelMenu {
                id: choiceMenu
                property PowerChoice owner: null
                Instantiator {
                    model: choiceMenu.owner?.options ?? []
                    delegate: MenuOption {
                        required property var modelData
                        text: modelData.name
                        current: modelData.id === choiceMenu.owner?.selectedId
                        onTriggered: choiceMenu.owner?.selected(modelData.id)
                    }
                    onObjectAdded: (index, object) => choiceMenu.insertItem(index, object)
                    onObjectRemoved: (index, object) => choiceMenu.removeItem(object)
                }
            }

            PanelMenu {
                id: screenMenu
                Instantiator {
                    model: center.brightnessTargets
                    delegate: MenuOption {
                        required property var modelData
                        text: modelData?.name ?? ""
                        current: modelData === center.brightnessTarget
                        onTriggered: center.brightnessMonitor = modelData.monitor
                    }
                    onObjectAdded: (index, object) => screenMenu.insertItem(index, object)
                    onObjectRemoved: (index, object) => screenMenu.removeItem(object)
                }
            }

            PanelMenu {
                id: speakerMenu
                Instantiator {
                    model: speakers.devices
                    delegate: MenuOption {
                        required property var modelData
                        text: modelData.name
                        current: modelData.current
                        onTriggered: {
                            if (!modelData.current) {
                                speakerWheel.reset()
                                speakers.setDevice(modelData.id)
                            }
                        }
                    }
                    onObjectAdded: (index, object) => speakerMenu.insertItem(index, object)
                    onObjectRemoved: (index, object) => speakerMenu.removeItem(object)
                }
                MenuOption {
                    text: ColorSchemes.translate("common.soundSettings")
                    trailingGlyph: "\ue89e"
                    onTriggered: center.openUrl("ms-settings:sound")
                }
            }

            PanelMenu {
                id: microphoneMenu
                Instantiator {
                    model: microphone.devices
                    delegate: MenuOption {
                        required property var modelData
                        text: modelData.name
                        current: modelData.current
                        onTriggered: {
                            if (!modelData.current) {
                                micWheel.reset()
                                microphone.setDevice(modelData.id)
                            }
                        }
                    }
                    onObjectAdded: (index, object) => microphoneMenu.insertItem(index, object)
                    onObjectRemoved: (index, object) => microphoneMenu.removeItem(object)
                }
                MenuOption {
                    text: ColorSchemes.translate("common.soundSettings")
                    trailingGlyph: "\ue89e"
                    onTriggered: center.openUrl("ms-settings:sound")
                }
            }

            PanelMenu {
                id: settingsMenu
                separators: 1
                width: Math.min(222, surface.width - 16)

                MenuOption { text: ColorSchemes.translate("controlCenter.windowsUpdate"); onTriggered: center.openUrl("ms-settings:windowsupdate") }
                MenuOption { text: ColorSchemes.translate("controlCenter.networkInternet"); onTriggered: center.openUrl("ms-settings:network-status") }
                MenuOption { text: ColorSchemes.translate("controlCenter.bluetoothDevices"); onTriggered: center.openUrl("ms-settings:bluetooth") }
                MenuOption { text: ColorSchemes.translate("controlCenter.sound"); onTriggered: center.openUrl("ms-settings:sound") }
                MenuOption { text: ColorSchemes.translate("common.notifications"); onTriggered: center.openUrl("ms-settings:notifications") }
                MenuOption { text: ColorSchemes.translate("controlCenter.powerBattery"); onTriggered: center.openUrl("ms-settings:powersleep") }
                MenuOption { text: ColorSchemes.translate("controlCenter.apps"); onTriggered: center.openUrl("ms-settings:appsfeatures") }
                MenuOption { text: ColorSchemes.translate("controlCenter.accounts"); onTriggered: center.openUrl("ms-settings:yourinfo") }
                MenuOption { text: ColorSchemes.translate("controlCenter.privacySecurity"); onTriggered: center.openUrl("ms-settings:privacy") }
                MenuSeparator { implicitHeight: 8 }
                MenuOption { text: ColorSchemes.translate("controlCenter.allSettings"); onTriggered: center.openUrl("ms-settings:") }
            }

            PanelMenu {
                id: powerMenu
                separators: 1
                width: Math.min(190, surface.width - 16)
                MenuOption { text: ColorSchemes.translate("common.lock"); onTriggered: { popup.close(); session.run("lock") } }
                MenuOption { text: ColorSchemes.translate("common.sleep"); onTriggered: { popup.close(); session.run("sleep") } }
                MenuOption { text: ColorSchemes.translate("common.signOut"); onTriggered: { popup.close(); session.run("signout") } }
                MenuSeparator { implicitHeight: 8 }
                MenuOption { text: ColorSchemes.translate("common.restart"); warning: true; onTriggered: { popup.close(); session.run("restart") } }
                MenuOption { text: ColorSchemes.translate("common.shutDown"); warning: true; onTriggered: { popup.close(); session.run("shutdown") } }
            }
        }
    }
}
