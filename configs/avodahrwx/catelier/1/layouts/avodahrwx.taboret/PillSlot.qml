pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar

// One of Taboret's pills: the widgets config.yaml lists under `name`, on a rounded background. Its color and sizes
// come from the Purrlescence theme when the bar uses it, otherwise from YASB's theme and these defaults. When none of
// its widgets show, the pill is 0 wide and draws nothing. A widget whose root has `hoverHighlight: true`, such as one
// that opens a popup when clicked, gets a highlight behind it while the pointer is over it.
Item {
    id: pill

    required property string name
    required property BarBase bar
    // A pill holding a single icon, such as the launcher or the power button, gets more room at its ends
    property bool iconOnly: false
    // The most room the pill may take; its widgets are cut off past it
    property real maxWidth: Number.POSITIVE_INFINITY

    readonly property var purr: bar.theme["purrlescence"] ?? null // qmllint disable missing-property
    readonly property int ends: iconOnly ? (purr?.iconPillPadding ?? 10) : (purr?.pillPadding ?? 6)
    readonly property bool shown: slot.contentLength > 0
    // The hover highlight: as far past the widget on each side as a tray icon's, and as tall as a tray icon's box
    readonly property int hoverPadding: 4
    readonly property int hoverHeight: bar.theme.bar.iconFont.pixelSize + 2 * hoverPadding
    // The loaders that have their highlight already
    property var highlighted: []

    // YASB keeps a hidden widget's place and the space beside it. Widgets that hide say so with `shown`, which doesn't
    // depend on visibility, so their Loader can be hidden from it without hiding them for good.
    function leaveOutHiddenWidgets() {
        const children = slot.content.children
        for (let i = 0; i < children.length; i++) {
            const loader = children[i] as Loader
            if (!loader)
                continue
            loader.visible = Qt.binding(() => loader.status === Loader.Ready && loader.item !== null
                && loader.item.shown !== false)
            if (highlighted.indexOf(loader) < 0) {
                // The handler goes on the loader, so the pointer over any part of the widget counts
                const hover = hoverComponent.createObject(loader)
                highlightComponent.createObject(loader, { target: loader, hover: hover })
                highlighted = highlighted.concat([loader])
            }
        }
    }

    width: shown ? Math.min(slot.contentLength + 2 * ends, maxWidth) : 0
    height: parent ? parent.height : 0
    clip: true

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: pill.purr?.pillInset ?? 4
        anchors.bottomMargin: pill.purr?.pillInset ?? 4
        visible: pill.shown
        radius: Math.min(pill.purr?.pillRadius ?? 6, height / 2)
        color: pill.purr?.pill ?? pill.bar.theme.colors.card
    }

    WidgetSlot {
        id: slot

        name: pill.name
        bar: pill.bar
        x: pill.ends
        // A pill cut short by maxWidth cuts its widgets off one end padding before its edge
        width: Math.max(0, pill.width - 2 * pill.ends)
        height: pill.height
        // Only a pill cut short clips its widgets, so the hover highlight can reach past the first and last widget
        clip: pill.width < slot.contentLength + 2 * pill.ends
        spacing: pill.purr?.widgetSpacing ?? 12
    }

    // Its margin matches the highlight, so the highlight shows as soon as the pointer is over it
    Component {
        id: hoverComponent

        HoverHandler {
            margin: pill.hoverPadding
        }
    }

    // Behind the widget, in the theme's hover color, with the corners of the theme's smaller items
    Component {
        id: highlightComponent

        Rectangle {
            required property Loader target
            required property HoverHandler hover
            readonly property bool wanted: target.item?.hoverHighlight === true // qmllint disable missing-property

            z: -1
            visible: wanted && opacity > 0
            anchors.centerIn: parent
            width: target.width + 2 * pill.hoverPadding
            height: Math.min(target.height, pill.hoverHeight)
            radius: pill.purr?.itemRadius ?? 4
            color: pill.bar.theme.colors.hover
            opacity: wanted && hover.hovered ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }
    }

    Connections {
        target: slot.content
        function onChildrenChanged() { pill.leaveOutHiddenWidgets() }
    }

    Component.onCompleted: leaveOutHiddenWidgets()
}
