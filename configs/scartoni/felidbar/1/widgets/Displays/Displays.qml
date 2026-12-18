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
import "displays-logic.js" as Logic
import "../../themes/ColorSchemes"

// Displays: the display layout and settings, from the bar. A left click opens a popup with the layouts (Extended,
// Mirrored, each monitor alone) and each monitor's brightness, contrast and display settings; a right click swaps
// between two layouts chosen in Prefs. DisplaysState reads the layout and runs the changes through displays.ps1, and
// runs yasbc reload after Make main display. README.md has the details
Item {
    id: root

    component Icons: QtObject {
        property string monitor
        property string swap
        property string brightness
        property string contrast
        property string chevronClosed
        property string chevronOpen
    }

    component Settings: QtObject {
        required property Theme theme

        property string title: ColorSchemes.translate("displays.title")
        // Keys that open the popup, such as "alt+shift+d"; "" for none
        property string hotkey: ""
        property color textColor: theme.colors.accent
        // The bar icon's color while an error shows
        property color warningColor: theme.colors.warning
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize - 1
        readonly property Icons icons: Icons {
            monitor: "\uef5b"
            swap: "\ue8d4"
            brightness: "\ue1ac"
            contrast: "\ueb37"
            chevronClosed: "\ue5cc"
            chevronOpen: "\ue5cf"
        }
        property int popupWidth: 440
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.controlHover
        property color tileColor: theme.colors.card
        property color tileCurrentColor: theme.colors.accent
        property color tileCurrentTextColor: theme.colors.textOnAccent
        property color cardColor: theme.colors.card
        property color errorColor: theme.colors.critical
        property real popupRadius: (theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 26
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupNameFont
        popupNameFont.family: theme.popup.font.family
        popupNameFont.pixelSize: 18
        popupNameFont.weight: 600
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 24
        popupTitleFont.weight: 600
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int popupIconSize: 16
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property string edge: bar.edge

    // This widget's section of the config's settings file, read through PrefsReader so it applies on a bar without
    // Prefs too. Prefs calls prefsReload() after each Apply
    readonly property string prefsId: "avodahrwx.displays"
    readonly property PrefsReader stored: PrefsReader {
        addon: root.prefsId
    }
    readonly property var prefsValues: stored.values

    // Prefs calls this after it saves the settings file
    function prefsReload() {
        stored.reload()
    }
    // The right click's pair, as the Prefs panel shows it
    readonly property string prefsTitle: settings.title
    readonly property var prefsItems: Logic.prefsItems(DisplaysState.state, ColorSchemes.translate)
    // A click opens a popup, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    readonly property var displayState: DisplaysState.state
    readonly property var monitors: Logic.monitorsOf(displayState)
    // The monitor cards' model: their ids, replaced only when monitors come or go. Each card reads its monitor from
    // the state by id, so a new read of the state (each second while a change waits for Keep) updates the cards in
    // place instead of destroying and rebuilding them, with their sliders and drop-downs
    property var cardIds: []
    onMonitorsChanged: {
        const ids = monitors.map(monitor => monitor.id)
        if (ids.join("\n") !== cardIds.join("\n"))
            cardIds = ids
    }
    readonly property int activeCount: Logic.activeMonitors(displayState).length
    readonly property var tiles: Logic.tiles(displayState, ColorSchemes.translate)
    readonly property string currentLayout: Logic.current(displayState)
    readonly property var swapPair: Logic.swapPair(displayState, prefsValues.swapFirst, prefsValues.swapSecond)
    readonly property string swap: Logic.swapTarget(displayState, prefsValues.swapFirst, prefsValues.swapSecond)
    readonly property color iconColor: DisplaysState.error !== "" ? settings.warningColor : settings.textColor

    function placePopup() {
        if (!popup.manuallyPositioned)
            popup.place(root, edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        DisplaysState.refresh()
        screenLevels.refresh()
        placePopup()
        popup.open()
    }

    function choose(layout: string) {
        if (DisplaysState.canChange && layout !== currentLayout)
            DisplaysState.apply(layout)
    }

    function swapLayouts() {
        if (DisplaysState.canChange)
            DisplaysState.apply(swap)
    }

    // The main display sits at 0,0 in Windows' desktop, so this is the bar on the main display
    readonly property bool onMainScreen: root.Screen.virtualX === 0 && root.Screen.virtualY === 0

    // A change waiting for Keep opens the popup on the main display's bar, so Keep and Revert are in front of the user,
    // even when the change closed the popup or rebuilt the bar
    function showPending() {
        const pending = DisplaysState.pending
        if (pending === null || pending.id === "projection" || pending.deadline === DisplaysState.shownDeadline || !onMainScreen)
            return
        // Once per change, even when a popup is already showing it, so closing the popup (Esc, the bar icon) holds
        // while the same change is read each second
        DisplaysState.shownDeadline = pending.deadline
        DisplaysState.error = ""
        if (DisplaysState.openPopups > 0 || !root.Window.window?.visible)
            return
        placePopup()
        popup.open()
    }

    Connections {
        target: DisplaysState
        function onPendingChanged() { root.showPending() }
    }

    implicitWidth: Math.max(theme.bar.iconFont.pixelSize, icon.implicitWidth)
    implicitHeight: icon.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("format.dotSeparated").arg(settings.title).arg(
        Logic.layoutName(displayState, ColorSchemes.translate))
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // Whether this widget's popup is counted in DisplaysState.openPopups
    property bool counted: false
    function setCounted(open: bool) {
        if (open === counted)
            return
        counted = open
        DisplaysState.openPopups += open ? 1 : -1
    }

    // The popup is a separate window, so hide it when the widget is destroyed, and stop counting it
    Component.onDestruction: {
        popup.hide()
        setCounted(false)
    }
    Component.onCompleted: Qt.callLater(root.showPending)

    DisplayBrightness {
        id: screenLevels

        window: root.Window.window
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
            else
                Qt.callLater(root.showPending)
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    Text {
        id: icon

        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.bar.vertical ? 0 : 1
        text: root.settings.icons.monitor
        textFormat: Text.PlainText
        color: displaysHover.color
        font.family: root.settings.iconFont.family
        font.weight: root.settings.iconFont.weight
        font.variableAxes: root.settings.iconFont.variableAxes
        font.pixelSize: root.settings.iconSize

        BarIconHover {
            id: displaysHover
            theme: root.theme
            baseColor: root.iconColor
            hovered: displayArea.containsMouse
        }
    }

    MouseArea {
        id: displayArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.swapLayouts()
            else
                root.togglePopup()
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: icon
        hoverRequested: displayArea.containsMouse && !displayArea.pressed && !popup.visible
        text: root.settings.title
        tonalDetail: true
        detail: DisplaysState.error !== "" ? ColorSchemes.translate("displays.readFailed")
            : Logic.layoutName(root.displayState, ColorSchemes.translate)
    }

    component LevelRow: Rectangle {
        id: level

        required property string glyph
        required property string name
        required property string label
        property int value: -1
        property bool first: false
        property bool last: false

        signal moved(int value)

        Layout.fillWidth: true
        implicitHeight: levelContent.implicitHeight + 16
        topLeftRadius: first ? 18 : 7
        topRightRadius: topLeftRadius
        bottomLeftRadius: last ? 18 : 7
        bottomRightRadius: bottomLeftRadius
        color: root.settings.cardColor

        ColumnLayout {
            id: levelContent

            x: 13
            y: 8
            width: parent.width - 26
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 7

                Text {
                    text: level.glyph
                    color: root.theme.colors.accent
                    font.family: root.settings.popupIconFont.family
                    font.weight: root.settings.popupIconFont.weight
                    font.variableAxes: root.settings.popupIconFont.variableAxes
                    font.pixelSize: root.settings.popupIconSize
                    Accessible.ignored: true
                }
                Text {
                    Layout.fillWidth: true
                    text: level.label
                    color: root.settings.popupTextColor
                    font: root.settings.popupFont
                    elide: Text.ElideRight
                }
                Text {
                    text: ColorSchemes.translate("format.percent").arg(Math.round(levelSlider.pressed ? levelSlider.value : level.value))
                    color: root.theme.colors.accent
                    font: root.settings.popupFont
                }
            }

            Slider {
                id: levelSlider

                Layout.fillWidth: true
                implicitHeight: 20
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
                wheelEnabled: false
                from: 0
                to: 100
                stepSize: 1
                value: Math.max(0, level.value)
                enabled: level.value >= 0
                onMoved: level.moved(Math.round(value))
                Accessible.name: level.name

                background: Item {
                    readonly property real handleStart: levelSlider.visualPosition
                        * Math.max(0, width - levelSlider.implicitHandleWidth)
                    readonly property real trailingStart: Math.min(width, handleStart + levelSlider.implicitHandleWidth + 3)

                    y: (levelSlider.height - height) / 2
                    width: levelSlider.availableWidth
                    height: 10

                    Rectangle {
                        width: Math.max(0, parent.handleStart - 3)
                        height: parent.height
                        radius: height / 2
                        color: root.theme.colors.accent
                    }
                    Rectangle {
                        x: parent.trailingStart
                        width: parent.width - x
                        height: parent.height
                        radius: height / 2
                        color: root.theme.colors.controlHover
                    }
                }

                handle: Rectangle {
                    implicitWidth: 5
                    implicitHeight: 20
                    x: levelSlider.visualPosition * Math.max(0, levelSlider.availableWidth - width)
                    y: (levelSlider.height - height) / 2
                    radius: width / 2
                    color: root.theme.colors.accent
                    border.width: levelSlider.visualFocus ? 1 : 0
                    border.color: root.theme.colors.textOnAccent
                }
            }

        }
    }

    // A small heading over a part of the popup
    component SectionLabel: Text {
        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.topMargin: 8
        textFormat: Text.PlainText
        color: root.settings.popupSecondaryTextColor
        font.family: root.settings.popupFont.family
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 1
        font.capitalization: Font.AllUppercase
        Accessible.role: Accessible.Heading
    }

    component SettingRow: Rectangle {
        property bool last: false
        default property alias controls: settingsRow.data

        Layout.fillWidth: true
        implicitHeight: settingsRow.implicitHeight + 12
        topLeftRadius: 7
        topRightRadius: 7
        bottomLeftRadius: last ? 18 : 7
        bottomRightRadius: bottomLeftRadius
        color: root.settings.cardColor

        RowLayout {
            id: settingsRow

            x: 13
            y: 6
            width: parent.width - 26
            spacing: 8
        }
    }

    // The name of a setting in a monitor card's Display settings
    component SettingName: Text {
        Layout.preferredWidth: 132
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.settings.popupTextColor
        font: root.settings.popupFont
    }

    // A drop-down of a Display settings section. Its list is a window of its own, so it can reach past the popup;
    // it's raised above the popup each time it opens, as YASB's own popup windows can come back on top of it after
    // being shown again
    component SettingBox: ComboBox {
        id: box

        Layout.fillWidth: true
        popup.popupType: Popup.Window
        font: root.settings.popupFont
        palette.buttonText: root.settings.popupTextColor
        palette.text: root.settings.popupTextColor
        palette.highlight: root.theme.colors.accent
        background: Rectangle {
            implicitHeight: 34
            radius: height / 2
            color: box.hovered ? root.settings.popupHoverColor
                : Qt.tint(root.settings.cardColor, Qt.alpha(root.theme.colors.accent, 0.09))
            border.width: box.visualFocus ? 1 : 0
            border.color: root.theme.colors.accent
        }
        popup.background: Rectangle {
            radius: 15
            color: root.settings.cardColor
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.settings.popupBorderColor
        }
        delegate: ItemDelegate {
            id: optionRow

            required property int index

            width: box.popup.availableWidth
            implicitHeight: 34
            leftPadding: 10
            rightPadding: 10
            topPadding: 0
            bottomPadding: 0
            highlighted: box.highlightedIndex === index
            text: box.textAt(index)
            font: root.settings.popupFont
            contentItem: Text {
                text: optionRow.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                color: optionRow.index === box.currentIndex ? root.theme.colors.accent : root.settings.popupTextColor
                font: optionRow.font
            }
            background: Rectangle {
                radius: 10
                color: optionRow.highlighted || optionRow.hovered ? root.settings.popupHoverColor : "transparent"
            }
        }
        popup.onAboutToShow: box.popup.contentItem.Window.window?.raise()
        popup.onOpened: Qt.callLater(() => box.popup.contentItem.Window.window?.raise())
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading

        property real reveal: 0

        title: root.settings.title
        objectName: "menu"
        width: Math.min(root.settings.popupWidth, root.Screen.width - 16)
        height: Math.min(popupContent.implicitHeight, root.Screen.desktopAvailableHeight - 52)
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        // Stays open while a change runs or waits for Keep, so a click elsewhere doesn't hide the countdown
        pinned: !DisplaysState.canChange
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            root.setCounted(visible)
            if (!visible) {
                reveal = 0
                viewport.contentY = 0
            }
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

            Flickable {
                id: viewport

                anchors.fill: parent
                contentWidth: width
                contentHeight: popupContent.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
            }

            ColumnLayout {
                id: popupContent

                parent: viewport.contentItem
                width: viewport.width
                spacing: 0

                Text {
                    id: panelHeading
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 14
                    Layout.bottomMargin: 7
                    text: root.settings.title
                    textFormat: Text.PlainText
                    color: root.settings.popupTextColor
                    font: root.settings.popupTitleFont
                }

                LoadingLine {
                    Layout.fillWidth: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    visible: DisplaysState.busy
                    running: DisplaysState.busy
                    trackColor: root.settings.popupDividerColor
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 10
                    visible: DisplaysState.error !== ""
                    text: DisplaysState.error
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.settings.errorColor
                    font: root.settings.popupSmallFont
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 10
                    visible: root.displayState === null && DisplaysState.error === ""
                    text: ColorSchemes.translate("displays.reading")
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupSmallFont
                }

                SectionLabel {
                    visible: root.tiles.length > 0
                    text: ColorSchemes.translate("displays.layout")
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.topMargin: 6
                    visible: root.tiles.length > 0
                    columns: root.tiles.length <= 4 ? 2 : 3
                    columnSpacing: 4
                    rowSpacing: 4

                    Repeater {
                        model: root.tiles

                        delegate: Rectangle {
                            id: tile

                            required property var modelData
                            readonly property bool current: modelData.value === root.currentLayout
                            readonly property bool inPair: modelData.value === root.swapPair.first
                                || modelData.value === root.swapPair.second
                            readonly property color inkColor: current ? root.settings.tileCurrentTextColor
                                : root.settings.popupTextColor

                            Layout.fillWidth: true
                            // Equal columns, whatever the labels' widths
                            Layout.preferredWidth: 1
                            implicitHeight: 64
                            radius: current ? 24 : 13
                            color: current ? root.settings.tileCurrentColor
                                : tileArea.containsMouse || activeFocus ? root.settings.popupHoverColor
                                : root.settings.tileColor
                            activeFocusOnTab: DisplaysState.canChange
                            Keys.onReturnPressed: root.choose(tile.modelData.value)
                            Keys.onSpacePressed: root.choose(tile.modelData.value)
                            opacity: !DisplaysState.canChange && !current ? 0.6 : 1
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.label
                            Accessible.onPressAction: root.choose(modelData.value)

                            // A small drawing of the monitors, the ones this layout turns on lit
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 12
                                spacing: 3

                                Repeater {
                                    model: tile.modelData.screens

                                    delegate: Rectangle {
                                        required property bool modelData

                                        width: 14
                                        height: 10
                                        radius: 2
                                        color: "transparent"
                                        border.width: 1.5
                                        border.color: tile.inkColor
                                        opacity: modelData ? 1 : 0.3
                                    }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 6
                                anchors.bottomMargin: 8
                                horizontalAlignment: Text.AlignHCenter
                                text: tile.modelData.label
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: tile.inkColor
                                font: root.settings.popupSmallFont
                            }

                            // Marks the two layouts the right click swaps between
                            Text {
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 5
                                visible: tile.inPair
                                text: root.settings.icons.swap
                                textFormat: Text.PlainText
                                color: tile.inkColor
                                opacity: 0.8
                                font.family: root.settings.popupIconFont.family
                                font.weight: root.settings.popupIconFont.weight
                                font.variableAxes: root.settings.popupIconFont.variableAxes
                                font.pixelSize: 10
                            }

                            MouseArea {
                                id: tileArea

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: DisplaysState.canChange
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.choose(tile.modelData.value)
                            }
                        }
                    }
                }

                SectionLabel {
                    visible: root.monitors.length > 1
                    text: ColorSchemes.translate("displays.monitors")
                }

                Repeater {
                    model: root.cardIds

                    delegate: Rectangle {
                        id: card

                        // The monitor's id, from cardIds
                        required property string modelData
                        // The monitor, from the latest state
                        readonly property var monitor: Logic.find(root.displayState, modelData)
                            ?? { id: modelData, name: "", active: false, hmonitor: 0 }
                        readonly property var display: Logic.displayOf(root.displayState, modelData)

                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        Layout.topMargin: 6
                        implicitHeight: cardContent.implicitHeight
                        color: "transparent"
                        opacity: monitor.active ? 1 : 0.6

                        ColumnLayout {
                            id: cardContent

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: 9

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: monitorHeading.implicitHeight + 22
                                radius: 23
                                color: card.monitor.active
                                    ? Qt.tint(root.settings.cardColor, Qt.alpha(root.theme.colors.accent, 0.20))
                                    : root.settings.cardColor

                                RowLayout {
                                    id: monitorHeading

                                    x: 12
                                    y: 11
                                    width: parent.width - 24
                                    spacing: 10

                                    Rectangle {
                                        implicitWidth: 40
                                        implicitHeight: 40
                                        radius: 14
                                        color: card.monitor.active ? root.theme.colors.accent : root.theme.colors.controlHover

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.settings.icons.monitor
                                            color: card.monitor.active ? root.theme.colors.textOnAccent : root.settings.popupSecondaryTextColor
                                            font.family: root.settings.popupIconFont.family
                                            font.weight: root.settings.popupIconFont.weight
                                            font.variableAxes: root.settings.popupIconFont.variableAxes
                                            font.pixelSize: 22
                                            Accessible.ignored: true
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: 2

                                        Text {
                                            Layout.fillWidth: true
                                            text: Logic.displayName(root.displayState, card.monitor)
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            color: root.settings.popupTextColor
                                            font: root.settings.popupNameFont
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: Logic.subtitle(root.displayState, card.monitor, ColorSchemes.translate)
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            color: root.settings.popupSecondaryTextColor
                                            font: root.settings.popupSmallFont
                                        }
                                    }

                                    Rectangle {
                                        visible: !!card.display && root.monitors.length < 3 && monitorHeading.width >= 300
                                        implicitWidth: refreshText.implicitWidth + 16
                                        implicitHeight: 28
                                        radius: height / 2
                                        color: root.settings.cardColor

                                        Text {
                                            id: refreshText

                                            anchors.centerIn: parent
                                            text: card.display ? Logic.rateLabel(card.display.rate) : ""
                                            color: root.theme.colors.accent
                                            font: root.settings.popupSmallFont
                                        }
                                    }

                                    // The last monitor on can't be turned off here.
                                    Switch {
                                        id: monitorSwitch

                                        visible: root.monitors.length >= 3
                                        checked: card.monitor.active
                                        enabled: DisplaysState.canChange && !(card.monitor.active && root.activeCount <= 1)
                                        Accessible.name: ColorSchemes.translate("displays.use").arg(card.monitor.name)
                                        onToggled: {
                                            DisplaysState.apply(Logic.customLayout(root.displayState, card.monitor.id,
                                                monitorSwitch.checked))
                                            monitorSwitch.checked = Qt.binding(() => card.monitor.active)
                                        }
                                    }
                                }
                            }

                            // The sliders come from YASB's DisplayBrightness, matched by the monitor's Windows
                            // handle, not its name. A monitor that's off, or that DDC/CI can't reach, has none
                            Repeater {
                                model: screenLevels.displays

                                delegate: ColumnLayout {
                                    id: levels

                                    required property int monitor
                                    required property string name
                                    required property int brightness
                                    required property int contrast
                                    readonly property var available: Logic.levelControls(card.monitor, monitor, brightness, contrast)

                                    Layout.fillWidth: true
                                    visible: available.brightness || available.contrast
                                    spacing: 3

                                    LevelRow {
                                        visible: levels.available.brightness
                                        first: true
                                        last: !levels.available.contrast
                                        glyph: root.settings.icons.brightness
                                        name: ColorSchemes.translate("displays.brightnessOf").arg(levels.name)
                                        label: ColorSchemes.translate("controlCenter.brightness")
                                        value: levels.brightness
                                        onMoved: value => screenLevels.setDisplayBrightness(levels.monitor, value)
                                    }

                                    LevelRow {
                                        visible: levels.available.contrast
                                        first: !levels.available.brightness
                                        last: true
                                        glyph: root.settings.icons.contrast
                                        name: ColorSchemes.translate("displays.contrastOf").arg(levels.name)
                                        label: ColorSchemes.translate("displays.contrast")
                                        value: levels.contrast
                                        onMoved: value => screenLevels.setDisplayContrast(levels.monitor, value)
                                    }
                                }
                            }

                            // Resolution, refresh rate, HDR, orientation and the main display, for a monitor that's on
                            DisplaysSection {
                                id: settingsSection

                                // From the state itself: the Repeater's modelData turns nested arrays into Qt
                                // sequences that aren't JS arrays, so the mode and rate lists would read as empty
                                readonly property var display: card.display
                                readonly property var controls: Logic.controlsFor(card.monitor)
                                readonly property bool waiting: DisplaysState.pending !== null
                                    && DisplaysState.pending.id === card.monitor.id
                                readonly property var table: Logic.modeTable(display, ColorSchemes.translate)
                                readonly property int resolutionIndex: table.findIndex(entry =>
                                    entry.width === display?.width && entry.height === display?.height)
                                readonly property var resolution: resolutionIndex >= 0 ? table[resolutionIndex] : null
                                readonly property var rates: resolution ? resolution.rates : []

                                Layout.fillWidth: true
                                visible: controls.settings && !waiting
                                enabled: DisplaysState.canChange
                                title: ColorSchemes.translate("displays.settings")
                                open: DisplaysState.openSections[card.monitor.id] === true
                                textColor: root.settings.popupTextColor
                                hoverColor: root.settings.popupHoverColor
                                restColor: root.settings.cardColor
                                accent: root.theme.colors.accent
                                contentSpacing: 3
                                font: root.settings.popupFont
                                iconFont: root.settings.popupIconFont
                                chevronClosed: root.settings.icons.chevronClosed
                                chevronOpen: root.settings.icons.chevronOpen
                                onToggled: DisplaysState.setSectionOpen(card.monitor.id, !open)

                                SettingRow {
                                    SettingName {
                                        text: ColorSchemes.translate("displays.resolution")
                                    }

                                    SettingBox {
                                        id: resolutionBox

                                        model: settingsSection.table
                                        textRole: "label"
                                        currentIndex: settingsSection.resolutionIndex
                                        Accessible.name: ColorSchemes.translate("displays.resolutionOf").arg(card.monitor.name)
                                        onActivated: index => {
                                            const entry = settingsSection.table[index]
                                            const rate = Logic.rateFor(entry, settingsSection.display.rate)
                                            if (entry.width !== settingsSection.display.width
                                                    || entry.height !== settingsSection.display.height)
                                                DisplaysState.setMode(card.monitor.id, entry.width, entry.height, rate,
                                                    Logic.modeLabel(entry.width, entry.height, rate, entry.rates, ColorSchemes.translate))
                                            // The state the helper reads back decides, not the click
                                            resolutionBox.currentIndex = Qt.binding(() => settingsSection.resolutionIndex)
                                        }
                                    }
                                }

                                SettingRow {
                                    SettingName {
                                        text: ColorSchemes.translate("displays.refreshRate")
                                    }

                                    SettingBox {
                                        id: rateBox

                                        model: settingsSection.rates.map(rate => Logic.rateLabel(rate, settingsSection.rates))
                                        currentIndex: settingsSection.rates.indexOf(settingsSection.display?.rate ?? 0)
                                        Accessible.name: ColorSchemes.translate("displays.refreshRateOf").arg(card.monitor.name)
                                        onActivated: index => {
                                            const rate = settingsSection.rates[index]
                                            const display = settingsSection.display
                                            if (rate !== display.rate)
                                                DisplaysState.setMode(card.monitor.id, display.width, display.height, rate,
                                                    Logic.modeLabel(display.width, display.height, rate, settingsSection.rates, ColorSchemes.translate))
                                            rateBox.currentIndex = Qt.binding(() =>
                                                settingsSection.rates.indexOf(settingsSection.display?.rate ?? 0))
                                        }
                                    }
                                }

                                SettingRow {
                                    visible: settingsSection.controls.hdr

                                    SettingName {
                                        Layout.fillWidth: true
                                        text: "HDR"
                                    }

                                    Switch {
                                        id: hdrSwitch

                                        implicitWidth: 46
                                        implicitHeight: 34
                                        leftPadding: 0
                                        rightPadding: 0
                                        topPadding: 0
                                        bottomPadding: 0
                                        checked: settingsSection.display?.hdrOn === true
                                        Accessible.name: ColorSchemes.translate("displays.hdrOn").arg(card.monitor.name)
                                        onToggled: {
                                            DisplaysState.setHdr(card.monitor.id, hdrSwitch.checked, card.monitor.name)
                                            hdrSwitch.checked = Qt.binding(() => settingsSection.display?.hdrOn === true)
                                        }

                                        indicator: Rectangle {
                                            implicitWidth: 46
                                            implicitHeight: 24
                                            y: (hdrSwitch.height - height) / 2
                                            radius: height / 2
                                            color: hdrSwitch.checked ? root.theme.colors.accent : root.theme.colors.backgroundSecondary
                                            border.width: hdrSwitch.visualFocus ? 2 : hdrSwitch.checked ? 0 : 1
                                            border.color: hdrSwitch.checked ? root.theme.colors.textOnAccent : root.theme.colors.textSecondary

                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: hdrSwitch.checked ? parent.width - width - 3 : 4
                                                width: hdrSwitch.checked ? 17 : 13
                                                height: width
                                                radius: width / 2
                                                color: hdrSwitch.checked ? root.theme.colors.textOnAccent : root.theme.colors.textSecondary
                                                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                            }
                                        }
                                        contentItem: Item {}
                                    }
                                }

                                SettingRow {
                                    last: true
                                    SettingName {
                                        text: ColorSchemes.translate("displays.orientation")
                                    }

                                    SettingBox {
                                        id: orientationBox

                                        readonly property var choices: Logic.orientations(ColorSchemes.translate)

                                        model: choices
                                        textRole: "label"
                                        currentIndex: choices.findIndex(choice =>
                                            choice.value === (settingsSection.display?.rotation ?? 0))
                                        Accessible.name: ColorSchemes.translate("displays.orientationOf").arg(card.monitor.name)
                                        onActivated: index => {
                                            const choice = orientationBox.choices[index]
                                            if (choice.value !== settingsSection.display.rotation)
                                                DisplaysState.setRotation(card.monitor.id, choice.value, choice.label)
                                            orientationBox.currentIndex = Qt.binding(() => orientationBox.choices.findIndex(
                                                entry => entry.value === (settingsSection.display?.rotation ?? 0)))
                                        }
                                    }
                                }

                                Button {
                                    Layout.alignment: Qt.AlignRight
                                    visible: settingsSection.controls.makeMain
                                    text: ColorSchemes.translate("displays.makeMain")
                                    font: root.settings.popupFont
                                    onClicked: DisplaysState.makeMain(card.monitor.id, card.monitor.name)
                                }
                            }

                            // In place of the section while this monitor's change waits: Keep, or Revert counting down
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: 6
                                visible: settingsSection.waiting
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("displays.keepPrompt")
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    color: root.settings.popupTextColor
                                    font: root.settings.popupNameFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: DisplaysState.pending?.label ?? ""
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupSmallFont
                                }

                                RowLayout {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 8

                                    Button {
                                        text: ColorSchemes.translate("displays.keep")
                                        highlighted: true
                                        font: root.settings.popupFont
                                        onClicked: DisplaysState.keep()
                                    }

                                    Button {
                                        text: ColorSchemes.translate("displays.revert").arg(DisplaysState.countdown.seconds)
                                        font: root.settings.popupFont
                                        onClicked: DisplaysState.revert()
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    implicitHeight: 12
                }
            }
        }
    }

}
