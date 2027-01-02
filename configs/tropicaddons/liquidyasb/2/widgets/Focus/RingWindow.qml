import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Common
import "../_optical" as Glass

// A ringing alarm or timer where the bar cannot show it: hidden, or under a full-screen app
PopupWindow {
    id: ring
    required property Item host
    readonly property var theme: host.theme
    property real reveal: 0
    property bool wanted: false
    // Kept while the window closes
    property var news: ({ kind: "alarm", title: "", text: "" })

    function appear(what) { news = what; wanted = true; settle(); show(); fade.to = 1; fade.restart() }
    function leave() { if (!wanted) return; wanted = false; fade.to = 0; fade.restart() }
    function settle() { place(host, host.bar.edge, theme.popup.gap, "center") }

    objectName: "ringing"
    title: news.kind === "timer" ? Strings.tr("Timer") : Strings.tr("Alarm")
    width: 290
    height: column.implicitHeight + 32
    // Never takes focus while you type
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint | Qt.WindowDoesNotAcceptFocus
    onHeightChanged: if (visible) settle()
    Glass.Move {
        id: fade
        target: ring; name: "reveal"
        duration: ring.host.reducedMotion ? 0 : to === 1 ? ring.theme.popup.openDuration : ring.theme.popup.closeDuration
        curve: to === 1 ? Easing.OutCubic : Easing.InCubic
        onFinished: if (to === 0) ring.hide()
    }
    Backdrop { bar: ring.visible ? ring.host.Window.window : null; item: surface }
    Rectangle {
        id: surface
        anchors.fill: parent
        radius: ring.theme.popup.radius
        color: ring.theme.popup.background
        border.width: 1
        border.color: ring.theme.popup.border
        opacity: ring.reveal
        scale: 0.85 + ring.reveal*0.15
        transformOrigin: ring.host.bar.edge === "bottom" ? Item.Bottom : Item.Top
        Glass.PopupLight { systemReducedMotion: ring.host.reducedMotion }
        ColumnLayout {
            id: column
            x: 16; y: 16
            width: parent.width - 32
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Glass.Symbol { text: ring.news.kind === "timer" ? "\ue425" : "\ue855"; size: 30; color: ring.news.kind === "timer" ? ring.host.timerInk : ring.host.alarmInk }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Glass.PanelText { theme: ring.theme; Layout.fillWidth: true; objectName: "ringTitle"; text: ring.news.title; size: 16; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 3 }
                    Glass.PanelText { theme: ring.theme; Layout.fillWidth: true; visible: text !== ""; text: ring.news.text; rank: 1 }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Glass.GlassAction { Layout.fillWidth: true; Layout.preferredWidth: 1; systemReducedMotion: ring.host.reducedMotion; text: Strings.tr("Snooze %1 min").arg(ring.host.snoozeMinutes); onClicked: ring.host.alarms.snooze(ring.host.snoozeMinutes) }
                Glass.GlassAction { Layout.fillWidth: true; Layout.preferredWidth: 1; systemReducedMotion: ring.host.reducedMotion; primary: true; text: Strings.tr("Stop"); onClicked: ring.host.alarms.stop() }
            }
        }
    }
}
