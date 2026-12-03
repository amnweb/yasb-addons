pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "whkdrc.js" as Whkdrc

Item {
    id: whkd

    component Icons: QtObject {
        property string hotkeys
        property string add
        property string settings
        property string openFile
        property string remove
        property string back
    }

    component Settings: QtObject {
        required property Theme theme

        // whkd's file; "" for whkdrc in WHKD_CONFIG_HOME, or in .config in your user folder
        property string file: ""
        // The program that opens the file
        property string editor: "notepad"
        // Runs when you press Restart whkd; change it if you start whkd in another way
        property var restartCommand: ["powershell", "-NoProfile", "-Command",
            "Stop-Process -Name whkd -Force -ErrorAction SilentlyContinue; Start-Process whkd -WindowStyle Hidden"]
        // Text next to the icon on the bar
        property string label: ""
        property bool tooltip: true
        // Keys that open the popup, such as "alt+shift+k"; "" for none
        property string hotkey: ""
        property color textColor: theme.colors.text
        // Labels on the bar take the bar's font; parts set here replace the bar's
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            hotkeys: "\ueda7"
            add: "\ue710"
            settings: "\ue713"
            openFile: "\ue8a5"
            remove: "\ue711"
            back: "\ue72b"
        }
        // What the keys show, by whkd's name for them: an icon, or text where a US keyboard has a symbol
        property var keyIcons: ({
            left: "\ue72b", up: "\ue74a", right: "\ue72a", down: "\ue74b", "return": "\ue751", back: "\ue750"
        })
        property var keyLabels: ({
            escape: "Esc", capital: "Caps Lock", prior: "Page Up", next: "Page Down", snapshot: "Print Screen",
            oem_1: ";", oem_2: "/", oem_3: "`", oem_4: "[", oem_5: "\\", oem_6: "]", oem_7: "'", oem_102: "\\",
            oem_plus: "+", oem_minus: "-", oem_comma: ",", oem_period: "."
        })
        // Pixels of the popup; it never takes more than 90% of the screen
        property int popupWidth: 1140
        property int popupHeight: 720
        // The least width of a column; the popup has as many as fit
        property int columnWidth: 340
        property int keysWidth: 116
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color sectionColor: theme.colors.accent
        property color popupHoverColor: theme.colors.hover
        property color popupCardColor: theme.colors.card
        property color popupWarningColor: theme.colors.warning
        property color popupErrorColor: theme.colors.critical
        property color accentColor: theme.colors.accent
        // The box a hotkey is edited in, and the shade laid over the window behind it
        property int formWidth: 460
        property color formColor: theme.colors.background
        property color formBorderColor: theme.popup.border
        property color smokeColor: Qt.alpha(theme.colors.smoke, 0.5)
        property real formRadius: 12
        property color keyColor: Qt.tint(theme.colors.background, theme.colors.controlHover)
        property color keyEdgeColor: Qt.tint(theme.colors.background, Qt.alpha(theme.colors.text, 0.22))
        property color keyTextColor: theme.colors.text
        property real keyRadius: 5
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font sectionFont
        sectionFont.family: theme.popup.font.family
        sectionFont.pixelSize: 14
        sectionFont.weight: 600
        property font keyFont
        keyFont.family: theme.popup.font.family
        keyFont.pixelSize: 13
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int popupIconSize: 14
        property int keyIconSize: 13
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: whkd.theme
    }

    readonly property string edge: bar.edge
    readonly property string path: FileStore.resolve(settings.file
        || `${Environment.value("WHKD_CONFIG_HOME") || "~/.config"}/whkdrc`)
    // The file's text when it was last read, and what is in it
    property string source: ""
    property var file: Whkdrc.parse("")
    // There, but empty or not readable, so it is never written over
    property bool unreadable: false
    property bool restartNeeded: false
    property bool settingsShown: false
    readonly property int columnCount: Math.max(1, Math.floor(popup.width / settings.columnWidth))
    // How many hotkeys match the filter
    property int matches: 0
    // What went wrong, shown in the form, or under the list
    property string message: ""

    // The hotkey in the form: its place in file.hotkeys, or -1 for a new one
    property bool editing: false
    property int editIndex: -1
    // Its section, or -1 for a new one, and the name of that one
    property int editSection: 0
    property string newSection: ""
    property var editKeys: []
    readonly property int replaced: editing
        ? file.hotkeys.findIndex((other, i) => i !== editIndex && Whkdrc.sameKeys(other.keys, editKeys)) : -1

    property var pauseKeys: []
    // Which keys are being recorded: "hotkey", "pause" or ""
    property string recording: ""
    property bool recorderReady: false
    property var heldKeys: []

    readonly property string problem: {
        const found = file.problem
        if (source === "" || !found)
            return ""
        switch (found.kind) {
        case "shell":
            return qsTr("whkd won't start without a shell. Choose one in the settings.")
        case "none":
            return qsTr("whkd won't start without a hotkey for every app.")
        case "key":
            return qsTr("whkd won't start: it has no key named \"%1\", on line %2.").arg(found.key).arg(found.line)
        default:
            return qsTr("whkd can't read line %1, and ignores everything from there on.").arg(found.line)
        }
    }

    // The file's text, with \n line ends
    function read(): string {
        return FileStore.read(path).replace(/\r\n/g, "\n")
    }

    function load() {
        const text = read()
        unreadable = text === "" && FileStore.exists(path)
        if (text !== source) {
            source = text
            file = Whkdrc.parse(text)
            editing = false
            settingsShown = false
            stopRecording()
        }
        fill()
    }

    // Returns whether the text is in the file
    function write(text: string): bool {
        if (text === source)
            return true
        if (read() !== source) {
            load()
            message = qsTr("The file was changed elsewhere, so nothing was saved. Try again.")
            return false
        }
        // Back to Windows line ends
        if (!FileStore.write(path, text.replace(/\n/g, "\r\n"))) {
            message = qsTr("Could not save %1. Is it read-only?").arg(path)
            return false
        }
        restartNeeded = true
        return true
    }

    function keyLabel(key: string): string {
        return settings.keyLabels[key] ?? (key.length === 1 ? key.toUpperCase()
            : key.charAt(0).toUpperCase() + key.slice(1).replace(/_/g, " "))
    }

    // Splits the rows over the columns, in order, with none longer than it has to be. A section stays in one column,
    // unless it is too long for it
    function split(shown: var): var {
        const lines = {}
        for (const row of shown)
            lines[row.section] = (lines[row.section] ?? 1) + row.lines
        const longest = Math.max(15, shown.reduce((sum, row) => sum + row.lines, 0) / columnCount)
        const parts = []
        shown.forEach((row, i) => {
            const starts = row.section !== shown[i - 1]?.section
            if (starts || lines[row.section] > longest)
                parts.push({ rows: [], lines: starts ? 1 : 0 })
            const part = parts[parts.length - 1]
            part.rows.push(row)
            part.lines += row.lines
        })
        for (let limit = longest; ; limit++) {
            const filled = [[]]
            let height = 0
            for (const part of parts) {
                if (height > 0 && height + part.lines > limit) {
                    filled.push([])
                    height = 0
                }
                height += part.lines
                filled[filled.length - 1].push(...part.rows)
            }
            if (filled.length <= columnCount)
                return filled
        }
    }

    // Puts the hotkeys that match the filter in the columns, in the rows they have
    function fill() {
        const words = filter.text.toLowerCase().split(/\s+/).filter(word => word !== "")
        const shown = []
        file.hotkeys.forEach((hotkey, i) => {
            const names = hotkey.keys.map(Whkdrc.keyName)
            const text = [file.sections[hotkey.section], ...names, ...names.map(keyLabel),
                ...hotkey.commands.map(entry => `${entry.app} ${entry.command}`)].join(" ").toLowerCase()
            if (words.every(word => text.includes(word)))
                shown.push({ hotkey: i, section: hotkey.section, lines: hotkey.commands.length })
        })
        matches = shown.length
        const filled = split(shown)
        let section = null
        for (let i = 0; i < columns.count; i++) {
            const rows = (columns.itemAt(i) as HotkeyColumn).rows
            const list = filled[i] ?? []
            list.forEach((row, place) => {
                const entry = { hotkey: row.hotkey, section: row.section, first: row.section !== section }
                section = row.section
                if (place < rows.count)
                    rows.set(place, entry)
                else
                    rows.append(entry)
            })
            if (rows.count > list.length)
                rows.remove(list.length, rows.count - list.length)
        }
    }

    function edit(index: int, section: int) {
        stopRecording()
        const hotkey = file.hotkeys[index]
        const commands = hotkey?.commands ?? []
        editIndex = index
        editSection = section
        newSection = ""
        editKeys = hotkey?.keys ?? []
        draft.clear()
        for (const entry of commands.filter(entry => entry.app !== ""))
            draft.append(entry)
        // The last line is for every other app
        draft.append(commands.find(entry => entry.app === "") ?? { app: "", command: "", line: -1 })
        message = ""
        editing = true
        if (index < 0 && section >= 0)
            record("hotkey")
    }

    function stopEditing() {
        stopRecording()
        editing = false
        settingsShown = false
        message = ""
    }

    function saveHotkey() {
        const commands = []
        for (let i = 0; i < draft.count; i++) {
            const row = draft.get(i)
            const entry = { app: row.app.trim().replace(/\s+/g, " "), command: row.command.trim(), line: row.line }
            if (i < draft.count - 1 && (entry.app === "") !== (entry.command === "")) {
                message = entry.app === "" ? qsTr("Enter the name of the app.")
                    : qsTr("Enter a command for %1, or Ignore to do nothing there.").arg(entry.app)
                return
            }
            if (entry.command !== "")
                commands.push(entry)
        }
        const apps = commands.map(entry => entry.app)
        const badApp = apps.find(app => app !== "" && !/^[A-Za-z_]\w*( [A-Za-z_]\w*)*$/.test(app))
        // A name that reads as a hotkey turned off is no title either
        const unnamed = editSection < 0 && Whkdrc.parse(`# ${newSection}\nf1 : x`).sections.length < 2
        message = unnamed ? qsTr("Enter a name for the category, like Apps.")
            : editKeys.length === 0 ? qsTr("Press the keys first.")
            : Whkdrc.sameKeys(file.pause, editKeys) ? qsTr("These keys pause whkd. Change that in the settings first.")
            : commands.length === 0 ? qsTr("Enter a command.")
            : commands.some(entry => entry.command.includes("#")) ? qsTr("whkd ends a command at #. Leave it out.")
            : badApp !== undefined ? qsTr("whkd can't find \"%1\": each word of an app's name has to start with a letter, with only letters, digits and _ after it.").arg(badApp)
            : new Set(apps).size < apps.length ? qsTr("Each app can have only one command.") : ""
        if (message !== "")
            return
        const base = source === "" ? Whkdrc.parse(Whkdrc.saveSettings(file, "powershell", [], "")) : file
        if (write(Whkdrc.save(base, editIndex, editSection, editKeys, commands, replaced, newSection.trim()))) {
            // A new hotkey may not match the filter
            if (editIndex < 0)
                filter.clear()
            stopEditing()
            load()
        }
    }

    function removeHotkey() {
        if (write(Whkdrc.remove(file, editIndex))) {
            stopEditing()
            load()
        }
    }

    function showSettings() {
        stopEditing()
        pauseKeys = file.pause
        shellBox.currentIndex = Math.max(0, shellBox.indexOfValue(file.shell))
        hookField.text = file.pauseHook
        settingsShown = true
    }

    function saveSettings() {
        const other = file.hotkeys.find(hotkey => Whkdrc.sameKeys(hotkey.keys, pauseKeys))
        message = other ? qsTr("These keys are already used by: %1").arg(other.commands[0].command)
            : hookField.text.includes("#") ? qsTr("whkd ends a command at #. Leave it out.") : ""
        if (message === "" && write(Whkdrc.saveSettings(file, shellBox.currentText, pauseKeys, hookField.text.trim()))) {
            stopEditing()
            load()
        }
    }

    function record(target: string) {
        if (recorder.running)
            return
        message = ""
        heldKeys = []
        recorderReady = false
        recording = target
        recorder.run()
    }

    function stopRecording() {
        recording = ""
        recorder.kill()
    }

    function recorded(line: string) {
        const [state, ...codes] = line.trim().split(" ")
        if (recording === "")
            return
        recorderReady = true
        heldKeys = Whkdrc.keysFromCodes(codes.map(Number))
        if (state !== "keys")
            return
        const target = recording
        recording = ""
        if (heldKeys.join() === "escape")
            return
        if (heldKeys.length < codes.length)
            message = qsTr("whkd can't use one of these keys.")
        else if (target === "pause")
            pauseKeys = heldKeys
        else
            editKeys = heldKeys
    }

    function openFile() {
        popup.close()
        editor.start()
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        load()
        popup.open()
        if (!editing)
            filter.forceActiveFocus()
    }

    implicitWidth: barRow.implicitWidth
    implicitHeight: barRow.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("whkd hotkeys")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: popup.hide()

    // The commands in the form
    ListModel {
        id: draft
    }

    // Runs only while keys are recorded, and gives the keyboard back after one combination or 10 seconds
    Process {
        id: recorder

        command: ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
            FileStore.resolve(Qt.resolvedUrl("record.ps1"))]
        format: "lines"
        onReceived: value => whkd.recorded(value)
        onFinished: whkd.recording = ""
        onFailed: error => {
            if (whkd.recording !== "")
                whkd.message = qsTr("Could not record keys: %1").arg(error)
            whkd.recording = ""
        }
    }

    Process {
        id: restarter

        command: whkd.settings.restartCommand
        onFinished: whkd.restartNeeded = false
        onFailed: error => whkd.message = qsTr("Could not restart whkd: %1").arg(error)
    }

    Process {
        id: editor

        command: [whkd.settings.editor, whkd.path]
    }

    Hotkey {
        keys: whkd.settings.hotkey
        onActivated: whkd.togglePopup()
    }

    // Hides the popup with the bar
    Connections {
        target: whkd.Window.window
        function onVisibleChanged() {
            if (!whkd.Window.window?.visible)
                popup.hide()
        }
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        color: whkd.settings.popupTextColor
        font.family: whkd.settings.popupIconFont.family
        font.weight: whkd.settings.popupIconFont.weight
        font.variableAxes: whkd.settings.popupIconFont.variableAxes
        font.pixelSize: whkd.settings.popupIconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    component PopupText: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: whkd.settings.popupTextColor
        font: whkd.settings.popupFont
    }

    component IconButton: AbstractButton {
        id: iconButton

        required property string tip

        implicitWidth: 28
        implicitHeight: 28
        Accessible.name: tip
        ToolTip.visible: hovered
        ToolTip.delay: 500
        ToolTip.text: tip
        contentItem: Glyph { text: iconButton.text }
        background: Rectangle {
            radius: 4
            color: iconButton.hovered || iconButton.visualFocus ? whkd.settings.popupHoverColor : "transparent"
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component Keycap: Rectangle {
        id: keycap

        required property string modelData
        readonly property string key: Whkdrc.keyName(modelData)
        readonly property string icon: whkd.settings.keyIcons[key] ?? ""

        implicitWidth: Math.max(26, cap.implicitWidth + 14)
        implicitHeight: 25
        radius: whkd.settings.keyRadius
        color: whkd.settings.keyEdgeColor
        Accessible.role: Accessible.StaticText
        Accessible.name: whkd.keyLabel(key)

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            anchors.bottomMargin: 2
            radius: whkd.settings.keyRadius - 1
            color: whkd.settings.keyColor

            Loader {
                id: cap

                anchors.centerIn: parent
                sourceComponent: keycap.key === "win" ? windowsLogo : keycap.icon !== "" ? keyGlyph : keyText
            }
        }

        // Segoe Fluent Icons has no Windows logo
        Component {
            id: windowsLogo

            Grid {
                columns: 2
                spacing: 1

                Repeater {
                    model: 4

                    Rectangle {
                        width: Math.floor((whkd.settings.keyIconSize - 1) / 2)
                        height: width
                        color: whkd.settings.keyTextColor
                    }
                }
            }
        }

        Component {
            id: keyGlyph

            Glyph {
                text: keycap.icon
                color: whkd.settings.keyTextColor
                font.pixelSize: whkd.settings.keyIconSize
            }
        }

        Component {
            id: keyText

            PopupText {
                text: whkd.keyLabel(keycap.key)
                color: whkd.settings.keyTextColor
                font: whkd.settings.keyFont
            }
        }
    }

    component Keycaps: Row {
        id: keycaps

        required property var keys

        spacing: 4

        Repeater {
            model: keycaps.keys
            delegate: Keycap {}
        }
    }

    // Shows the keys, and records new ones when pressed
    component KeyBox: AbstractButton {
        id: keyBox

        required property string target
        required property var keys
        readonly property bool recording: whkd.recording === target
        readonly property var shownKeys: recording ? whkd.heldKeys : keys

        implicitHeight: 60
        text: recording ? (whkd.recorderReady ? qsTr("Press the keys. Esc cancels.") : qsTr("Starting..."))
            : qsTr("Click, then press the keys")
        onClicked: whkd.record(target)
        contentItem: Item {
            Keycaps {
                anchors.centerIn: parent
                scale: 1.2
                keys: keyBox.shownKeys
            }

            PopupText {
                anchors.centerIn: parent
                visible: keyBox.shownKeys.length === 0
                text: keyBox.text
                color: keyBox.recording ? whkd.settings.accentColor : whkd.settings.popupSecondaryTextColor
            }
        }
        background: Rectangle {
            radius: 4
            color: keyBox.hovered ? whkd.settings.popupHoverColor : whkd.settings.popupCardColor
            border.color: keyBox.recording || keyBox.visualFocus ? whkd.settings.accentColor : whkd.settings.popupDividerColor
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component Field: TextField {
        // Without Qt's right-click menu
        ContextMenu.menu: null
        color: whkd.settings.popupTextColor
        placeholderTextColor: whkd.settings.popupTertiaryTextColor
        font: whkd.settings.popupFont
        Accessible.name: placeholderText
        onTextEdited: whkd.message = ""
    }

    component HotkeyRow: AbstractButton {
        id: row

        required property int place
        readonly property var hotkey: whkd.file.hotkeys[place] ?? null

        implicitHeight: Math.max(32, commandColumn.implicitHeight + 8)
        Accessible.name: hotkey ? `${hotkey.keys.map(key => whkd.keyLabel(Whkdrc.keyName(key))).join(" + ")}: ${hotkey.commands[0].command}` : ""
        onClicked: whkd.edit(place, hotkey.section)
        background: Rectangle {
            radius: 5
            color: row.hovered || row.visualFocus ? whkd.settings.popupHoverColor : "transparent"
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        Keycaps {
            id: rowKeys

            x: 8
            y: 3
            keys: row.hotkey?.keys ?? []
        }

        Column {
            id: commandColumn

            anchors.left: parent.left
            anchors.leftMargin: 20 + Math.max(whkd.settings.keysWidth, rowKeys.implicitWidth)
            anchors.right: parent.right
            anchors.rightMargin: 8
            y: 4

            Repeater {
                model: row.hotkey?.commands ?? []

                delegate: Item {
                    id: command

                    required property var modelData
                    readonly property bool ignored: modelData.command === "Ignore"
                    readonly property int space: modelData.command.indexOf(" ")

                    width: parent?.width ?? 0
                    height: 24
                    ToolTip.visible: commandHover.hovered && commandText.truncated
                    ToolTip.delay: 500
                    ToolTip.text: modelData.command

                    HoverHandler { id: commandHover }

                    PopupText {
                        id: appName

                        anchors.verticalCenter: parent.verticalCenter
                        width: row.hotkey?.block ? 92 : 0
                        visible: width > 0
                        text: command.modelData.app || qsTr("Other apps")
                        color: whkd.settings.popupTertiaryTextColor
                    }

                    // The program is the same in most rows, so what it does stands out
                    PopupText {
                        id: program

                        anchors.left: appName.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: command.space > 0 ? command.modelData.command.slice(0, command.space + 1) : ""
                        color: whkd.settings.popupTertiaryTextColor
                    }

                    PopupText {
                        id: commandText

                        anchors.left: program.right
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: command.ignored ? qsTr("Ignored") : command.modelData.command.slice(command.space + 1)
                        color: command.ignored ? whkd.settings.popupTertiaryTextColor : whkd.settings.popupTextColor
                    }
                }
            }
        }
    }

    component FormLabel: PopupText {
        Layout.topMargin: 8
        color: whkd.settings.popupSecondaryTextColor
    }

    component HotkeyForm: Rectangle {
        implicitHeight: formColumn.implicitHeight + 40
        radius: whkd.settings.formRadius
        color: whkd.settings.formColor
        border.color: whkd.settings.formBorderColor
        Component.onCompleted: {
            if (whkd.editSection < 0)
                nameField.forceActiveFocus()
            else
                formKeys.forceActiveFocus()
        }

        ColumnLayout {
            id: formColumn

            readonly property string section: whkd.file.sections[whkd.editSection] ?? ""

            anchors.fill: parent
            anchors.margins: 20
            spacing: 6

            PopupText {
                Layout.fillWidth: true
                text: whkd.editIndex >= 0 ? qsTr("Edit hotkey") : whkd.editSection < 0 ? qsTr("New category")
                    : formColumn.section !== "" ? qsTr("Add to %1").arg(formColumn.section) : qsTr("Add a hotkey")
                font: whkd.settings.popupTitleFont
            }

            FormLabel {
                visible: nameField.visible
                text: qsTr("Name")
            }

            Field {
                id: nameField

                Layout.fillWidth: true
                visible: whkd.editSection < 0
                placeholderText: qsTr("Name, like Apps")
                onTextChanged: whkd.newSection = text
                onAccepted: whkd.saveHotkey()
            }

            FormLabel { text: whkd.editSection < 0 ? qsTr("Keys of its first hotkey") : qsTr("Keys") }

            KeyBox {
                id: formKeys

                Layout.fillWidth: true
                target: "hotkey"
                keys: whkd.editKeys
            }

            PopupText {
                Layout.fillWidth: true
                // Without keys, the box says it
                opacity: formKeys.shownKeys.length > 0 ? 1 : 0
                text: formKeys.text
                color: whkd.settings.popupTertiaryTextColor
                font: whkd.settings.popupSmallFont
            }

            FormLabel { text: qsTr("Command") }

            // Scrolls when there are more apps than fit
            Flickable {
                id: lines

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: contentHeight
                clip: true
                contentHeight: lineColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                ScrollBar.vertical: ScrollBar {}

                ColumnLayout {
                    id: lineColumn

                    width: lines.width
                    spacing: 6

                    Repeater {
                        model: draft

                        delegate: RowLayout {
                            id: line

                            required property int index
                            required property string app
                            required property string command
                            readonly property bool last: index === draft.count - 1

                            Layout.fillWidth: true
                            spacing: 6

                            Field {
                                Layout.preferredWidth: 140
                                visible: !line.last
                                placeholderText: qsTr("App, like Firefox")
                                text: line.app
                                onTextEdited: draft.setProperty(line.index, "app", text)
                                onAccepted: whkd.saveHotkey()
                            }

                            PopupText {
                                Layout.preferredWidth: 140
                                leftPadding: 10
                                visible: line.last && draft.count > 1
                                text: qsTr("Other apps")
                                color: whkd.settings.popupTertiaryTextColor
                            }

                            Field {
                                Layout.fillWidth: true
                                placeholderText: qsTr("Command, like komorebic retile")
                                text: line.command
                                onTextEdited: draft.setProperty(line.index, "command", text)
                                onAccepted: whkd.saveHotkey()
                            }

                            IconButton {
                                visible: draft.count > 1
                                enabled: !line.last
                                opacity: enabled ? 1 : 0
                                text: whkd.settings.icons.remove
                                tip: qsTr("Remove this app")
                                onClicked: draft.remove(line.index)
                            }
                        }
                    }
                }
            }

            Button {
                visible: whkd.editSection >= 0
                text: qsTr("Add a command for an app")
                onClicked: draft.insert(draft.count - 1, { app: "", command: "", line: -1 })
            }

            PopupText {
                Layout.fillWidth: true
                visible: text !== ""
                wrapMode: Text.Wrap
                text: whkd.message || (whkd.replaced >= 0 && whkd.recording === ""
                    ? qsTr("Already used by: %1").arg(whkd.file.hotkeys[whkd.replaced]?.commands[0].command ?? "") : "")
                color: whkd.message ? whkd.settings.popupErrorColor : whkd.settings.popupWarningColor
                font: whkd.settings.popupSmallFont
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 12
                spacing: 8

                Button {
                    visible: whkd.editIndex >= 0
                    text: qsTr("Delete")
                    palette.buttonText: whkd.settings.popupErrorColor
                    onClicked: whkd.removeHotkey()
                }

                Item { Layout.fillWidth: true }

                Button {
                    text: qsTr("Cancel")
                    onClicked: whkd.stopEditing()
                }

                Button {
                    highlighted: true
                    text: whkd.replaced >= 0 ? qsTr("Replace") : qsTr("Save")
                    onClicked: whkd.saveHotkey()
                }
            }
        }
    }

    component HotkeyColumn: Column {
        // A place in file.hotkeys, its section, and whether it starts it
        readonly property ListModel rows: ListModel {}

        Repeater {
            model: parent.rows

            delegate: Column {
                id: entry

                required property int hotkey
                required property int section
                required property bool first

                width: parent?.width ?? 0

                Item {
                    width: parent.width
                    height: 36
                    visible: entry.first

                    HoverHandler { id: sectionHover }

                    PopupText {
                        x: 8
                        width: parent.width - 48
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                        text: whkd.file.sections[entry.section] || qsTr("Hotkeys")
                        color: whkd.settings.sectionColor
                        font: whkd.settings.sectionFont
                    }

                    IconButton {
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.bottom: parent.bottom
                        opacity: sectionHover.hovered || visualFocus ? 1 : 0
                        text: whkd.settings.icons.add
                        tip: qsTr("Add a hotkey here")
                        onClicked: whkd.edit(-1, entry.section)
                    }
                }

                HotkeyRow {
                    width: parent.width
                    place: entry.hotkey
                }
            }
        }
    }

    Row {
        id: barRow

        height: parent.height
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: whkd.settings.icons.hotkeys
            textFormat: Text.PlainText
            color: whkd.settings.textColor
            font.family: whkd.settings.iconFont.family
            font.weight: whkd.settings.iconFont.weight
            font.variableAxes: whkd.settings.iconFont.variableAxes
            font.pixelSize: whkd.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: whkd.settings.label
            textFormat: Text.PlainText
            color: whkd.settings.textColor
            font: whkd.settings.font
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: whkd.togglePopup()
    }

    ToolTip {
        popupType: Popup.Window
        visible: whkd.settings.tooltip && area.containsMouse && !popup.visible
        delay: 400
        text: qsTr("whkd hotkeys")
        // Away from the bar's edge
        y: whkd.edge === "bottom" ? -implicitHeight - whkd.settings.popupGap : whkd.height + whkd.settings.popupGap
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: "whkd hotkeys"
        width: Math.min(whkd.settings.popupWidth, Math.round(whkd.Screen.width * 0.9))
        height: Math.min(whkd.settings.popupHeight, Math.round(whkd.Screen.height * 0.9))
        x: Math.round(whkd.Screen.virtualX + (whkd.Screen.width - width) / 2)
        y: Math.round(whkd.Screen.virtualY + (whkd.Screen.height - height) / 2)
        anchor: whkd
        font: whkd.settings.popupFont
        theme: whkd.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: whkd.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: whkd.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (visible)
                return
            reveal = 0
            whkd.stopRecording()
            // A hotkey being edited is still there when the popup opens again, such as after copying a command
            if (!whkd.editing) {
                whkd.settingsShown = false
                whkd.message = ""
                filter.clear()
            }
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: whkd.settings.popupRadius
            color: whkd.settings.popupColor
            border.width: 1
            border.color: whkd.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.92 + popup.reveal * 0.08

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                enabled: !whkd.editing
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: whkd.settingsShown ? 10 : 16
                    Layout.rightMargin: 10
                    Layout.topMargin: 10
                    Layout.bottomMargin: 8
                    spacing: 4

                    IconButton {
                        visible: whkd.settingsShown
                        text: whkd.settings.icons.back
                        tip: qsTr("Back")
                        onClicked: whkd.stopEditing()
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: whkd.settingsShown ? qsTr("whkd settings") : qsTr("WHKD Hotkeys")
                        font: whkd.settings.popupTitleFont
                    }

                    Field {
                        id: filter

                        Layout.preferredWidth: 280
                        Layout.rightMargin: 8
                        visible: !whkd.settingsShown
                        placeholderText: qsTr("Filter by key or command")
                        onTextChanged: {
                            whkd.fill()
                            view.contentY = 0
                        }
                    }

                    IconButton {
                        visible: !whkd.settingsShown && !whkd.unreadable
                        text: whkd.settings.icons.add
                        tip: qsTr("Add a category")
                        onClicked: whkd.edit(-1, -1)
                    }

                    IconButton {
                        visible: !whkd.settingsShown && whkd.source !== ""
                        text: whkd.settings.icons.settings
                        tip: qsTr("whkd settings")
                        onClicked: whkd.showSettings()
                    }

                    IconButton {
                        visible: !whkd.settingsShown && (whkd.source !== "" || whkd.unreadable)
                        text: whkd.settings.icons.openFile
                        tip: qsTr("Open whkdrc")
                        onClicked: whkd.openFile()
                    }
                }

                LoadingLine {
                    Layout.fillWidth: true
                    running: restarter.running
                    trackColor: whkd.settings.popupDividerColor
                }

                PopupText {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 10
                    visible: !whkd.settingsShown && text !== ""
                    wrapMode: Text.Wrap
                    text: whkd.problem
                    color: whkd.settings.popupWarningColor
                    font: whkd.settings.popupSmallFont
                }

                Flickable {
                    id: view

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    visible: !whkd.settingsShown
                    clip: true
                    contentHeight: columnRow.height + 16
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}

                    Row {
                        id: columnRow

                        y: 4
                        spacing: 12

                        Repeater {
                            id: columns

                            model: whkd.columnCount
                            delegate: HotkeyColumn {
                                width: (view.width - (whkd.columnCount - 1) * columnRow.spacing) / whkd.columnCount
                            }
                            onCountChanged: whkd.fill()
                        }
                    }

                    Column {
                        y: (view.height - height) / 2
                        width: view.width
                        visible: whkd.matches === 0
                        spacing: 12

                        PopupText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            text: whkd.unreadable ? qsTr("%1 is empty or can't be read.").arg(whkd.path)
                                : whkd.source === "" ? qsTr("There is no %1 yet. Add a hotkey to create it.").arg(whkd.path)
                                : whkd.file.hotkeys.length === 0 ? qsTr("No hotkeys yet") : qsTr("No hotkeys match")
                            color: whkd.settings.popupSecondaryTextColor
                        }

                        Button {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: !whkd.unreadable && whkd.file.hotkeys.length === 0
                            text: qsTr("Add a hotkey")
                            onClicked: whkd.edit(-1, whkd.file.sections.length - 1)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.maximumWidth: 480
                    Layout.margins: 16
                    Layout.alignment: Qt.AlignHCenter
                    visible: whkd.settingsShown
                    spacing: 6

                    PopupText {
                        text: qsTr("Shell that runs the commands")
                        color: whkd.settings.popupSecondaryTextColor
                    }

                    ComboBox {
                        id: shellBox

                        Layout.fillWidth: true
                        model: ["pwsh", "powershell", "cmd"]
                        popup.popupType: Popup.Window
                        Accessible.name: qsTr("Shell that runs the commands")
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 10

                        PopupText {
                            Layout.fillWidth: true
                            text: qsTr("Hotkey that pauses all others")
                            color: whkd.settings.popupSecondaryTextColor
                        }

                        IconButton {
                            opacity: enabled ? 1 : 0
                            enabled: whkd.pauseKeys.length > 0
                            text: whkd.settings.icons.remove
                            tip: qsTr("Remove this hotkey")
                            onClicked: whkd.pauseKeys = []
                        }
                    }

                    KeyBox {
                        Layout.fillWidth: true
                        target: "pause"
                        keys: whkd.pauseKeys
                    }

                    PopupText {
                        Layout.topMargin: 10
                        text: qsTr("Command to run when pausing or resuming")
                        color: whkd.settings.popupSecondaryTextColor
                    }

                    Field {
                        id: hookField

                        Layout.fillWidth: true
                        enabled: whkd.pauseKeys.length > 0
                        placeholderText: qsTr("Command, like komorebic toggle-pause")
                        onAccepted: whkd.saveSettings()
                    }

                    PopupText {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        text: whkd.message
                        color: whkd.settings.popupErrorColor
                        font: whkd.settings.popupSmallFont
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 10
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        Button {
                            text: qsTr("Cancel")
                            onClicked: whkd.stopEditing()
                        }

                        Button {
                            highlighted: true
                            text: qsTr("Save")
                            onClicked: whkd.saveSettings()
                        }
                    }

                    Item { Layout.fillHeight: true }
                }

                ColumnLayout {
                    id: footer

                    // While a hotkey is edited, the message is in its form
                    readonly property string message: whkd.editing ? "" : whkd.message

                    Layout.fillWidth: true
                    visible: !whkd.settingsShown && (message !== "" || whkd.restartNeeded)
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: whkd.settings.popupDividerColor
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 12
                        Layout.topMargin: 10
                        Layout.bottomMargin: 10
                        spacing: 12

                        PopupText {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: footer.message || qsTr("Saved. Restart whkd to use the changes.")
                            color: footer.message ? whkd.settings.popupErrorColor : whkd.settings.popupSecondaryTextColor
                        }

                        Button {
                            highlighted: true
                            visible: whkd.restartNeeded
                            enabled: !restarter.running
                            text: qsTr("Restart whkd")
                            onClicked: {
                                whkd.message = ""
                                restarter.run()
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: whkd.editing
                radius: whkd.settings.popupRadius
                color: whkd.settings.smokeColor

                Loader {
                    x: Math.round((parent.width - width) / 2)
                    y: Math.round((parent.height - height) / 2)
                    width: Math.min(whkd.settings.formWidth, parent.width - 32)
                    height: Math.min(implicitHeight, parent.height - 32)
                    active: whkd.editing
                    sourceComponent: HotkeyForm {}
                    // Esc leaves the form, not the popup
                    Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
                    Keys.onEscapePressed: whkd.stopEditing()
                    onActiveChanged: {
                        if (!active)
                            filter.forceActiveFocus()
                    }
                }
            }
        }
    }
}
