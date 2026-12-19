pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../integrations"
import "../../themes/ColorSchemes"
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

// Ported from the YASB 2 widget named komorebi_active_layout.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }
    readonly property Preferences.PreferenceFile viewPreference: Preferences.PreferenceFile {
        path: Addon.Storage.file("KomorebiLayout/komorebi-layout-view.txt")
        accepts: mode => mode === "list" || mode === "blocks"
    }
    readonly property bool listMode: viewPreference.text.trim() !== "blocks"

    component Settings: QtObject {
        required property Theme theme

        property int menuWidth: 280
        property color menuColor: theme.popup.background
        property color accentColor: theme.colors.accent
        property color textColor: theme.colors.text
        property color onAccentColor: theme.colors.textOnAccent
        property color hoverColor: theme.colors.controlHover
        property color cardColor: theme.colors.card
        property color selectedColor: Qt.tint(cardColor, Qt.alpha(accentColor, 0.22))
        property color secondaryTextColor: theme.colors.textSecondary
        property font rowFont
        rowFont.family: theme.menu.font.family
        rowFont.pixelSize: 13
        property font titleFont
        titleFont.family: theme.popup.font.family
        titleFont.pixelSize: 20
        titleFont.weight: Font.Bold
        property font labelFont
        labelFont.family: theme.popup.font.family
        labelFont.pixelSize: 11
        labelFont.weight: Font.DemiBold
        labelFont.letterSpacing: 0.9
    }

    KomorebiWorkspacesModel {
        id: komorebi
        screenName: root.bar.screenName
    }

    Timer {
        id: startupDelay
        // Give the native subscription time to start before polling.
        interval: 3000
        running: !komorebi.connected
    }

    KomorebiCommand {
        id: stateQuery
        args: ["state"]
        // Some commands change state without publishing a notification.
        // While disconnected, check for the daemon before querying it.
        command: komorebi.connected ? [executable, ...args] : [
            "powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("../../integrations/ReadKomorebiState.ps1").toString()),
            executable
        ]
        format: "json"
        encoding: "utf-8"
        timeout: 2500
        active: !startupDelay.running
        interval: data?.monitors && !error ? 1500 : 5000
    }

    KomorebiCommand {
        id: layoutCommand
        onFinished: stateQuery.run()
    }

    KomorebiCommand {
        id: monocleCommand
        args: ["toggle-monocle"]
        onFinished: stateQuery.run()
    }

    KomorebiCommand {
        id: pauseCommand
        args: ["toggle-pause"]
        onFinished: stateQuery.run()
    }

    KomorebiCommand {
        id: tilingCommand
        args: ["toggle-tiling"]
        onFinished: stateQuery.run()
    }

    readonly property var snapshot: stateQuery.error ? null : stateQuery.data
    readonly property var workspace: {
        const monitors = snapshot?.monitors
        const monitor = monitors?.elements?.[monitors.focused]
        const workspaces = monitor?.workspaces
        return workspaces?.elements?.[workspaces.focused] ?? null
    }
    readonly property string layoutName: {
        const layout = workspace?.layout
        return typeof layout === "string" ? layout : layout?.Default ?? (layout ? "Custom" : "")
    }
    readonly property string activeLayoutKey: layoutKey(layoutName)
    readonly property bool paused: snapshot?.is_paused ?? false
    readonly property bool monocle: !!workspace?.monocle_container
    readonly property bool tiling: workspace?.tile ?? false
    readonly property bool shown: layoutName !== ""

    function layoutKey(layout: string): string {
        return layout.toLowerCase().replace(/[-_ ]/g, "")
    }

    function layoutIcon(layout) {
        const name = layoutKey(layout)
        if (name === "bsp")
            return "\ue66b"
        if (name === "columns")
            return "\ue8ec"
        if (name === "rows")
            return "\uf101"
        if (name === "grid")
            return "\ue9b0"
        if (name === "scrolling")
            return "\ue8eb"
        if (name === "verticalstack" || name === "ultrawideverticalstack")
            return "\uf114"
        if (name === "horizontalstack")
            return "\ue8e9"
        if (name === "rightmainverticalstack")
            return "\uf7e4"
        return "\ue66b"
    }

    function chooseLayout(layout) {
        layoutCommand.args = ["change-layout", layout]
        layoutCommand.run()
        layoutMenu.close()
    }

    function openMenu() {
        if (whkdPopup.visible)
            return
        viewPreference.refresh()
        layoutMenu.open()
    }

    function openWhkdPopup() {
        if (!shown || whkdPopup.visible)
            return
        const origin = mapToGlobal(0, 0)
        const gap = theme.popup.gap
        const px = bar.edge === "right" ? origin.x - whkdPopup.width - gap
            : bar.edge === "left" ? origin.x + width + gap : origin.x
        const py = bar.edge === "bottom" ? origin.y - whkdPopup.height - gap
            : bar.edge === "top" ? origin.y + height + gap : origin.y
        whkdPopup.x = Math.round(Math.max(Screen.virtualX + 8,
            Math.min(px, Screen.virtualX + Screen.width - whkdPopup.width - 8)))
        whkdPopup.y = Math.round(Math.max(Screen.virtualY + 8,
            Math.min(py, Screen.virtualY + Math.min(Screen.height, Screen.desktopAvailableHeight) - whkdPopup.height - 8)))
        whkdPopup.open()
    }

    Component.onDestruction: whkdPopup.hide()

    onShownChanged: {
        if (!shown) {
            layoutMenu.close()
            whkdPopup.close()
        }
    }

    function setListMode(useList: bool) {
        if (listMode === useList)
            return
        viewPreference.save(useList ? "list" : "blocks")
    }

    visible: shown
    implicitWidth: shown ? Math.ceil(content.implicitWidth) : 0
    implicitHeight: bar.vertical ? (shown ? 20 + sideLabel.implicitHeight : 0) : 26

    component MenuGlyph: Text {
        font.family: root.theme.popup.iconFont.family
        font.weight: root.theme.popup.iconFont.weight
        font.variableAxes: root.theme.popup.iconFont.variableAxes
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    component MenuButton: Button {
        id: button

        property string glyph: ""
        property bool chosen: false
        property bool block: false
        property bool primary: false
        property bool joinsAbove: false
        property bool joinsBelow: false
        property string trailingGlyph: chosen ? "\ue668" : ""
        readonly property bool filled: chosen && primary
        readonly property color ink: filled ? root.settings.onAccentColor : root.settings.textColor
        readonly property color glyphInk: filled ? root.settings.onAccentColor : root.settings.accentColor

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: block ? 64 : 28
        leftPadding: block ? 7 : 10
        rightPadding: block ? 6 : 10
        topPadding: block ? 4 : 0
        bottomPadding: block ? 10 : 0
        font: root.settings.rowFont
        Accessible.checkable: true
        Accessible.checked: chosen

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        background: Rectangle {
            radius: button.block ? 14 : 15
            topLeftRadius: button.joinsAbove ? 5 : radius
            topRightRadius: topLeftRadius
            bottomLeftRadius: button.joinsBelow ? 5 : radius
            bottomRightRadius: bottomLeftRadius
            color: button.filled
                ? Qt.tint(root.settings.accentColor, Qt.alpha(button.ink, button.down ? 0.20 : button.hovered ? 0.11 : 0))
                : button.hovered || button.down ? root.settings.hoverColor
                : button.chosen ? root.settings.selectedColor : root.settings.cardColor
            border.width: button.visualFocus ? 1 : 0
            border.color: button.glyphInk
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        contentItem: GridLayout {
            columns: button.block ? 2 : 3
            columnSpacing: button.block ? 4 : 6
            rowSpacing: 1

            MenuGlyph {
                Layout.row: button.block ? 1 : 0
                Layout.column: 0
                Layout.preferredWidth: button.block ? 16 : 18
                text: button.glyph
                color: button.glyphInk
            }

            Text {
                Layout.row: button.block ? 1 : 0
                Layout.column: 1
                Layout.fillWidth: true
                Layout.fillHeight: button.block
                Layout.minimumHeight: 0
                text: button.text
                textFormat: Text.PlainText
                color: button.ink
                font: button.font
                elide: Text.ElideRight
                wrapMode: button.block ? Text.Wrap : Text.NoWrap
                maximumLineCount: button.block ? 2 : 1
                verticalAlignment: Text.AlignVCenter
            }

            MenuGlyph {
                Layout.row: 0
                Layout.column: button.block ? 1 : 2
                Layout.preferredWidth: 16
                Layout.preferredHeight: button.block ? 12 : -1
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                text: button.trailingGlyph
                font.pixelSize: button.block ? 12 : 15
                color: button.glyphInk
            }
        }
    }

    component MenuLabel: Text {
        Layout.fillWidth: true
        color: root.settings.secondaryTextColor
        font: root.settings.labelFont
        textFormat: Text.PlainText
    }

    Row {
        id: content
        anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
        height: root.height - sideLabel.implicitHeight
        spacing: 4

        Text {
            id: layoutGlyph

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.activeLayoutKey === "columns" ? 0 : 1
            text: root.layoutIcon(root.layoutName)
            color: layoutHover.color
            font.family: root.theme.bar.iconFont.family
            font.weight: root.theme.bar.iconFont.weight
            font.variableAxes: root.theme.bar.iconFont.variableAxes
            // Columns has a shorter drawing than the other layout glyphs.
            font.pixelSize: root.activeLayoutKey === "columns" ? 20 : 19

            BarIconHover {
                id: layoutHover
                theme: root.theme
                baseColor: root.theme.colors.accent
                hovered: layoutArea.containsMouse
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.paused && root.bar.widgetText.KomorebiLayout && !root.bar.vertical
            text: ColorSchemes.translate("komorebi.paused")
            textFormat: Text.PlainText
            color: layoutHover.color
            font: root.theme.bar.font
        }
    }

    SideBarLabel {
        id: sideLabel
        text: root.paused && root.bar.vertical && root.bar.widgetText.KomorebiLayout
            ? ColorSchemes.translate("komorebi.paused") : ""
        sideways: true
        labelFont: root.theme.bar.font
        ink: layoutHover.color
    }

    MouseArea {
        id: layoutArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                if (layoutMenu.visible)
                    layoutMenu.close()
                else
                    root.openMenu()
            }
            else if (mouse.button === Qt.MiddleButton)
                monocleCommand.run()
            else
                pauseCommand.run()
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: layoutGlyph
        hoverRequested: layoutArea.containsMouse && !layoutArea.pressed && !layoutMenu.visible && !whkdPopup.visible
        tonalDetail: true
        text: ColorSchemes.translate("komorebi.activeLayout")
        detail: layoutOptions.model.find(option => root.layoutKey(option[0]) === root.activeLayoutKey)?.[1] ?? root.layoutName
    }

    HoverHandler { id: triggerHover }

    Popup {
        id: layoutMenu
        property point dragOffset: Qt.point(0, 0)
        property bool openShortcutsAfterClose: false

        Component.onCompleted: Qt.callLater(() => (root.bar as Layouts.PopupWatchingBar)?.watchCustomPopup(layoutMenu, {
            triggerHovered: Qt.binding(() => triggerHover.hovered),
            popupHovered: Qt.binding(() => panelHover.hovered),
            popupVisible: Qt.binding(() => layoutMenu.visible),
            openPreview: () => root.openMenu(),
            closePreview: () => layoutMenu.close()
        }))
        parent: root
        popupType: Popup.Window
        width: root.settings.menuWidth
        x: layoutMenu.dragOffset.x + (root.bar.edge === "right" ? -width - root.theme.popup.gap
            : root.bar.edge === "left" ? root.width + root.theme.popup.gap : 0)
        y: layoutMenu.dragOffset.y + (root.bar.edge === "bottom" ? -height - root.theme.popup.gap
            : root.bar.edge === "top" ? root.height + root.theme.popup.gap : 0)
        padding: 10
        margins: 8
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onOpened: contentItem.Window.window?.requestActivate()
        onClosed: {
            dragOffset = Qt.point(0, 0)
            if (openShortcutsAfterClose && root.shown)
                Qt.callLater(root.openWhkdPopup)
            openShortcutsAfterClose = false
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.theme.menu.openDuration }
        }

        background: Rectangle {
            color: ColorSchemes.popupSurface(root.settings.menuColor)
            radius: (root.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 24
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
        }

        contentItem: ColumnLayout {
            spacing: 7
            HoverHandler { id: panelHover }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 3
                Layout.topMargin: 2
                spacing: 6

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    MenuLabel {
                        text: ColorSchemes.translate("komorebi.komorebi")
                    }

                    Text {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("komorebi.activeLayout")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.textColor
                        font: root.settings.titleFont

                        PopupDragArea {
                            onMoved: (dx, dy) => layoutMenu.dragOffset = Qt.point(
                                layoutMenu.dragOffset.x + dx, layoutMenu.dragOffset.y + dy)
                        }
                    }
                }

                Rectangle {
                    implicitWidth: viewOptions.implicitWidth + 4
                    implicitHeight: viewOptions.implicitHeight + 4
                    radius: height / 2
                    color: root.settings.cardColor

                    Row {
                        id: viewOptions
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: [ColorSchemes.translate("common.list"), ColorSchemes.translate("common.grid")]

                            delegate: Button {
                                id: viewOption
                                required property int index
                                required property string modelData
                                readonly property bool useList: index === 0
                                readonly property bool selected: root.listMode === useList

                                text: modelData
                                font: root.settings.rowFont
                                implicitWidth: root.listMode ? 55 : 50
                                implicitHeight: 26
                                leftPadding: 0
                                rightPadding: 0
                                topPadding: 0
                                bottomPadding: 0
                                Accessible.role: Accessible.RadioButton
                                Accessible.checkable: true
                                Accessible.checked: selected
                                onClicked: root.setListMode(useList)
                                HoverHandler { cursorShape: Qt.PointingHandCursor }

                                contentItem: Text {
                                    text: viewOption.text
                                    font: viewOption.font
                                    color: viewOption.selected ? root.settings.onAccentColor : root.settings.textColor
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    radius: height / 2
                                    color: viewOption.selected ? root.settings.accentColor
                                        : viewOption.hovered ? root.settings.hoverColor : "transparent"
                                    border.width: viewOption.visualFocus ? 1 : 0
                                    border.color: viewOption.selected ? root.settings.onAccentColor : root.settings.accentColor
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                            }
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: root.listMode ? 1 : 2
                columnSpacing: 5
                rowSpacing: root.listMode ? 2 : 5
                uniformCellWidths: true

                Repeater {
                    id: layoutOptions
                    model: [
                        ["bsp", ColorSchemes.translate("komorebi.bsp")],
                        ["columns", ColorSchemes.translate("komorebi.columns")],
                        ["rows", ColorSchemes.translate("komorebi.rows")],
                        ["grid", ColorSchemes.translate("komorebi.grid")],
                        ["vertical-stack", ColorSchemes.translate("komorebi.verticalStack")],
                        ["horizontal-stack", ColorSchemes.translate("komorebi.horizontalStack")],
                        ["ultrawide-vertical-stack", ColorSchemes.translate("komorebi.ultrawideVerticalStack")],
                        ["right-main-vertical-stack", ColorSchemes.translate("komorebi.stackMainOnTheRight")]
                    ]

                    delegate: MenuButton {
                        required property int index
                        required property var modelData
                        glyph: root.layoutIcon(modelData[0])
                        text: modelData[1]
                        chosen: root.activeLayoutKey === root.layoutKey(modelData[0])
                        block: !root.listMode
                        primary: true
                        joinsAbove: !block && index > 0
                        joinsBelow: !block && index < layoutOptions.count - 1

                        onClicked: root.chooseLayout(modelData[0])
                    }
                }
            }

            MenuLabel {
                Layout.leftMargin: 4
                text: ColorSchemes.translate("komorebi.modes")
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                MenuButton {
                    glyph: "\ue9b0"
                    text: ColorSchemes.translate("komorebi.toggleTiling")
                    chosen: root.tiling
                    joinsBelow: true
                    onClicked: {
                        tilingCommand.run()
                        layoutMenu.close()
                    }
                }

                MenuButton {
                    glyph: "\ue5d0"
                    text: ColorSchemes.translate("komorebi.toggleMonocleMode")
                    chosen: root.monocle
                    joinsAbove: true
                    joinsBelow: true
                    onClicked: {
                        monocleCommand.run()
                        layoutMenu.close()
                    }
                }

                MenuButton {
                    glyph: root.paused ? "\ue037" : "\ue034"
                    text: root.paused ? ColorSchemes.translate("komorebi.resumeKomorebi") : ColorSchemes.translate("komorebi.pauseKomorebi")
                    chosen: root.paused
                    joinsAbove: true
                    onClicked: {
                        pauseCommand.run()
                        layoutMenu.close()
                    }
                }
            }

            MenuButton {
                glyph: "\ue312"
                text: ColorSchemes.translate("komorebi.whkdHotkeys")
                trailingGlyph: "\ue5cc"
                Accessible.checkable: false
                onClicked: {
                    layoutMenu.openShortcutsAfterClose = true
                    layoutMenu.close()
                }
            }
        }
    }

    WhkdHotkeysPopup {
        id: whkdPopup
        property bool returnToLayout: false
        anchor: root
        theme: root.theme
        width: Math.min(448, Math.max(260, root.Screen.width - 16))
        height: Math.min(492, Math.max(245, root.Screen.desktopAvailableHeight * 0.7))
        onBackRequested: {
            returnToLayout = true
            close()
        }
        onVisibleChanged: {
            if (!visible && returnToLayout && root.shown)
                Qt.callLater(root.openMenu)
            if (!visible)
                returnToLayout = false
        }
    }
}
