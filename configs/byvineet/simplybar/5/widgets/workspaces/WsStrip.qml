pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../bus"

// The workspace chips, identical for Komorebi and GlazeWM. Each backend hands in
// plain entries: { key, name, label, current, focused, populated, windowCount, icons }.
Item {
    id: strip

    required property BarBase bar
    property var entries: []
    property bool online: false
    property bool paused: false
    property string offlineText: ""

    // Buttons added after the chips (layout, tiling direction, binding mode)
    default property alias extras: row.data

    signal activate(var key)
    // -1 previous, +1 next
    signal step(int direction)

    readonly property var prefs: ControlBus.prefs
    readonly property var colors: bar.theme.colors
    property Item activeChip: null
    property int pendingHwnd: 0

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    // Clicking a window icon: show its workspace, then focus that window
    function focusWindow(key: var, hwnd: int): void {
        if (paused)
            return
        activate(key)
        pendingHwnd = hwnd
        focuser.active = true
        focusDelay.restart()
    }

    // Created on first use, so the bar runs no window tracker until it is needed
    Loader {
        id: focuser
        active: false
        sourceComponent: Component { Item { property TaskbarApps apps: TaskbarApps {} } }
    }

    Timer {
        id: focusDelay
        interval: 180
        onTriggered: focuser.item?.apps.focus(strip.pendingHwnd)
    }

    function describe(entry: var): string {
        const titles = (entry.icons ?? []).map(i => String(i.title || "").trim()).filter(t => t !== "")
        if (titles.length > 0)
            return titles.slice(0, 5).map(t => t.length > 44 ? t.slice(0, 43) + "…" : t).join("\n")
        if (entry.windowCount > 0)
            return entry.windowCount === 1 ? qsTr("1 window") : qsTr("%1 windows").arg(entry.windowCount)
        return qsTr("Empty")
    }

    SbSlidingHighlight {
        visible: strip.online && (strip.activeChip?.current ?? false)
        x: row.x + (strip.activeChip?.x ?? 0)
        y: row.y + (strip.activeChip?.y ?? 0)
        width: strip.activeChip?.width ?? 0
        height: strip.activeChip?.height ?? 0
        accent: strip.colors.accent
        // Quieter when the keyboard focus is on another monitor
        opacity: (strip.activeChip?.entry.focused ?? true) ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration } }
    }

    GridLayout {
        id: row
        anchors.centerIn: parent
        flow: strip.bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        columnSpacing: 3
        rowSpacing: 3

        Label {
            visible: !strip.online
            text: strip.offlineText
            font: strip.bar.theme.bar.font
            color: strip.colors.textSecondary
        }

        Repeater {
            model: strip.online ? strip.entries.length : 0

            delegate: WsChip {
                id: button

                required property int index
                readonly property var entry: strip.entries[index]
                    ?? ({ key: "", name: "", label: "", current: false, focused: false, populated: false, windowCount: 0, icons: [] })
                readonly property bool current: entry.current

                bar: strip.bar
                Layout.alignment: Qt.AlignCenter
                visible: !strip.prefs.ksHideEmpty || current || entry.populated
                opacity: strip.paused ? 0.4 : current || entry.populated ? 1 : 0.5
                Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration } }
                Accessible.name: entry.name
                onClicked: if (!strip.paused) strip.activate(entry.key)
                onCurrentChanged: if (current) strip.activeChip = button
                Component.onCompleted: if (current) strip.activeChip = button
                Component.onDestruction: if (strip.activeChip === button) strip.activeChip = null

                SbToolTip {
                    theme: strip.bar.theme
                    title: button.entry.name
                    detail: strip.paused ? qsTr("Komorebi is paused") : strip.describe(button.entry)
                    visible: button.hovered && !button.pressed
                }

                contentItem: Item {
                    implicitWidth: parts.implicitWidth
                    implicitHeight: parts.implicitHeight

                    GridLayout {
                        id: parts
                        anchors.centerIn: parent
                        flow: strip.bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                        columnSpacing: 4

                        Rectangle {
                            visible: strip.prefs.ksLabel === "dot"
                            Layout.alignment: Qt.AlignCenter
                            implicitWidth: button.current ? 14 : 7
                            implicitHeight: 7
                            radius: 4
                            color: button.current ? strip.colors.accent : strip.colors.textSecondary
                            Behavior on implicitWidth { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }
                        }
                        Label {
                            visible: strip.prefs.ksLabel !== "dot"
                            Layout.alignment: Qt.AlignCenter
                            text: button.entry.label
                            font: strip.bar.theme.bar.font
                            textFormat: Text.PlainText
                            color: button.current ? strip.colors.text : strip.colors.textSecondary
                        }
                        Repeater {
                            model: strip.bar.vertical || !strip.prefs.ksIcons ? [] : (button.entry.icons ?? [])
                            delegate: Image {
                                id: appIcon
                                required property var modelData
                                Layout.preferredWidth: strip.prefs.ksIconSize
                                Layout.preferredHeight: strip.prefs.ksIconSize
                                sourceSize: Qt.size(strip.prefs.ksIconSize * 2, strip.prefs.ksIconSize * 2)
                                source: modelData.source

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: strip.focusWindow(button.entry.key, appIcon.modelData.hwnd)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        enabled: strip.prefs.ksScroll && strip.online && !strip.paused
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real travelled: 0
        onWheel: event => {
            travelled += event.angleDelta.y
            if (Math.abs(travelled) < 120)
                return
            // Wheel down goes to the next workspace unless reversed
            const direction = (travelled < 0) !== strip.prefs.ksReverse ? 1 : -1
            travelled = 0
            strip.step(direction)
        }
    }
}
