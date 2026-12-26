pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../bus"

// ActiveWindow — compact focused-window pill powered by YASB 3's native ActiveWindowTracker.
// Zero polling overhead; active-window.ps1 is invoked only when clicking Minimize or Close.
Item {
    id: root

    required property BarBase bar

    property real popoutCornerRadius: bar.theme.popup.radius
    property real popoutPadding: 14

    readonly property string scriptPath: FileStore.resolve(Qt.resolvedUrl("active-window.ps1"))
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

    function sendAction(action: string): void {
        if (!scriptPath || windowHwnd <= 0 || actionRunner.running)
            return
        actionRunner.command = [
            "powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", scriptPath, "-Action", action, "-Hwnd", String(Math.round(windowHwnd))
        ]
        actionRunner.run()
    }

    Process {
        id: actionRunner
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
            text: root.windowTitle.length > 0 ? root.windowTitle : root.processName
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.bar.theme.colors.text
            font.family: root.bar.theme.bar.font.family
            font.pixelSize: Math.max(11, ControlBus.barFontSize - 1)
            font.weight: Font.Medium
        }
    }

    // Hover preview card shown inside the shared Popout window
    property Component popout: Component {
        ColumnLayout {
            implicitWidth: 292
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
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
                        font.pixelSize: 11
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: 9
                    color: minMouse.containsMouse ? root.bar.theme.colors.hover : root.bar.theme.colors.control
                    border.width: 1
                    border.color: root.bar.theme.colors.controlBorder
                    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        SbGlyph { theme: root.bar.theme; text: "minimize"; color: root.bar.theme.colors.text; font.pixelSize: 15 }
                        Text {
                            text: qsTr("Minimize")
                            color: root.bar.theme.colors.text
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: minMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sendAction("minimize")
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: 9
                    color: closeMouse.containsMouse ? Qt.alpha(root.bar.theme.colors.critical, 0.22) : root.bar.theme.colors.control
                    border.width: 1
                    border.color: closeMouse.containsMouse ? Qt.alpha(root.bar.theme.colors.critical, 0.5) : root.bar.theme.colors.controlBorder
                    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        SbGlyph { theme: root.bar.theme; text: "close"; color: closeMouse.containsMouse ? root.bar.theme.colors.critical : root.bar.theme.colors.text; font.pixelSize: 15 }
                        Text {
                            text: qsTr("Close")
                            color: closeMouse.containsMouse ? root.bar.theme.colors.critical : root.bar.theme.colors.text
                            font.family: root.bar.theme.popup.font.family
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sendAction("close")
                    }
                }
            }
        }
    }
}
