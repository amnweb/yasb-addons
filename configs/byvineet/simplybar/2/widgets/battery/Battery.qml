import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../layouts"
import "../bus"

Item {
    id: root
    required property BarBase bar
    readonly property Theme theme: bar.theme

    readonly property bool present: battery.available
    readonly property int percent: battery.data.percent
    readonly property bool charging: battery.data.charging
    readonly property real healthPct: Number(battery.data.health ?? 0)
    readonly property int cycleCount: Number(battery.data.cycleCount ?? 0)
    readonly property real powerRateW: Math.abs(Number(battery.data.rate ?? 0))
    readonly property real voltageV: Number(battery.data.voltage ?? 0)
    readonly property bool suppressPopout: batteryDrawer.shown

    readonly property string powerModeScriptPath: FileStore.resolve(Qt.resolvedUrl("power-mode.ps1"))
    property string activePowerMode: "balanced"
    property bool powerModeSupported: true
    property bool powerModeApplying: false

    function refreshPowerMode(): void {
        if (!powerModeScriptPath || powerModeReader.running || powerModeApplying)
            return
        powerModeReader.command = [
            "powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", powerModeScriptPath, "-Action", "get"
        ]
        powerModeReader.run()
    }

    function setWindowsPowerMode(modeId: string): void {
        const clean = String(modeId || "balanced").toLowerCase()
        if (clean === activePowerMode || powerModeApplying)
            return
        activePowerMode = clean
        if (!powerModeScriptPath)
            return
        powerModeApplying = true
        powerModeSetter.command = [
            "powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", powerModeScriptPath, "-Action", "set", "-Mode", clean
        ]
        powerModeSetter.run()
    }

    Process {
        id: powerModeReader
        onFinished: {
            try {
                const parsed = JSON.parse(String(output || "").trim())
                if (parsed && parsed.mode)
                    root.activePowerMode = String(parsed.mode).toLowerCase()
                if (parsed && parsed.supported !== undefined)
                    root.powerModeSupported = Boolean(parsed.supported)
            } catch (e) { }
        }
    }

    Process {
        id: powerModeSetter
        onFinished: {
            root.powerModeApplying = false
            try {
                const parsed = JSON.parse(String(output || "").trim())
                if (parsed && parsed.mode)
                    root.activePowerMode = String(parsed.mode).toLowerCase()
            } catch (e) { }
        }
        onFailed: root.powerModeApplying = false
    }

    Hotkey {
        keys: (ControlBus.batteryEnabled && root.present) ? ControlBus.batteryHotkey.trim() : ""
        onActivated: batteryDrawer.toggle()
    }

    Component.onDestruction: batteryDrawer.hide()

    readonly property color stateColorIcon: charging ? theme.colors.success
        : percent <= ControlBus.batteryCriticalThreshold ? theme.colors.critical
        : percent <= ControlBus.batteryLowThreshold ? theme.colors.warning
        : theme.colors.text
    readonly property color stateColorPopup: charging ? theme.colors.success
        : percent <= ControlBus.batteryCriticalThreshold ? theme.colors.critical
        : percent <= ControlBus.batteryLowThreshold ? theme.colors.warning
        : root.accentColor
    readonly property color healthColor: healthPct <= 0 ? theme.colors.textSecondary
        : healthPct >= 80 ? theme.colors.success
        : healthPct >= 60 ? theme.colors.warning
        : theme.colors.critical
    readonly property color accentColor: theme.colors.accent

    implicitWidth: (ControlBus.batteryEnabled && present) ? Math.round(row.implicitWidth + 20) : 0
    implicitHeight: (ControlBus.batteryEnabled && present) ? 28 : 0
    visible: ControlBus.batteryEnabled && present

    // Material Symbols Rounded ligatures, picked by charge level
    readonly property var levelGlyphs: [
        "battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar",
        "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_6_bar",
        "battery_6_bar", "battery_6_bar", "battery_full"
    ]
    readonly property var chargingGlyphs: [
        "battery_charging_20", "battery_charging_20", "battery_charging_30",
        "battery_charging_50", "battery_charging_50", "battery_charging_60",
        "battery_charging_80", "battery_charging_80", "battery_charging_90",
        "battery_charging_90", "battery_charging_full"
    ]

    function glyph() {
        const level = Math.round(Math.max(0, Math.min(100, percent)) / 10)
        return charging ? chargingGlyphs[level] : levelGlyphs[level]
    }

    readonly property string timeRemainingText: {
        const raw = battery.data.timeRemaining ?? battery.data.time_remaining ?? 0
        const secs = Number(raw)
        if (!isFinite(secs) || secs <= 0)
            return ""
        const totalMins = Math.round(secs / 60)
        const hrs = Math.floor(totalMins / 60)
        const mins = totalMins % 60
        if (hrs > 0)
            return mins > 0 ? `${hrs}h ${mins}m` : `${hrs}h`
        return `${Math.max(1, mins)}m`
    }

    property int lastLowBatteryAlert: 0

    Process { id: lowBatteryToast }

    function sendLowBatteryToast(threshold: int): void {
        const critical = threshold === ControlBus.batteryCriticalThreshold
        const titleTemplate = critical ? ControlBus.batteryCriticalAlertTitle : ControlBus.batteryLowAlertTitle
        const messageTemplate = critical ? ControlBus.batteryCriticalAlertMessage : ControlBus.batteryLowAlertMessage
        const title = String(titleTemplate || (critical ? qsTr("Battery critically low") : qsTr("Low battery"))).trim()
        const fallback = critical
            ? qsTr("Battery is at %1%. Connect your charger now.")
            : qsTr("Battery is at %1%. Consider connecting your charger.")
        const body = String(messageTemplate || fallback).replace(/%1|\{percent\}/gi, String(percent)).trim()
        const safeTitle = title.length > 0 ? title : (critical ? qsTr("Battery critically low") : qsTr("Low battery"))
        const safeBody = body.length > 0 ? body : fallback.replace("%1", String(percent))
        const xml = s => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        const t = xml(safeTitle).replace(/'/g, "''")
        const b = xml(safeBody).replace(/'/g, "''")
        const ps = `[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null;` +
            `[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null;` +
            `$x = New-Object Windows.Data.Xml.Dom.XmlDocument;` +
            `$x.LoadXml('<toast><visual><binding template="ToastText02"><text id="1">${t}</text><text id="2">${b}</text></binding></visual></toast>');` +
            `$n = [Windows.UI.Notifications.ToastNotification]::new($x);` +
            `[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('YASB').Show($n)`
        lowBatteryToast.command = ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command", ps]
        lowBatteryToast.run()
    }

    function checkLowBattery(): void {
        if (!ControlBus.batteryAlertsEnabled) {
            lastLowBatteryAlert = 0
            return
        }
        if (!present || charging)
            return
        const low = ControlBus.batteryLowThreshold
        const critical = ControlBus.batteryCriticalThreshold
        if (percent > low) {
            lastLowBatteryAlert = 0
            return
        }
        if (percent <= critical && lastLowBatteryAlert !== critical) {
            lastLowBatteryAlert = critical
            sendLowBatteryToast(critical)
        } else if (percent <= low && percent > critical && lastLowBatteryAlert === 0) {
            lastLowBatteryAlert = low
            sendLowBatteryToast(low)
        }
    }

    onPercentChanged: checkLowBattery()
    onChargingChanged: checkLowBattery()

    Connections {
        target: ControlBus
        function onBatteryAlertsEnabledChanged() { root.checkLowBattery() }
        function onBatteryLowThresholdChanged() { root.checkLowBattery() }
        function onBatteryCriticalThresholdChanged() { root.checkLowBattery() }
    }

    Timer {
        interval: 1800
        running: true
        repeat: false
        onTriggered: root.checkLowBattery()
    }

    BatteryMonitor { id: battery }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "transparent"
        border.width: 0
        scale: area.pressed ? 0.96 : 1.0
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6

            Text {
                id: batteryIcon
                anchors.verticalCenter: parent.verticalCenter
                text: root.glyph()
                textFormat: Text.PlainText
                color: root.stateColorIcon
                font.family: root.theme.bar.iconFont.family
                font.pixelSize: root.theme.bar.iconFont.pixelSize

                SequentialAnimation on opacity {
                    running: root.charging
                    loops: Animation.Infinite
                    alwaysRunToEnd: false
                    NumberAnimation { from: 1.0; to: 0.35; duration: 850; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 0.35; to: 1.0; duration: 850; easing.type: Easing.InOutSine }
                }
                onOpacityChanged: if (!root.charging && opacity !== 1.0) opacity = 1.0
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.percent + "%"
                textFormat: Text.PlainText
                color: root.stateColorIcon
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    Qt.openUrlExternally("ms-settings:powersleep")
                else
                    batteryDrawer.toggle()
            }
        }
    }

    // THE POPOUT — compact hover card in the bar's shared panel
    property Component popout: Component {
        ColumnLayout {
            spacing: 8

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 2
                implicitWidth: 68
                implicitHeight: 68

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    smooth: true

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: Qt.alpha(root.theme.colors.text, 0.12)
                        strokeWidth: 6
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: 34
                            centerY: 34
                            radiusX: 32
                            radiusY: 32
                            startAngle: -90
                            sweepAngle: 360
                        }
                    }

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: root.charging ? root.theme.colors.accent : root.stateColorPopup
                        strokeWidth: 6
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: 34
                            centerY: 34
                            radiusX: 32
                            radiusY: 32
                            startAngle: -90
                            sweepAngle: Math.max(0.5, 360 * Math.max(0, Math.min(100, root.percent)) / 100)
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.percent + "%"
                        color: root.theme.colors.text
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.charging ? qsTr("Charging") : qsTr("On battery")
                        color: root.theme.colors.text
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 9
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: root.timeRemainingText !== ""
                text: root.charging ? qsTr("%1 to full").arg(root.timeRemainingText) : qsTr("%1 left").arg(root.timeRemainingText)
                color: root.theme.colors.textSecondary
                font.family: root.theme.popup.font.family
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: root.healthPct > 0
                text: root.powerRateW > 0.05
                    ? qsTr("Health %1% · %2 W").arg(Math.round(root.healthPct)).arg(root.powerRateW.toFixed(1))
                    : qsTr("Health %1%").arg(Math.round(root.healthPct))
                color: root.theme.colors.textTertiary
                font.family: root.theme.popup.font.family
                font.pixelSize: 10
            }
        }
    }

    // CLICK DRAWER — Health metrics + Power Mode toggle (closes on outside click)
    IslandDrawer {
        id: batteryDrawer

        bar: root.bar
        anchorItem: root
        edge: root.bar.edge
        align: "center"
        padding: 16
        cornerRadius: root.theme.popup.radius

        onShownChanged: {
            if (shown)
                root.refreshPowerMode()
        }

        Item {
            implicitWidth: 250
            implicitHeight: batteryCol.implicitHeight

            ColumnLayout {
                id: batteryCol
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 10

            // Charge hero card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(84, heroRow.implicitHeight + 24)
                radius: 15
                color: root.theme.colors.card
                border.width: 1
                border.color: root.theme.colors.cardBorder

                RowLayout {
                    id: heroRow
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Item {
                        implicitWidth: 60
                        implicitHeight: 60

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            smooth: true

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: Qt.alpha(root.theme.colors.text, 0.12)
                                strokeWidth: 5
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 30
                                    centerY: 30
                                    radiusX: 27
                                    radiusY: 27
                                    startAngle: -90
                                    sweepAngle: 360
                                }
                            }

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: root.charging ? root.theme.colors.accent : root.stateColorPopup
                                strokeWidth: 5
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 30
                                    centerY: 30
                                    radiusX: 27
                                    radiusY: 27
                                    startAngle: -90
                                    sweepAngle: Math.max(0.5, 360 * Math.max(0, Math.min(100, root.percent)) / 100)
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: root.percent + "%"
                            color: root.theme.colors.text
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: root.charging ? qsTr("Charging") : qsTr("Discharging")
                            color: root.theme.colors.text
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: root.timeRemainingText !== ""
                                ? (root.charging
                                    ? qsTr("%1 until full").arg(root.timeRemainingText)
                                    : qsTr("%1 remaining").arg(root.timeRemainingText))
                                : (root.charging ? qsTr("Plugged in") : qsTr("Estimating time..."))
                            color: root.theme.colors.textSecondary
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 11
                        }
                    }

                    SbIconButton {
                        theme: root.theme
                        Layout.alignment: Qt.AlignTop
                        glyph: "tune"
                        iconSize: 15
                        boxSize: 28
                        cornerRadius: 14
                        tip: qsTr("Windows Power settings")
                        iconColor: root.theme.colors.textSecondary
                        onClicked: {
                            batteryDrawer.close()
                            Qt.openUrlExternally("ms-settings:powersleep")
                        }
                    }
                }
            }

            // Battery Health Metrics (2x2 grid)
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                component HealthMetricCard: Rectangle {
                    id: metricCard
                    property string label: ""
                    property string valueText: "—"
                    property color valueColor: root.theme.colors.text
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: 13
                    color: root.theme.colors.card
                    border.width: 1
                    border.color: root.theme.colors.cardBorder

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 2

                        Text {
                            text: metricCard.label
                            color: root.theme.colors.textTertiary
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 10
                        }

                        Text {
                            text: metricCard.valueText
                            color: metricCard.valueColor
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }
                }

                HealthMetricCard {
                    label: qsTr("Battery Health")
                    valueText: root.healthPct > 0 ? `${root.healthPct.toFixed(1)}%` : "—"
                    valueColor: root.healthColor
                }

                HealthMetricCard {
                    label: qsTr("Cycle Count")
                    valueText: root.cycleCount > 0 ? String(root.cycleCount) : "—"
                }

                HealthMetricCard {
                    label: root.charging ? qsTr("Charge Rate") : qsTr("Power Draw")
                    valueText: root.powerRateW > 0.05 ? `${root.powerRateW.toFixed(1)} W` : "—"
                }

                HealthMetricCard {
                    label: qsTr("Voltage")
                    valueText: root.voltageV > 0 ? `${root.voltageV.toFixed(2)} V` : "—"
                }
            }

            // Windows Power Mode Toggle
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Power Mode")
                        color: root.theme.colors.textSecondary
                        font.family: root.theme.popup.font.family
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    Row {
                        visible: root.powerModeApplying
                        spacing: 4

                        SbGlyph {
                            id: powerApplyGlyph
                            theme: root.theme
                            anchors.verticalCenter: parent.verticalCenter
                            text: "progress_activity"
                            color: root.theme.colors.accent
                            font.pixelSize: 12
                            RotationAnimation on rotation {
                                running: root.powerModeApplying
                                from: 0
                                to: 360
                                duration: 850
                                loops: Animation.Infinite
                                onStopped: powerApplyGlyph.rotation = 0
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Applying...")
                            color: root.theme.colors.accent
                            font.family: root.theme.popup.font.family
                            font.pixelSize: 10
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: 11
                    color: root.theme.colors.control
                    border.width: 1
                    border.color: root.theme.colors.cardBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        spacing: 4

                        Repeater {
                            model: [
                                { id: "efficiency", label: qsTr("Efficiency"), glyph: "eco" },
                                { id: "balanced", label: qsTr("Balanced"), glyph: "balance" },
                                { id: "performance", label: qsTr("Perf"), glyph: "bolt" }
                            ]
                            delegate: Rectangle {
                                id: modeBtn
                                required property var modelData
                                readonly property bool selected: root.activePowerMode === modelData.id
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.fillHeight: true
                                radius: 9
                                color: selected
                                    ? Qt.alpha(root.theme.colors.accent, root.theme.dark ? 0.24 : 0.16)
                                    : (modeArea.containsMouse ? root.theme.colors.hover : "transparent")
                                border.width: selected ? 1 : 0
                                border.color: Qt.alpha(root.theme.colors.accent, 0.45)

                                Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    SbGlyph {
                                        theme: root.theme
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modeBtn.modelData.glyph
                                        font.family: root.theme.bar.iconFont.family
                                        font.pixelSize: 13
                                        color: modeBtn.selected ? root.theme.colors.accent : root.theme.colors.textSecondary
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modeBtn.modelData.label
                                        font.family: root.theme.popup.font.family
                                        font.pixelSize: 11
                                        font.weight: modeBtn.selected ? Font.DemiBold : Font.Medium
                                        color: modeBtn.selected ? root.theme.colors.accent : root.theme.colors.text
                                    }
                                }

                                MouseArea {
                                    id: modeArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.powerModeSupported && !root.powerModeApplying
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setWindowsPowerMode(modeBtn.modelData.id)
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
