pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components"
import "../../themes/ColorSchemes"

ItemDelegate {
    id: task

    required property Item controller
    required property QtObject metrics
    required property QtObject menu
    required property Component editor

    component TaskFooter: Text {
        id: taskFooter

        required property real created

        text: ColorSchemes.translate("tasks.created").arg(task.controller.createdLabel(taskFooter.created))
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: task.controller.settings.popupSecondaryTextColor
        font: task.controller.settings.smallFont
    }

    component TaskPinBadge: MetadataBadge {
        glyph: "\uf10d"
        Accessible.name: ColorSchemes.translate("common.pinned")
        label: task.gridCard ? Accessible.name : ""
        foreground: task.controller.settings.accentColor
        labelFont: task.controller.settings.smallFont
        iconFont: task.controller.theme.popup.iconFont
        tinted: task.gridCard
    }

    required property string uid
    required property int index
    required text
    required property string due
    required property int priority
    required property string group
    required property real created
    required property bool pinned
    readonly property bool done: group === "done"
    readonly property bool highlightedPin: pinned && !done
    readonly property bool active: hovered || (task.controller.taskOptionsVisible && task.menu.uid === uid)
    readonly property bool showDate: due !== "" && (highlightedPin || group !== "today")
    readonly property bool gridCard: !!GridView.view
    readonly property bool editingInline: !gridCard && task.controller.editingUid === uid
    readonly property bool expanded: !gridCard && task.controller.expandedUids.includes(uid)
    readonly property bool hasPriority: !done && priority > 0
    readonly property color priorityColor: priority === 2 ? task.controller.settings.highColor : task.controller.settings.lowColor
    readonly property color priorityInk: task.controller.settings.lightSurface
        ? Qt.tint(priorityColor, Qt.alpha(task.controller.settings.popupTextColor, 0.70)) : priorityColor
    readonly property color rowTone: hasPriority ? priorityColor
        : group === "overdue" ? task.controller.settings.overdueColor : task.controller.settings.accentColor
    readonly property real toneStrength: editingInline && !done ? 0.24
        : (done ? 0.06 : hasPriority ? 0.17 : 0.10) + (active ? 0.06 : 0)
    readonly property string priorityLabel: priority === 2 ? ColorSchemes.translate("tasks.highPriority") : ColorSchemes.translate("tasks.lowPriority")
    readonly property string priorityBadge: ColorSchemes.translate(priority === 2 ? "tasks.highPriorityShort" : "tasks.lowPriorityShort")
    property bool sliding: false

    function toggleExpanded() {
        sliding = true
        task.controller.toggleExpanded(uid)
    }

    width: gridCard ? GridView.view.cellWidth : (ListView.view?.width ?? 0)
    height: gridCard ? GridView.view.cellHeight : implicitHeight
    implicitHeight: Math.max(task.metrics.listRowHeight,
        (editingInline ? inlineLoader.implicitHeight : implicitContentHeight) + topPadding + bottomPadding)
    leftInset: 0
    rightInset: gridCard ? task.metrics.gap : task.metrics.scrollGutter + task.metrics.gap
    topInset: gridCard ? 3 : 2
    bottomInset: topInset
    leftPadding: task.metrics.cardPadding
    rightPadding: rightInset + (gridCard || editingInline ? task.metrics.cardPadding : 6)
    topPadding: gridCard ? task.metrics.cardPadding : 7
    bottomPadding: gridCard ? 78 : 7
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    clip: true
    Accessible.description: hasPriority ? priorityLabel : ""
    onClicked: { if (!gridCard && !editingInline) toggleExpanded() }
    onDoubleClicked: task.controller.openEditor(uid)

    Behavior on implicitHeight {
        enabled: task.sliding

        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
            onRunningChanged: {
                if (!running)
                    task.sliding = false
            }
        }
    }

    background: Rectangle {
        radius: task.metrics.cardRadius
        color: Qt.tint(task.controller.settings.popupColor, Qt.alpha(task.rowTone, task.toneStrength))
        Behavior on color { ColorAnimation { duration: 130 } }

        TaskPinBadge {
            visible: task.gridCard && task.highlightedPin
            anchors.left: parent.left
            anchors.leftMargin: task.metrics.cardPadding
            anchors.bottom: gridFacts.top
            anchors.bottomMargin: 3
            height: 20
        }

        MetadataBadge {
            visible: task.gridCard && task.hasPriority
            anchors.right: parent.right
            anchors.rightMargin: task.metrics.cardPadding
            anchors.bottom: gridFacts.top
            anchors.bottomMargin: 3
            width: task.controller.settings.priorityChipWidth
            height: task.controller.settings.priorityChipHeight
            glyph: ""
            label: task.priorityBadge
            foreground: task.priorityInk
            tone: task.priorityColor
            labelFont: task.controller.settings.smallFont
            iconFont: task.controller.theme.popup.iconFont
            tinted: true
        }

        RowLayout {
            id: gridFacts
            visible: task.gridCard
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: gridFooter.top
            anchors.leftMargin: task.metrics.cardPadding
            anchors.rightMargin: task.metrics.cardPadding
            anchors.bottomMargin: 4
            height: 24
            spacing: task.metrics.gap

            Item { Layout.fillWidth: true }

            MetadataBadge {
                visible: task.due !== ""
                Layout.preferredWidth: task.controller.settings.dateWidth - 16
                glyph: "\ue935"
                label: visible ? task.controller.dueLabel(task.due) : ""
                foreground: task.group === "overdue" ? task.controller.settings.overdueInk
                    : task.group === "today" ? task.controller.settings.todayColor : task.controller.settings.popupSecondaryTextColor
                labelFont: task.controller.settings.smallFont
                iconFont: task.controller.theme.popup.iconFont
            }
        }

        TaskFooter {
            id: gridFooter
            visible: task.gridCard
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: task.metrics.cardPadding
            anchors.rightMargin: task.metrics.cardPadding
            anchors.bottomMargin: 5
            height: 18
            verticalAlignment: Text.AlignVCenter
            created: task.created
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: task.controller.openMenu(task.uid, task, point.position.x + 4, point.position.y + 4, point.position.y - 4)
    }

    Loader {
        id: inlineLoader
        x: task.leftPadding
        y: task.topPadding
        width: task.availableWidth
        active: task.editingInline
        sourceComponent: task.editor
        onLoaded: Qt.callLater(() => {
            if (task.editingInline)
                task.ListView.view?.positionViewAtIndex(task.index, ListView.Contain)
        })
    }

    contentItem: RowLayout {
        visible: !task.editingInline
        spacing: 8

        // Sized to its box; the task's name is a Text of its own, so a click on it doesn't complete the task
        CheckBox {
            id: doneToggle

            Layout.alignment: Qt.AlignTop
            Layout.topMargin: task.gridCard ? 0 : 1
            leftPadding: 0
            rightPadding: 0
            topPadding: 0
            bottomPadding: 0
            implicitWidth: implicitIndicatorWidth
            implicitHeight: implicitIndicatorHeight
            checked: task.done
            Accessible.name: task.text
            onToggled: TodoStore.setDone(task.uid, checked)
            indicator: Rectangle {
                implicitWidth: 18
                implicitHeight: implicitWidth
                radius: 5
                color: task.done ? task.controller.settings.successColor : "transparent"
                border.width: 1.5
                border.color: doneToggle.visualFocus ? task.controller.settings.accentColor
                    : task.done ? task.controller.settings.successColor : task.controller.settings.popupSecondaryTextColor

                Text {
                    anchors.centerIn: parent
                    visible: task.done
                    text: "\ue668"
                    font.family: task.controller.theme.popup.iconFont.family
                    color: task.controller.settings.onAccentColor
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
            }
        }

        // Cards have a bounded title; list entries can expand in place.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignTop
            spacing: 1

            RowLayout {
                spacing: 5

                Text {
                    id: taskName

                    Layout.fillWidth: true
                    Layout.minimumHeight: 20
                    text: task.expanded || task.gridCard ? task.text : task.controller.singleLine(task.text)
                    textFormat: Text.PlainText
                    wrapMode: task.expanded || task.gridCard ? Text.Wrap : Text.NoWrap
                    maximumLineCount: task.gridCard ? 2 : 2147483647
                    elide: task.expanded ? Text.ElideNone : Text.ElideRight
                    verticalAlignment: task.gridCard ? Text.AlignTop : Text.AlignVCenter
                    color: task.done ? task.controller.settings.popupSecondaryTextColor : task.controller.settings.popupTextColor
                    font.family: task.controller.settings.popupFont.family
                    font.pixelSize: task.controller.settings.popupFont.pixelSize
                    font.weight: task.done ? Font.Normal : Font.DemiBold
                    font.strikeout: task.done
                }

                // Shown on tasks too long for one line
                ToolButton {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                    visible: !task.gridCard && taskName.truncated && !task.expanded
                    leftPadding: 4
                    rightPadding: 4
                    topPadding: 4
                    bottomPadding: 4
                    text: task.controller.settings.icons.expand
                    font.family: task.controller.settings.popupIconFont.family
                    font.weight: task.controller.settings.popupIconFont.weight
                    font.variableAxes: task.controller.settings.popupIconFont.variableAxes
                    font.pixelSize: 10
                    palette.buttonText: task.controller.settings.popupSecondaryTextColor
                    Accessible.name: ColorSchemes.translate("tasks.showMore")
                    onClicked: task.toggleExpanded()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                // The metadata row can extend under the menu button.
                Layout.rightMargin: -moreButton.width
                visible: !task.gridCard && (task.highlightedPin || task.hasPriority || task.showDate)
                spacing: 5

                TaskPinBadge {
                    visible: task.highlightedPin
                    Layout.preferredHeight: 20
                }

                MetadataBadge {
                    Layout.preferredWidth: task.controller.settings.priorityChipWidth
                    Layout.preferredHeight: task.controller.settings.priorityChipHeight
                    visible: task.hasPriority
                    glyph: ""
                    label: task.priorityBadge
                    foreground: task.priorityInk
                    tone: task.priorityColor
                    labelFont: task.controller.settings.smallFont
                    iconFont: task.controller.theme.popup.iconFont
                    tinted: true
                }

                Item { Layout.fillWidth: true }

                Item {
                    Layout.preferredWidth: task.controller.settings.dateWidth - 16
                    Layout.preferredHeight: 20
                    visible: task.showDate

                    MetadataBadge {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width)
                        glyph: "\ue935"
                        label: task.showDate ? task.controller.dueLabel(task.due) : ""
                        foreground: task.group === "overdue" ? task.controller.settings.overdueInk : task.controller.settings.popupSecondaryTextColor
                        labelFont: task.controller.settings.smallFont
                        iconFont: task.controller.theme.popup.iconFont
                    }
                }
            }

            RowLayout {
                visible: task.expanded
                spacing: 8

                TaskFooter {
                    Layout.fillWidth: true
                    created: task.created
                }

                ToolButton {
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                    leftPadding: 4
                    rightPadding: 4
                    topPadding: 4
                    bottomPadding: 4
                    text: task.controller.settings.icons.collapse
                    font.family: task.controller.settings.popupIconFont.family
                    font.weight: task.controller.settings.popupIconFont.weight
                    font.variableAxes: task.controller.settings.popupIconFont.variableAxes
                    font.pixelSize: 10
                    palette.buttonText: task.controller.settings.popupSecondaryTextColor
                    Accessible.name: ColorSchemes.translate("tasks.showLess")
                    onClicked: task.toggleExpanded()
                }
            }
        }

        ToolButton {
            id: moreButton

            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: task.gridCard ? 24 : 28
            Layout.preferredHeight: task.gridCard ? 24 : 22
            leftPadding: 0
            rightPadding: 0
            topPadding: 0
            bottomPadding: 0
            text: task.controller.settings.icons.more
            font.family: task.controller.theme.popup.iconFont.family
            font.pixelSize: 16
            palette.buttonText: task.controller.settings.popupSecondaryTextColor
            Accessible.name: ColorSchemes.translate("tasks.taskMenu")
            onClicked: task.controller.openMenu(task.uid, moreButton, moreButton.width - task.menu.implicitWidth,
                moreButton.height + 4, -4)
        }
    }
}
