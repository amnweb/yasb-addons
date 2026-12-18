pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Common
import Yasb.Themes
import "../components"
import "../themes" as Themes
import "../themes/ColorSchemes"
import "scartoni.felidbar"

PopupWindow {
    id: guide

    required property Theme theme
    required property rect screenArea
    required property var openAppearance

    readonly property Themes.FelidbarTheme felidbarTheme: theme as Themes.FelidbarTheme
    readonly property list<string> steps: ["welcome", "environment", "notifications", "personalization", "ready"]
    readonly property string stepKey: "gettingStarted." + steps[step]
    readonly property bool lastStep: step === steps.length - 1
    readonly property bool showIllustration: width >= 620 && height >= 380
    readonly property var suggestedPalettes: ColorSchemes.schemes.filter(
        scheme => ["mocha-standard", "latte", "tokyo-night"].includes(scheme.key))
    readonly property list<string> checkKeys: ["fonts", "powershell", "matugen", "komorebi", "lhm"]
    readonly property bool canUseMaterialYou: checks?.matugen === "available" && checks.powershell === "available"
    property int step: 0
    property var checks: null
    property string lhmStatus: "notChecked"
    property bool saveFailed: false
    property bool notificationSettingsFailed: false
    property string finishing: ""
    property var afterPending: null

    title: ColorSchemes.translate("gettingStarted.title")
    modality: Qt.NonModal
    width: Math.min(710, Math.max(1, screenArea.width - 32))
    height: Math.min(500, Math.max(1, screenArea.height - 64))
    property point dragOffset: Qt.point(0, 0)
    x: dragOffset.x + Math.round(screenArea.x + (screenArea.width - width) / 2)
    y: dragOffset.y + Math.round(screenArea.y + (screenArea.height - height) / 2)

    function executableStatus(name: string, locations: list<string>): string {
        if (locations.some(path => path !== "" && FileStore.exists(path)))
            return "available"
        const path = Environment.value("PATH")
        let incomplete = path.trim() === ""
        for (const entry of path.split(";")) {
            const directory = entry.trim().replace(/^"|"$/g, "").replace(/\\/g, "/")
            // Avoid probing network paths or resolving relative PATH entries against the config folder.
            if (!/^[a-z]:\//i.test(directory)) {
                incomplete = true
                continue
            }
            if (FileStore.exists(directory + "/" + name))
                return "available"
        }
        return incomplete ? "notChecked" : "missing"
    }

    function checkEnvironment() {
        const fonts = Qt.fontFamilies()
        const windows = Environment.value("SystemRoot")
        const powershell = windows === "" ? "notChecked"
            : FileStore.exists(windows + "/System32/WindowsPowerShell/v1.0/powershell.exe") ? "available" : "missing"
        checks = {
            fonts: fonts.length === 0 ? "notChecked"
                : fonts.includes("Segoe UI Variable") && fonts.includes("Material Symbols Rounded") ? "available" : "missing",
            powershell: powershell,
            matugen: executableStatus("matugen.exe", ["%USERPROFILE%/.cargo/bin/matugen.exe",
                "%LOCALAPPDATA%/YASB/matugen/bin/matugen.exe"]),
            komorebi: executableStatus("komorebic.exe", [Environment.value("KOMOREBIC_PATH"),
                "%ProgramFiles%/komorebi/bin/komorebic.exe"])
        }
    }

    function changeAppearance(action: var) {
        // Save the pending guide before the first appearance choice creates a preference file.
        const ready = GettingStartedState.ensurePending()
        saveFailed = !ready && !GettingStartedState.saving
        if (ready)
            action()
        else if (GettingStartedState.saving)
            afterPending = action
    }

    function finish(result: string) {
        if (GettingStartedState.status === "completed" && result === "skipped") {
            close()
            return
        }
        if (GettingStartedState.saving) {
            afterPending = () => guide.finish(result)
            return
        }
        finishing = result
        saveFailed = !GettingStartedState.save(result)
        if (saveFailed)
            finishing = ""
    }

    Connections {
        target: GettingStartedState
        function onSaved(result) {
            guide.saveFailed = false
            if (guide.finishing === result)
                guide.close()
            else if (guide.afterPending) {
                const action = guide.afterPending
                guide.afterPending = null
                action()
            }
        }
        function onSaveFailedChanged() {
            if (GettingStartedState.saveFailed) {
                guide.finishing = ""
                guide.afterPending = null
                guide.saveFailed = true
            }
        }
    }

    onStepChanged: {
        scroll.ScrollBar.vertical.position = 0
        if (step === 1) {
            if (checks === null)
                Qt.callLater(checkEnvironment)
            lhmStatus = "checking"
            Qt.callLater(lhmReader.read)
        }
    }

    LhmReader {
        id: lhmReader

        active: guide.visible && guide.step === 1
        endpoint: "http://localhost:8085/data.json"
        timeout: 2500
        onSample: tree => guide.lhmStatus = Array.isArray(tree?.Children) ? "connected" : "notConnected"
    }

    onVisibleChanged: {
        if (visible) {
            const ready = GettingStartedState.ensurePending()
            saveFailed = !ready && !GettingStartedState.saving
            advance.forceActiveFocus(Qt.TabFocusReason)
        } else {
            destroy()
        }
    }

    component GuideButton: Button {
        id: action

        property bool selected: false
        property bool prominent: false
        readonly property bool filled: selected || prominent

        implicitHeight: Math.max(36, contentItem.implicitHeight + 14)
        leftPadding: 12
        rightPadding: 12
        topPadding: 7
        bottomPadding: 7
        hoverEnabled: true
        Keys.onReturnPressed: click()

        background: Rectangle {
            radius: action.down ? 10 : height / 2
            color: action.filled ? guide.theme.colors.accent
                : action.hovered ? guide.theme.colors.controlHover : guide.theme.colors.card
            border.width: action.visualFocus ? 2 : 0
            border.color: action.filled ? guide.theme.colors.textOnAccent : guide.theme.colors.accent
            opacity: action.enabled ? 1 : 0.5
            Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }

        contentItem: Label {
            text: action.text
            font: guide.theme.popup.font
            color: !action.enabled ? guide.theme.colors.textDisabled
                : action.filled ? guide.theme.colors.textOnAccent : guide.theme.colors.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
        }
    }

    component BodyLabel: Label {
        Layout.fillWidth: true
        font: guide.theme.popup.font
        color: guide.theme.colors.textSecondary
        wrapMode: Text.Wrap
    }

    FocusScope {
        anchors.fill: parent
        Keys.onEscapePressed: guide.close()

        Rectangle {
            anchors.fill: parent
            radius: guide.felidbarTheme?.popupCornerRadius ?? 27
            color: ColorSchemes.popupSurface(guide.theme.popup.background)
            border.width: guide.felidbarTheme?.popupOutline ? 1 : 0
            border.color: guide.theme.popup.border

            GridLayout {
                anchors.fill: parent
                anchors.margins: 16
                columns: 2
                columnSpacing: 18
                rowSpacing: 10

                Rectangle {
                    Layout.row: 0
                    Layout.column: 0
                    Layout.rowSpan: 4
                    Layout.preferredWidth: 216
                    Layout.fillHeight: true
                    visible: guide.showIllustration
                    radius: 21
                    color: guide.theme.colors.card
                    Accessible.ignored: true

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 28
                        spacing: 14

                        Rectangle {
                            width: parent.width
                            height: 119
                            radius: 16
                            color: guide.theme.colors.background
                            border.width: 1
                            border.color: guide.theme.popup.border

                            Rectangle {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: 8
                                height: 17
                                radius: 8
                                color: guide.theme.colors.card

                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4
                                    Repeater {
                                        model: 4
                                        Rectangle {
                                            required property int index
                                            width: index === 0 ? 18 : 6
                                            height: 6
                                            radius: 3
                                            color: index === 0 ? guide.theme.colors.accent
                                                : Qt.alpha(guide.theme.colors.textSecondary, 0.45)
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 9
                                width: 101
                                height: 57
                                radius: 13
                                color: guide.theme.colors.card
                                border.width: 1
                                border.color: Qt.alpha(guide.theme.colors.accent, 0.4)

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Rectangle {
                                        width: 23
                                        height: 23
                                        radius: 8
                                        color: guide.theme.colors.accent

                                        Text {
                                            anchors.centerIn: parent
                                            text: "\ue40a"
                                            font.family: guide.theme.popup.iconFont.family
                                            font.pixelSize: 15
                                            color: guide.theme.colors.textOnAccent
                                        }
                                    }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 5
                                        Rectangle {
                                            width: 45
                                            height: 5
                                            radius: 3
                                            color: guide.theme.colors.accent
                                        }
                                        Rectangle {
                                            width: 33
                                            height: 4
                                            radius: 2
                                            color: guide.theme.colors.textSecondary
                                            opacity: 0.5
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            text: ColorSchemes.translate("common.barName")
                            horizontalAlignment: Text.AlignHCenter
                            font.family: guide.theme.popup.font.family
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: guide.theme.colors.text
                        }
                    }

                    Row {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 18
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 5

                        Repeater {
                            model: guide.steps.length
                            Rectangle {
                                required property int index
                                width: index === guide.step ? 16 : 6
                                height: 6
                                radius: 3
                                color: index === guide.step ? guide.theme.colors.accent
                                    : Qt.alpha(guide.theme.colors.textSecondary, 0.55)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.row: 0
                    Layout.column: 1
                    Layout.fillWidth: true

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        BodyLabel {
                            text: ColorSchemes.translate("gettingStarted.progress").arg(guide.step + 1).arg(guide.steps.length)
                            color: guide.theme.colors.accent
                        }

                        Label {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate(guide.stepKey)
                            font.family: guide.theme.popup.font.family
                            font.pixelSize: 25
                            font.weight: Font.DemiBold
                            color: guide.theme.colors.text
                            wrapMode: Text.Wrap
                            Accessible.role: Accessible.Heading

                            PopupDragArea {
                                onMoved: (dx, dy) => guide.dragOffset = Qt.point(
                                    guide.dragOffset.x + dx, guide.dragOffset.y + dy)
                            }
                        }
                    }

                    GuideButton {
                        text: ColorSchemes.translate("gettingStarted.close")
                        onClicked: guide.close()
                    }
                }

                ScrollView {
                    id: scroll

                    Layout.row: 1
                    Layout.column: 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical: ThemedScrollBar { ink: guide.theme.colors.textSecondary }

                    ColumnLayout {
                        width: scroll.availableWidth - 9
                        spacing: 9

                        BodyLabel {
                            text: ColorSchemes.translate(guide.stepKey + "Body")
                            color: guide.lastStep ? guide.theme.colors.text : guide.theme.colors.textSecondary
                            font.weight: guide.lastStep ? Font.DemiBold : guide.theme.popup.font.weight
                        }

                        BodyLabel {
                            visible: guide.lastStep
                            text: ColorSchemes.translate("gettingStarted.readyReturn")
                        }

                        BodyLabel {
                            visible: guide.lastStep
                            text: ColorSchemes.translate("gettingStarted.readyShortcuts")
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: guide.step === 0

                            BodyLabel { text: ColorSchemes.translate("appearance.language") }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= 300 ? 2 : 1
                                uniformCellWidths: true

                                Repeater {
                                    model: ColorSchemes.languages
                                    delegate: GuideButton {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        selected: modelData.code === ColorSchemes.language
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            const code = modelData.code
                                            if (!selected)
                                                guide.changeAppearance(() => ColorSchemes.updateOptions({ language: code }))
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: guide.step === 1
                            spacing: 4

                            Repeater {
                                model: guide.checkKeys

                                delegate: Rectangle {
                                    id: check

                                    required property string modelData
                                    readonly property string status: modelData === "lhm" ? guide.lhmStatus
                                        : guide.checks?.[modelData] ?? "notChecked"
                                    Layout.fillWidth: true
                                    implicitHeight: checkText.implicitHeight + 12
                                    radius: 12
                                    color: guide.theme.colors.card

                                    ColumnLayout {
                                        id: checkText

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.margins: 10
                                        spacing: 2

                                        RowLayout {
                                            Rectangle {
                                                implicitWidth: 8
                                                implicitHeight: 8
                                                radius: width / 2
                                                color: check.status === "available" || check.status === "connected" ? guide.theme.colors.success
                                                    : check.status === "missing" ? guide.theme.colors.critical
                                                    : guide.theme.colors.textSecondary
                                                Accessible.ignored: true
                                            }

                                            BodyLabel {
                                                text: ColorSchemes.translate("gettingStarted.checkStatus")
                                                    .arg(ColorSchemes.translate("gettingStarted." + check.modelData))
                                                    .arg(ColorSchemes.translate("gettingStarted." + check.status))
                                                color: guide.theme.colors.text
                                                font.weight: Font.DemiBold
                                            }
                                        }

                                        BodyLabel { text: ColorSchemes.translate("gettingStarted." + check.modelData + "Impact") }
                                    }
                                }
                            }

                            BodyLabel {
                                Layout.topMargin: 8
                                text: ColorSchemes.translate("gettingStarted.thideHint")
                            }

                            GuideButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("gettingStarted.thideDownloads")
                                onClicked: Qt.openUrlExternally("https://github.com/amnweb/thide/releases/latest")
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: guide.steps[guide.step] === "personalization"

                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= 360 ? 3 : 1
                                uniformCellWidths: true

                                Repeater {
                                    model: guide.suggestedPalettes
                                    delegate: GuideButton {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        selected: !ColorSchemes.materialYouEnabled && ColorSchemes.mode === "palette"
                                            && ColorSchemes.options.scheme === modelData.key
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            const key = modelData.key
                                            if (!selected)
                                                guide.changeAppearance(() => ColorSchemes.select(key))
                                        }
                                    }
                                }
                            }

                            GuideButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("gettingStarted.materialYou")
                                enabled: guide.canUseMaterialYou
                                selected: ColorSchemes.materialYouEnabled
                                Accessible.role: Accessible.RadioButton
                                Accessible.checkable: true
                                Accessible.checked: selected
                                onClicked: {
                                    if (!selected)
                                        guide.changeAppearance(() => ColorSchemes.updateOptions({ mode: "palette", materialYou: true }))
                                }
                            }

                            GuideButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("gettingStarted.openAppearance")
                                onClicked: guide.changeAppearance(() => {
                                    guide.openAppearance()
                                    guide.close()
                                })
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: guide.steps[guide.step] === "notifications"
                            spacing: 10

                            BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsEnable") }
                            BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsDuplicates") }
                            BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsAccess") }

                            GuideButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("gettingStarted.openNotificationSettings")
                                onClicked: guide.notificationSettingsFailed = !Qt.openUrlExternally("ms-settings:notifications")
                            }

                            BodyLabel {
                                visible: guide.notificationSettingsFailed
                                color: guide.theme.colors.critical
                                text: ColorSchemes.translate("notifications.couldNotOpenWindowsSettings")
                            }
                        }
                    }
                }

                BodyLabel {
                    Layout.row: 2
                    Layout.column: 1
                    visible: guide.saveFailed || ColorSchemes.saveFailed
                    text: ColorSchemes.translate(guide.saveFailed ? "gettingStarted.saveFailed" : "appearance.couldNotSavePreferences")
                    color: guide.theme.colors.critical
                }

                GridLayout {
                    Layout.row: 3
                    Layout.column: 1
                    Layout.fillWidth: true
                    columns: 3
                    uniformCellWidths: true
                    columnSpacing: 6

                    GuideButton {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("gettingStarted.skip")
                        onClicked: guide.finish("skipped")
                    }

                    GuideButton {
                        Layout.fillWidth: true
                        enabled: guide.step > 0
                        text: ColorSchemes.translate("gettingStarted.back")
                        onClicked: {
                            guide.step--
                            if (!enabled)
                                advance.forceActiveFocus(Qt.TabFocusReason)
                        }
                    }

                    GuideButton {
                        id: advance

                        Layout.fillWidth: true
                        prominent: true
                        text: ColorSchemes.translate(guide.lastStep ? "gettingStarted.finish" : "gettingStarted.next")
                        onClicked: {
                            if (guide.lastStep)
                                guide.finish("completed")
                            else
                                guide.step++
                        }
                    }
                }
            }
        }
    }
}
