import QtQuick
import QtQuick.Templates as T
import "../BrutKit"

// A menu entry: the one under the pointer is raised in yellow
T.MenuItem {
    id: item

    required property Look look
    property string glyph
    property int glyphSize: 14
    readonly property color textColor: highlighted ? look.onFill : look.text

    implicitWidth: 200
    implicitHeight: 34
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4

    background: Item {
        Rectangle {
            x: 2
            y: 2
            width: parent.width - 2
            height: parent.height - 2
            radius: 8
            visible: item.highlighted
            color: item.look.ink
        }

        Rectangle {
            width: parent.width - 2
            height: parent.height - 2
            radius: 8
            color: item.highlighted ? item.look.yellow : "transparent"
            border.width: item.highlighted ? 2 : 0
            border.color: item.look.ink
        }
    }

    contentItem: Item {
        Text {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            text: item.checkable ? (item.checked ? "\ue73e" : "") : item.glyph
            font.family: item.look.iconFont.family
            font.pixelSize: item.glyphSize
            color: item.textColor
        }

        Text {
            x: 36
            width: parent.width - x - (item.subMenu ? 30 : 8)
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: item.text
            textFormat: Text.PlainText
            font: item.look.strongFont
            color: item.textColor
        }
    }

    arrow: Text {
        x: item.width - width - 12
        y: (item.height - height) / 2
        visible: item.subMenu !== null
        text: "\ue76c"
        font.family: item.look.iconFont.family
        font.pixelSize: 11
        color: item.textColor
    }
}
