import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../bus"

// Premium Battery — flat pill, status colours.
// Hover grows the COMPACT charge card out of the bar in the shared
// popout panel (layouts/Popout.qml): the ring, the level bar. A click
// grows the full battery panel out of the bar under the widget
// (layouts/YasbIslandDrawer.qml) — the big ring, the level with its
// health line, and the way into Windows' power settings.
Item {
    id: root
    required property BarBase bar
    readonly property Theme theme: bar.theme

    readonly property bool present: battery.available
    readonly property int percent: battery.data.percent
    readonly property bool charging: battery.data.charging
    readonly property color stateColorIcon: charging ? theme.colors.success
        : percent <= ControlBus.batteryCriticalThreshold ? theme.colors.critical
        : percent <= ControlBus.batteryLowThreshold ? theme.colors.warning
        : theme.colors.text
    readonly property color stateColorPopup: charging ? theme.colors.success
        : percent <= ControlBus.batteryCriticalThreshold ? theme.colors.critical
        : percent <= ControlBus.batteryLowThreshold ? theme.colors.warning
        : root.accentColor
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

    // The shared popout panel on the bar
    readonly property var popoutPanel: bar.popout ?? null

    // Warn once at each configured threshold during a discharge cycle.
    // Re-arm after the battery has recovered above the configured low threshold.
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
        Behavior on color { ColorAnimation { duration: 150 } }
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
                Behavior on color { ColorAnimation { duration: 150 } }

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
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.MiddleButton
            onClicked: Qt.openUrlExternally("ms-settings:powersleep")
        }
    }

    // ─────────────────────────────────────────
    // THE POPOUT — the compact charge card in the bar's shared panel
    // ─────────────────────────────────────────
    property Component popout: Component {
        ColumnLayout {
            spacing: 8

            // The charge in a small ring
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
        }
    }
}
