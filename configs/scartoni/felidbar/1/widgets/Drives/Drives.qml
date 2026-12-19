pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "drives-logic.js" as Logic
import "../../themes/ColorSchemes"

// Drives: how full a volume is, on the bar, and in the popup every physical disk with its health,
// readings and volumes. Windows gives the disks, volumes and health status, with no admin rights needed.
// LibreHardwareMonitor's web server, while it runs, adds temperature, life, spare area, hours on and data written.
// The icon turns peach or red when a disk or volume needs a look. Right-click opens the volume in Explorer.
Item {
    id: root

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property DriveSettings settings: DriveSettings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property bool shown: true
    property var lhmDrives: []
    property bool lhmReached: false
    // The disks and volumes Windows gave, set only when a run's output differs from the last one
    property var windowsData: null
    property string windowsText: ""
    property string lhmText: "[]"
    property int lhmFailures: 0
    property var lhmRequest: null
    readonly property var thresholds: ({
        nvmeWarnTemp: settings.nvmeWarnTemp, nvmeCritTemp: settings.nvmeCritTemp,
        ssdWarnTemp: settings.ssdWarnTemp, ssdCritTemp: settings.ssdCritTemp,
        hddWarnTemp: settings.hddWarnTemp, hddCritTemp: settings.hddCritTemp,
        lifeWarn: settings.lifeWarn, lifeCrit: settings.lifeCrit, spareMargin: settings.spareMargin,
        usedWarn: settings.usedWarn, usedCrit: settings.usedCrit,
    })
    readonly property var report: Logic.evaluate(Logic.join(Logic.parseWindows(windowsData), lhmDrives),
        thresholds, ColorSchemes.translate)
    readonly property var barVolume: Logic.findVolume(report.disks, settings.barVolume)
    readonly property color stateColor: report.state === "critical" ? settings.criticalColor
        : report.state === "warning" ? settings.warningColor : settings.textColor
    readonly property string summary: report.state !== "ok" ? Logic.firstReason(report)
        : report.disks.length === 0 ? ""
        : report.disks.every(disk => disk.health === "Healthy")
            ? ColorSchemes.translate("drives.healthySummary") : ColorSchemes.translate("drives.unknownHealth")
    readonly property string scriptPath: localPath(Qt.resolvedUrl("drives.ps1"))
    // Windows PowerShell by its full path, so a program named powershell.exe elsewhere on PATH is never run
    readonly property string powershell: (Environment.value("SystemRoot") || "C:\\Windows")
        + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe"

    function localPath(url: var): string {
        return decodeURIComponent(String(url).replace(/^file:\/\/\//, "")).replace(/\//g, "\\")
    }

    // A reading that matches the last one changes nothing, so the cards stay as they are between polls
    function setLhm(drives: var, reached: bool) {
        const text = JSON.stringify(drives)
        if (text !== lhmText) {
            lhmText = text
            lhmDrives = drives
        }
        lhmReached = reached
    }

    // One bad poll keeps the last readings; the second bad poll in a row clears them
    function lhmFailed() {
        lhmFailures += 1
        if (lhmFailures >= 2)
            setLhm([], false)
    }

    // Asks LibreHardwareMonitor for its readings, one request at a time. When it doesn't answer, the widget
    // shows Windows' data alone
    function fetchLhm() {
        if (settings.lhmUrl === "") {
            lhmFailures = 0
            setLhm([], false)
            return
        }
        if (lhmRequest !== null)
            return
        const request = new XMLHttpRequest()
        lhmRequest = request
        lhmTimeout.restart()
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE || !root || root.lhmRequest !== request)
                return
            root.lhmRequest = null
            lhmTimeout.stop()
            let drives = null
            try {
                if (request.status === 200)
                    drives = Logic.parseLhm(JSON.parse(request.responseText))
            } catch (error) {
                drives = null
            }
            if (drives === null) {
                root.lhmFailed()
            } else {
                root.lhmFailures = 0
                root.setLhm(drives, true)
            }
        }
        request.open("GET", settings.lhmUrl)
        request.send()
    }

    // Qt's XMLHttpRequest has no timeout, so a request that hangs is aborted here
    function abortLhm() {
        const request = lhmRequest
        lhmRequest = null
        if (request !== null)
            request.abort()
        lhmFailed()
    }

    // Parses a finished run's text once, and only when it differs from the last run's
    function takeWindows(text: string) {
        if (text === windowsText)
            return
        try {
            windowsData = JSON.parse(text)
            windowsText = text
        } catch (error) {
            console.warn("Drives: unreadable output from drives.ps1")
        }
    }

    function refresh() {
        windowsReader.run()
        fetchLhm()
    }

    function openVolume(letter: string) {
        explorer.command = ["explorer.exe", letter + ":\\"]
        explorer.start()
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = start.x + (width - popup.width) / 2
        let py = edge === "bottom" ? start.y - popup.height - gap : start.y + height + gap
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        refresh()
        placePopup()
        popup.open()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight + sideLabel.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: [ColorSchemes.translate("drives.title"), Logic.barLabel(barVolume), windowsData ? summary : ""]
        .filter(part => part !== "").join(", ")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: popup.hide()

    Timer {
        id: lhmTimeout

        interval: 4000
        onTriggered: root.abortLhm()
    }

    Process {
        id: windowsReader

        command: [root.powershell, "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", root.scriptPath]
        format: "json"
        encoding: "utf-8"
        timeout: 30000
        interval: popup.visible ? root.settings.popupInterval : root.settings.updateInterval
        active: root.visible
        onFinished: root.takeWindows(String(windowsReader.output))
    }

    Timer {
        interval: popup.visible ? root.settings.popupInterval : root.settings.updateInterval
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetchLhm()
    }

    Process {
        id: explorer
    }

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    Row {
        id: row

        anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
        height: parent.height - sideLabel.implicitHeight
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.report.state === "critical" ? root.settings.icons.critical
                : root.report.state === "warning" ? root.settings.icons.warning : root.settings.icons.drive
            textFormat: Text.PlainText
            color: root.stateColor
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.bar.widgetText.Drives && !root.bar.vertical && text !== ""
            text: Logic.barLabel(root.barVolume)
            textFormat: Text.PlainText
            color: root.stateColor
            font: root.settings.font
        }
    }

    SideBarLabel {
        id: sideLabel
        text: root.bar.vertical && root.bar.widgetText.Drives && root.barVolume
            ? ColorSchemes.translate("format.percent").arg(root.barVolume.usedPercent) : ""
        labelFont: root.settings.font
        ink: root.stateColor
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.openVolume(root.barVolume?.letter ?? root.settings.barVolume.replace(/:+$/, ""))
            else
                root.togglePopup()
        }
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading

        property real reveal: 0

        objectName: "menu"
        title: ColorSchemes.translate("drives.title")
        width: Math.min(root.settings.popupWidth, root.Screen.width - 16)
        height: Math.min(popupContent.implicitHeight, root.Screen.desktopAvailableHeight - 40)
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: ColorSchemes.popupSurface(root.settings.popupColor)
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.94 + popup.reveal * 0.06
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                anchors.fill: parent
                spacing: 0

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding
                    spacing: 2

                    Text {
                        id: panelHeading
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("drives.title")
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: root.lhmReached ? ColorSchemes.translate("drives.withSensors")
                            : ColorSchemes.translate("drives.windowsOnly")
                        textFormat: Text.PlainText
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupSmallFont
                    }
                }

                // The header's bottom line, which the loading bar runs along
                LoadingLine {
                    Layout.fillWidth: true
                    running: windowsReader.running
                    trackColor: root.settings.popupDividerColor
                }

                Flickable {
                    id: list

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: cards.implicitHeight + 2 * root.settings.popupPadding
                    clip: true
                    contentHeight: cards.implicitHeight + 2 * root.settings.popupPadding
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}

                    ColumnLayout {
                        id: cards

                        x: root.settings.popupPadding
                        y: root.settings.popupPadding
                        width: list.width - 2 * root.settings.popupPadding
                        spacing: root.settings.rowSpacing

                        Repeater {
                            model: root.report.disks

                            DiskCard {
                                required property var modelData

                                Layout.fillWidth: true
                                disk: modelData
                                settings: root.settings
                                theme: root.theme
                                onOpenVolume: letter => root.openVolume(letter)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: root.report.disks.length === 0
                            wrapMode: Text.Wrap
                            text: windowsReader.running ? ColorSchemes.translate("drives.reading")
                                : windowsReader.error ? ColorSchemes.translate("drives.readFailed")
                                : ColorSchemes.translate("drives.empty")
                            textFormat: Text.PlainText
                            color: root.settings.popupSecondaryTextColor
                            font: root.settings.popupFont
                        }
                    }
                }
            }
        }
    }
}
