import QtQuick
import QtQuick.Controls
import QtQml.Models

QtObject {
    component Glyph: Text {
        id: glyph

        required property var agenda
        readonly property var settings: agenda.settings

        property int size: 14

        textFormat: Text.PlainText
        color: glyph.settings.popupSecondaryTextColor
        font.family: glyph.settings.popupIconFont.family
        font.weight: glyph.settings.popupIconFont.weight
        font.variableAxes: glyph.settings.popupIconFont.variableAxes
        font.pixelSize: size
    }

    component BodyText: Text {
        id: label

        required property var agenda
        readonly property var settings: agenda.settings

        textFormat: Text.PlainText
        color: label.settings.popupTextColor
        font: label.settings.popupFont
        elide: Text.ElideRight
    }

    component SmallText: Text {
        id: label

        required property var agenda
        readonly property var settings: agenda.settings

        textFormat: Text.PlainText
        color: label.settings.popupTertiaryTextColor
        font: label.settings.smallFont
        elide: Text.ElideRight
    }

    component Divider: Rectangle {
        id: line

        required property var agenda
        readonly property var settings: agenda.settings

        height: 1
        color: line.settings.popupDividerColor
    }

    component Toggle: Switch {
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
    }

    component IconButton: AbstractButton {
        id: iconButton

        required property var agenda
        readonly property var settings: agenda.settings

        property string glyph
        property int glyphSize: 14
        property color glyphColor: iconButton.settings.popupTextColor
        property string tip

        implicitWidth: glyphSize + 12
        implicitHeight: glyphSize + 12
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        opacity: enabled ? 1 : 0.4
        ToolTip.visible: hovered && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip

        background: Rectangle {
            radius: 4
            color: iconButton.down ? iconButton.settings.popupPressedColor
                : iconButton.hovered || iconButton.visualFocus ? iconButton.settings.popupHoverColor
                : iconButton.checked ? iconButton.settings.popupSelectedColor : "transparent"
        }

        contentItem: Glyph {
            agenda: iconButton.agenda
            text: iconButton.glyph
            size: iconButton.glyphSize
            color: iconButton.glyphColor
            opacity: iconButton.hovered || iconButton.checked || iconButton.visualFocus ? 1 : 0.6
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component Pill: AbstractButton {
        id: pill

        required property var agenda
        readonly property var settings: agenda.settings

        property string glyph
        property bool active
        property bool strong

        implicitWidth: pillRow.implicitWidth + leftPadding + rightPadding
        implicitHeight: 28
        leftPadding: glyph !== "" ? 9 : 12
        rightPadding: 12
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        font: pill.settings.popupFont
        opacity: enabled ? 1 : 0.45

        background: Rectangle {
            radius: 4
            color: pill.strong ? (pill.down ? Qt.darker(pill.settings.accentColor, 1.15)
                    : pill.hovered ? Qt.lighter(pill.settings.accentColor, 1.1) : pill.settings.accentColor)
                : pill.active ? Qt.alpha(pill.settings.accentColor, 0.22)
                : pill.down ? pill.settings.chipPressedColor
                : pill.hovered ? pill.settings.chipHoverColor : pill.settings.chipColor
            border.color: pill.strong ? "transparent"
                : pill.active ? pill.settings.accentColor : pill.settings.chipBorderColor

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        contentItem: Item {
            implicitWidth: pillRow.implicitWidth
            implicitHeight: pillRow.implicitHeight

            Row {
                id: pillRow

                anchors.centerIn: parent
                spacing: 6

                Glyph {
                    agenda: pill.agenda
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.glyph !== ""
                    text: pill.glyph
                    size: 12
                    color: pill.strong ? pill.settings.accentTextColor
                        : pill.active ? pill.settings.accentColor : pill.settings.popupSecondaryTextColor
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: pill.text
                    textFormat: Text.PlainText
                    color: pill.strong ? pill.settings.accentTextColor : pill.settings.popupTextColor
                    font: pill.strong ? pill.settings.strongFont : pill.font
                }
            }
        }
    }

    component ValueButton: AbstractButton {
        id: valueButton

        required property var agenda
        readonly property var settings: agenda.settings

        implicitWidth: valueRow.implicitWidth + 18
        implicitHeight: 28
        hoverEnabled: true
        focusPolicy: Qt.TabFocus

        background: Rectangle {
            radius: 4
            color: valueButton.down ? valueButton.settings.popupPressedColor
                : valueButton.hovered || valueButton.visualFocus ? valueButton.settings.popupHoverColor : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        contentItem: Item {
            Row {
                id: valueRow

                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 6
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: valueButton.text
                    textFormat: Text.PlainText
                    color: valueButton.settings.popupSecondaryTextColor
                    font: valueButton.settings.popupFont
                }

                Glyph {
                    agenda: valueButton.agenda
                    anchors.verticalCenter: parent.verticalCenter
                    text: valueButton.settings.icons.expand
                    size: 9
                    color: valueButton.settings.popupTertiaryTextColor
                }
            }
        }
    }

    component TextBox: TextField {
        id: field

        required property var agenda
        readonly property var settings: agenda.settings

        ContextMenu.menu: null
        implicitHeight: 32
        leftPadding: 11
        rightPadding: 11
        topPadding: 0
        bottomPadding: 0
        verticalAlignment: TextInput.AlignVCenter
        color: field.settings.popupTextColor
        placeholderTextColor: field.settings.popupTertiaryTextColor
        selectionColor: Qt.alpha(field.settings.accentColor, 0.45)
        selectedTextColor: field.settings.popupTextColor
        font: field.settings.popupFont
        Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && field.agenda.view !== "agenda"
        Keys.onEscapePressed: event => {
            field.agenda.view = "agenda"
            event.accepted = true
        }

        // The control sizes its background, so the frame is drawn inside an Item
        background: Item {
            Rectangle {
                anchors.fill: parent
                radius: 4
                color: field.activeFocus ? field.settings.popupColor
                    : field.hovered ? field.settings.chipHoverColor : field.settings.chipColor
                border.color: field.settings.chipBorderColor
            }

            Item {
                anchors.bottom: parent.bottom
                width: parent.width
                height: field.activeFocus ? 2 : 1
                clip: true

                Rectangle {
                    y: parent.height - field.height
                    width: parent.width
                    height: field.height
                    radius: 4
                    color: field.activeFocus ? field.settings.accentColor
                        : Qt.alpha(field.settings.popupSecondaryTextColor, 0.6)
                }
            }
        }

        TapHandler {
            acceptedButtons: Qt.RightButton
            onPressedChanged: {
                if (pressed === (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press))
                    field.agenda.openFieldMenu(field, point.position)
            }
        }
    }

    component PaneHeader: Item {
        id: header

        required property var agenda
        readonly property var settings: agenda.settings

        property string title
        property bool showBack: true
        default property alias buttons: headerButtons.data

        width: parent.width
        height: 53

        Rectangle {
            anchors.fill: parent
            topLeftRadius: header.agenda.agendaLeft ? header.settings.popupRadius - 1 : 0
            topRightRadius: header.agenda.agendaLeft ? 0 : header.settings.popupRadius - 1
            color: header.settings.popupSecondaryBackgroundColor
        }

        IconButton {
            agenda: header.agenda
            x: 10
            y: 13
            visible: header.showBack
            glyph: header.settings.icons.back
            tip: qsTr("Back")
            Accessible.name: qsTr("Back")
            onClicked: header.agenda.view = "agenda"
        }

        Text {
            x: header.showBack ? 44 : 20
            y: 13
            width: headerButtons.x - x - 8
            height: 26
            verticalAlignment: Text.AlignVCenter
            text: header.title
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: header.settings.popupTextColor
            font: header.settings.popupTitleFont
        }

        Row {
            id: headerButtons

            anchors.right: parent.right
            anchors.rightMargin: 10
            y: 13
            spacing: 2
        }

        Divider {
            agenda: header.agenda
            anchors.bottom: parent.bottom
            width: parent.width
        }
    }

    component PaneFooter: Rectangle {
        id: footer

        required property var agenda
        readonly property var settings: agenda.settings

        default property alias items: footerItems.data

        width: parent.width
        height: 40
        bottomLeftRadius: footer.agenda.agendaLeft ? footer.settings.popupRadius - 1 : 0
        bottomRightRadius: footer.agenda.agendaLeft ? 0 : footer.settings.popupRadius - 1
        color: footer.settings.popupSecondaryBackgroundColor

        Divider {
            agenda: footer.agenda
            width: parent.width
        }

        Item {
            id: footerItems

            anchors.fill: parent
        }
    }

    component PanePage: Item {
        id: page

        required property var agenda
        readonly property var settings: agenda.settings

        property string name
        readonly property bool shown: page.agenda.view === name

        width: parent.width
        height: parent.height
        visible: opacity > 0
        enabled: shown
        Component.onCompleted: opacity = shown ? 1 : 0
        onShownChanged: {
            if (!page.Window.window?.visible) {
                enter.stop()
                leave.stop()
                x = 0
                opacity = shown ? 1 : 0
            } else if (shown) {
                leave.stop()
                enter.restart()
            } else {
                enter.stop()
                leave.restart()
            }
        }

        SequentialAnimation {
            id: enter

            PropertyAction { target: page; property: "x"; value: page.name === "agenda" ? -24 : 24 }
            PauseAnimation { duration: page.settings.animationDuration * 0.4 }
            ParallelAnimation {
                NumberAnimation { target: page; property: "x"; to: 0; duration: page.settings.animationDuration; easing.type: Easing.OutCubic }
                NumberAnimation { target: page; property: "opacity"; to: 1; duration: page.settings.animationDuration; easing.type: Easing.OutCubic }
            }
        }

        NumberAnimation {
            id: leave

            target: page
            property: "opacity"
            to: 0
            duration: page.settings.animationDuration * 0.4
            easing.type: Easing.InCubic
        }
    }

    component PopupMenu: Menu {
        id: menu

        required property var agenda
        readonly property var settings: agenda.settings

        popupType: Popup.Item
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: menu.settings.menuOpenDuration; easing.type: Easing.OutCubic }
        }
        topInset: 0
        leftInset: 0
        rightInset: 0
        bottomInset: 0
        font: menu.settings.menuFont
        palette.active.text: menu.settings.menuTextColor
        palette.inactive.text: menu.settings.menuTextColor

        background: Rectangle {
            implicitWidth: menu.settings.menuWidth
            radius: menu.settings.menuRadius
            color: menu.settings.menuColor
            border.color: menu.settings.menuBorderColor
        }
    }

    component ChoiceMenu: PopupMenu {
        id: choiceMenu

        property var options
        property var value
        signal picked(var choice)

        Instantiator {
            model: choiceMenu.options

            delegate: MenuItem {
                required property var modelData

                text: modelData.text
                checkable: true
                checked: choiceMenu.value === modelData.value
                onTriggered: {
                    choiceMenu.picked(modelData.value)
                    checked = Qt.binding(() => choiceMenu.value === modelData.value)
                }
            }

            onObjectAdded: (index, object) => choiceMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => choiceMenu.removeItem(object)
        }
    }
}
