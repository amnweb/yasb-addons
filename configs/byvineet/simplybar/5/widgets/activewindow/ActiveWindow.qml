pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../bus"

// ActiveWindow — compact focused-window pill powered by YASB 3's native ActiveWindowTracker.
// Zero polling overhead.
Item {
    id: root

    required property BarBase bar

    property real popoutCornerRadius: bar.theme.popup.radius
    property real popoutPadding: 14

    readonly property var winInfo: tracker.window || ({})
    readonly property real windowHwnd: Number(winInfo.hwnd || 0)
    readonly property string windowTitle: String(winInfo.title || "").trim()
    readonly property string processName: {
        const proc = winInfo.process
        if (proc && proc.name)
            return String(proc.name).replace(/\.exe$/i, "").trim()
        return String(winInfo.app_name || "").trim()
    }
    readonly property int processId: {
        const proc = winInfo.process
        return proc ? (Number(proc.pid) || 0) : 0
    }
    readonly property string windowIcon: String(tracker.icon || "")
    readonly property bool hasWindow: tracker.hasWindow && (windowTitle.length > 0 || processName.length > 0)
    readonly property bool shown: ControlBus.activeWindowEnabled && hasWindow

    visible: shown
    implicitWidth: shown ? Math.min(ControlBus.activeWindowMaxWidth, pillRow.implicitWidth + 18) : 0
    implicitHeight: shown ? 28 : 0

    ActiveWindowTracker {
        id: tracker
        screenName: root.bar.screenName || ""
        monitorExclusive: false
    }

    function iconForProcess(name: string): string {
        const n = String(name || "").toLowerCase()
        if (n.includes("code") || n.includes("cursor") || n.includes("studio") || n.includes("idea"))
            return "code"
        if (n.includes("chrome") || n.includes("edge") || n.includes("firefox") || n.includes("brave") || n.includes("zen"))
            return "language"
        if (n.includes("terminal") || n.includes("powershell") || n.includes("cmd") || n.includes("wt"))
            return "terminal"
        if (n.includes("explorer"))
            return "folder"
        if (n.includes("spotify") || n.includes("music") || n.includes("vlc"))
            return "music_note"
        if (n.includes("discord") || n.includes("slack") || n.includes("teams") || n.includes("telegram"))
            return "chat"
        return "web_asset"
    }

    RowLayout {
        id: pillRow
        anchors.centerIn: parent
        spacing: 6
        width: Math.min(ControlBus.activeWindowMaxWidth - 16, implicitWidth)

        Item {
            visible: ControlBus.activeWindowShowIcon
            implicitWidth: Math.max(14, ControlBus.barIconSize - 1)
            implicitHeight: implicitWidth
            Layout.alignment: Qt.AlignVCenter

            Image {
                anchors.fill: parent
                visible: root.windowIcon.length > 0 && status === Image.Ready
                source: root.windowIcon
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }

            SbGlyph {
                theme: root.bar.theme
                anchors.centerIn: parent
                visible: root.windowIcon.length === 0
                text: root.iconForProcess(root.processName)
                color: root.bar.theme.colors.accent
                font.pixelSize: Math.max(13, ControlBus.barIconSize - 1)
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.windowTitle.length > 0 && !(ControlBus.prefs.activeWindowAppName && root.processName.length > 0) ? root.windowTitle : root.processName
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.bar.theme.colors.text
            font.family: root.bar.theme.bar.font.family
            font.pixelSize: Math.max(11, ControlBus.barFontSize - 1)
            font.weight: Font.Medium
        }
    }

    SbHotkey {
        action: "activeWindowHotkey"
        keys: ControlBus.activeWindowEnabled ? ControlBus.activeWindowHotkey.trim() : ""
        onActivated: if (root.shown) root.bar.popout?.togglePin(root)
    }

    // Hover preview card shown inside the shared Popout window
    property Component popout: Component {
        ColumnLayout {
            id: card
            // Set on the rows: a layout overrides its own implicitWidth
            readonly property int contentWidth: 320
            spacing: 12

            // Only alive while the popup is, so nothing is tracked otherwise
            TaskbarApps { id: apps }

            // Live picture of the window, drawn by Windows (DWM) over this area
            Rectangle {
                visible: ControlBus.prefs.activeWindowPreview && root.windowHwnd > 0
                Layout.preferredWidth: card.contentWidth
                Layout.preferredHeight: thumb.height + 12
                radius: 12
                color: root.bar.theme.colors.control
                border.width: 1
                border.color: previewArea.containsMouse ? root.bar.theme.colors.accent : root.bar.theme.colors.controlBorder

                WindowThumbnail {
                    id: thumb
                    readonly property real aspect: sourceWidth > 0 && sourceHeight > 0 ? sourceWidth / sourceHeight : 16 / 9
                    anchors.centerIn: parent
                    width: Math.min(card.contentWidth - 12, 190 * aspect)
                    height: width / aspect
                    hwnd: parent.visible ? root.windowHwnd : 0
                }

                MouseArea {
                    id: previewArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Bring this window to the front")
                    onClicked: apps.focus(root.windowHwnd)
                }
            }

            RowLayout {
                Layout.preferredWidth: card.contentWidth
                Layout.maximumWidth: card.contentWidth
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 12
                    color: Qt.alpha(root.bar.theme.colors.accent, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(root.bar.theme.colors.accent, 0.28)

                    Image {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        visible: root.windowIcon.length > 0 && status === Image.Ready
                        source: root.windowIcon
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }

                    SbGlyph {
                        theme: root.bar.theme
                        anchors.centerIn: parent
                        visible: root.windowIcon.length === 0
                        text: root.iconForProcess(root.processName)
                        color: root.bar.theme.colors.accent
                        font.pixelSize: 20
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.windowTitle.length > 0 ? root.windowTitle : root.processName
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                        color: root.bar.theme.colors.text
                        font.family: root.bar.theme.popup.font.family
                        font.pixelSize: ControlBus.popupFontSize
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.processName
                            + (root.processId > 0 ? ` · PID ${root.processId}` : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.bar.theme.colors.textSecondary
                        font.family: root.bar.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(11)
                    }
                }
            }
        }
    }
}
