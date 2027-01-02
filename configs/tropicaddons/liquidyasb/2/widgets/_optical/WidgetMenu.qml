pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Yasb.Bar
import "LiquidStrings.js" as Strings

Item {
    id: root
    required property BarBase bar
    readonly property bool reducedMotion: bar.reducedMotion
    property Item target: root
    property string widget
    property var actions: []
    property var chosen: null
    readonly property bool visibleMenu: popup.visible
    property alias panelWindow: popup

    function openAt(item, name, options) {
        if (popup.visible) popup.hide()
        target = item
        widget = name
        actions = options
        popup.toggle()
        const first = choices.itemAt(0) ?? removeButton
        first.forceActiveFocus(Qt.PopupFocusReason)
    }
    Component.onDestruction: popup.hide()

    component Entry: GlassAction {
        id: entry
        property string glyph
        property var runChoice
        quiet: true
        opticalCornerRadius: 11
        systemReducedMotion: root.reducedMotion
        Layout.fillWidth: true
        implicitHeight: 35
        Accessible.role: Accessible.MenuItem
        Accessible.name: text
        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
        Keys.onReturnPressed: click()
        Keys.onEnterPressed: click()
        contentItem: RowLayout {
            spacing: 9
            Symbol { text: entry.glyph; size: 18; Layout.preferredWidth: 22; color: root.bar.theme.colors.text }
            PanelText { theme: root.bar.theme; text: entry.text; Layout.fillWidth: true; elide: Text.ElideRight }
        }
        onClicked: { root.chosen = runChoice; popup.close() }
    }
    GlassPanel {
        id: popup
        owner: root
        stand: root.target
        title: Strings.tr("Bar menu")
        width: 254
        margin: 6
        onVisibleChanged: if (!visible && root.chosen) {
            const execute = root.chosen
            root.chosen = null
            Qt.callLater(execute)
        }
        ColumnLayout {
            id: column
            Layout.fillWidth: true
            spacing: 1
            Repeater {
                id: choices
                model: root.actions
                Entry {
                    required property var modelData
                    glyph: modelData[0]
                    text: modelData[1]
                    runChoice: modelData[2]
                }
            }
            Rectangle {
                visible: root.actions.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.topMargin: 3
                Layout.bottomMargin: 3
                implicitHeight: 1
                color: root.bar.theme.colors.divider
            }
            Entry {
                id: removeButton
                glyph: "\ue15b"
                text: Strings.tr("Remove from bar")
                runChoice: () => root.bar.hideWidget(root.widget)
            }
        }
    }
}
