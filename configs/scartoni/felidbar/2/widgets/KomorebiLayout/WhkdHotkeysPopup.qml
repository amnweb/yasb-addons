pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import "../../components"
import "../../themes" as Themes
import "../../themes/ColorSchemes"
import "WhkdShortcuts.js" as WhkdShortcuts

MovableBackdropPopup {
    id: shortcuts

    signal backRequested()

    readonly property Themes.FelidbarTheme felidbarTheme: theme as Themes.FelidbarTheme
    readonly property string configHome: FileStore.resolve(Environment.value("WHKD_CONFIG_HOME") || "~/.config")
    readonly property string configPath: `${configHome}/whkdrc`
    readonly property var localizedRows: WhkdShortcuts.localize(rows, key => ColorSchemes.translate(key))
    readonly property var matches: WhkdShortcuts.filter(localizedRows, searchField.text)
    readonly property color keycapFill: Qt.tint(theme.colors.control, Qt.alpha(theme.colors.accent, 0.12))
    readonly property color keycapBorder: Qt.alpha(theme.colors.accent, 0.23)
    property var rows: []
    property string status: ""
    property bool confirming: false
    property bool fileAvailable: false
    readonly property bool busy: restartWhkd.running || editor.running
    property real reveal: 0

    dragHandle: headerTitle
    backdropItem: surface
    title: ColorSchemes.translate("komorebi.whkdHotkeys")
    font: theme.popup.font

    function readFile() {
        fileAvailable = FileStore.exists(configPath)
        rows = fileAvailable ? WhkdShortcuts.parse(FileStore.read(configPath),
            ColorSchemes.translate("komorebi.whkdPauseShortcut")) : []
    }

    onVisibleChanged: {
        if (!visible) {
            wheelMotion.stop()
            reveal = 0
            return
        }
        confirming = false
        status = ""
        searchField.clear()
        readFile()
        hotkeys.positionViewAtBeginning()
        Qt.callLater(() => {
            if (shortcuts.visible)
                searchField.forceActiveFocus()
        })
    }

    enter: NumberAnimation {
        target: shortcuts
        property: "reveal"
        to: 1
        duration: shortcuts.theme.menu.openDuration
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        opacity: shortcuts.reveal
        color: ColorSchemes.popupSurface(shortcuts.theme.popup.background)
        radius: shortcuts.felidbarTheme?.popupCornerRadius ?? 24
        border.width: shortcuts.felidbarTheme?.popupOutline ? 1 : 0
        border.color: shortcuts.theme.popup.border
    }

    Process {
        id: editor
        command: ["notepad.exe", shortcuts.configPath]
    }

    Process {
        id: restartWhkd
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
            "-File", FileStore.resolve(Qt.resolvedUrl("../../integrations/RestartWhkd.ps1").toString()),
            shortcuts.configHome]
        onFinished: {
            shortcuts.confirming = false
            shortcuts.status = "komorebi.whkdRestarted"
            shortcuts.readFile()
            searchField.forceActiveFocus()
        }
        onFailed: {
            shortcuts.confirming = false
            shortcuts.status = "komorebi.whkdRestartFailed"
        }
    }

    component PanelText: Text {
        textFormat: Text.PlainText
        font: shortcuts.theme.popup.font
        color: shortcuts.theme.colors.text
    }

    component PanelButton: Button {
        id: button

        property bool warning: false
        readonly property color accent: warning ? shortcuts.theme.colors.critical : shortcuts.theme.colors.accent
        implicitHeight: 34
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0
        font: shortcuts.theme.popup.font

        contentItem: PanelText {
            text: button.text
            color: !button.enabled ? shortcuts.theme.colors.textDisabled
                : button.warning ? button.accent : shortcuts.theme.colors.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: height / 2
            color: button.hovered || button.down ? shortcuts.theme.colors.controlHover : shortcuts.theme.colors.control
            border.width: button.visualFocus ? 1 : 0
            border.color: button.accent
        }
    }

    ColumnLayout {
        parent: surface
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            Layout.maximumHeight: 36
            spacing: 9

            PanelButton {
                text: ColorSchemes.translate("barMenu.back")
                enabled: !restartWhkd.running
                onClicked: shortcuts.backRequested()
            }

            PanelText {
                id: headerTitle
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: ColorSchemes.translate("komorebi.whkdHotkeys")
                elide: Text.ElideRight
                font.pixelSize: 19
                font.weight: Font.Bold
                verticalAlignment: Text.AlignVCenter
                Accessible.role: Accessible.Heading
            }

            PopupPinButton {
                panelWindow: shortcuts
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            implicitHeight: 34
            leftPadding: 12
            rightPadding: 12
            topPadding: 0
            bottomPadding: 0
            font: shortcuts.theme.popup.font
            color: shortcuts.theme.colors.text
            placeholderTextColor: shortcuts.theme.colors.textSecondary
            placeholderText: ColorSchemes.translate("komorebi.whkdFilter")
            Accessible.name: placeholderText
            selectByMouse: true
            onTextChanged: hotkeys.positionViewAtBeginning()
            Keys.onEscapePressed: event => {
                if (text !== "") {
                    clear()
                    event.accepted = true
                } else {
                    event.accepted = false
                }
            }
            background: Rectangle {
                radius: height / 2
                color: shortcuts.theme.colors.control
                border.width: searchField.activeFocus ? 1 : 0
                border.color: shortcuts.theme.colors.accent
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            ListView {
                id: hotkeys
                anchors.fill: parent
                clip: true
                spacing: 3
                boundsBehavior: Flickable.StopAtBounds
                model: shortcuts.matches
                reuseItems: true
                cacheBuffer: height
                onModelChanged: wheelMotion.stop()
                onMovementStarted: wheelMotion.stop()

                ScrollBar.vertical: ThemedScrollBar {
                    ink: shortcuts.theme.colors.textSecondary
                    onPressedChanged: { if (pressed) wheelMotion.stop() }
                }

                NumberAnimation {
                    id: wheelMotion
                    target: hotkeys
                    property: "contentY"
                    duration: 120
                    easing.type: Easing.OutQuad
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse
                    orientation: Qt.Vertical

                    onWheel: event => {
                        if (event.pixelDelta.y || !event.angleDelta.y) {
                            event.accepted = false
                            return
                        }

                        const start = hotkeys.originY
                        const end = Math.max(start, start + hotkeys.contentHeight - hotkeys.height)
                        const delta = -event.angleDelta.y / 120 * Application.styleHints.wheelScrollLines * 24
                        const current = hotkeys.contentY
                        const pending = wheelMotion.running ? wheelMotion.to - current : 0
                        // Combine wheel steps in the same direction without delaying a reversal.
                        const base = pending * delta > 0 ? wheelMotion.to : current
                        const next = Math.max(start, Math.min(end, base + delta))
                        if (next === base)
                            return

                        wheelMotion.stop()
                        hotkeys.cancelFlick()
                        wheelMotion.from = current
                        wheelMotion.to = next
                        wheelMotion.start()
                    }
                }

                section.property: "category"
                section.delegate: PanelText {
                    required property string section
                    width: hotkeys.width - 13
                    height: section === "" ? 0 : 27
                    leftPadding: 9
                    verticalAlignment: Text.AlignVCenter
                    text: section
                    elide: Text.ElideRight
                    color: shortcuts.theme.colors.accent
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.Heading
                }

                delegate: Rectangle {
                    id: hotkey
                    required property var modelData
                    width: hotkeys.width - 13
                    height: 68
                    radius: 9
                    color: shortcuts.theme.colors.card
                    Accessible.role: Accessible.ListItem
                    Accessible.name: `${modelData.keys.join(" + ")}: ${modelData.description}`
                    Accessible.description: `${modelData.command} ${modelData.note}`

                    Row {
                        id: keys
                        x: 9
                        y: 7
                        spacing: 4

                        Repeater {
                            model: hotkey.modelData.keys

                            delegate: Rectangle {
                                id: keycap
                                required property string modelData
                                width: Math.max(23, keyLabel.implicitWidth + 12)
                                height: 22
                                radius: 7
                                color: shortcuts.keycapFill
                                border.width: 1
                                border.color: shortcuts.keycapBorder

                                PanelText {
                                    id: keyLabel
                                    anchors.centerIn: parent
                                    text: keycap.modelData
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }

                    PanelText {
                        id: summary
                        x: 9
                        y: 33
                        width: parent.width - 18
                        text: hotkey.modelData.description
                        elide: Text.ElideRight
                        wrapMode: note.visible ? Text.NoWrap : Text.Wrap
                        maximumLineCount: note.visible ? 1 : 2
                    }

                    PanelText {
                        id: note
                        x: 9
                        y: 49
                        width: parent.width - 18
                        visible: text !== ""
                        text: hotkey.modelData.note
                        color: shortcuts.theme.colors.textSecondary
                        elide: Text.ElideRight
                    }

                    HoverHandler { id: rowHover }
                    InternalToolTip {
                        theme: shortcuts.theme
                        delay: 550
                        requested: rowHover.hovered && !hotkeys.moving && !wheelMotion.running
                            && (hotkey.modelData.description !== hotkey.modelData.command || summary.truncated || note.truncated)
                        text: hotkey.modelData.command
                    }
                }
            }

            PanelText {
                anchors.centerIn: parent
                width: parent.width - 18
                visible: hotkeys.count === 0
                text: ColorSchemes.translate(!shortcuts.fileAvailable ? "komorebi.whkdFileMissing"
                    : shortcuts.rows.length === 0 ? "komorebi.whkdEmpty" : "komorebi.whkdNoMatches")
                horizontalAlignment: Text.AlignHCenter
                color: shortcuts.theme.colors.textSecondary
                wrapMode: Text.WordWrap
            }
        }

        PanelText {
            Layout.fillWidth: true
            visible: text !== ""
            text: shortcuts.confirming ? ColorSchemes.translate("komorebi.whkdRestartConfirmation")
                : shortcuts.status === "" ? "" : ColorSchemes.translate(shortcuts.status)
            color: shortcuts.confirming || shortcuts.status === "komorebi.whkdRestartFailed"
                ? shortcuts.theme.colors.critical : shortcuts.theme.colors.textSecondary
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            PanelButton {
                Layout.fillWidth: true
                text: ColorSchemes.translate(shortcuts.confirming ? "common.cancel" : "komorebi.whkdEdit")
                enabled: !restartWhkd.running && (shortcuts.confirming || shortcuts.fileAvailable)
                onClicked: {
                    if (shortcuts.confirming) {
                        shortcuts.confirming = false
                        restartButton.forceActiveFocus()
                    } else if (FileStore.exists(shortcuts.configPath)) {
                        editor.start()
                    } else {
                        shortcuts.readFile()
                    }
                }
            }

            PanelButton {
                id: restartButton
                Layout.fillWidth: true
                warning: shortcuts.confirming
                text: ColorSchemes.translate(restartWhkd.running ? "barMenu.restarting"
                    : shortcuts.confirming ? "komorebi.whkdConfirmRestart" : "komorebi.whkdRestart")
                enabled: !restartWhkd.running && shortcuts.fileAvailable
                onClicked: {
                    if (shortcuts.confirming) {
                        restartWhkd.run()
                    } else {
                        shortcuts.confirming = true
                        shortcuts.status = ""
                    }
                }
            }
        }
    }
}
