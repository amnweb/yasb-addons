import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Bar
import "../themes" as Themes
import "../themes/ColorSchemes"

ToolTip {
    id: tip

    required property BarBase bar
    required property Item anchorItem
    property bool hoverRequested: false
    property string detail: ""
    property string badgeGlyph: ""
    property bool tonalDetail: badgeGlyph !== ""
    property color badgeTone: bar.theme.colors.accent
    property url iconSource: ""
    property Component extraContent: null
    property bool wrapTitle: false
    property bool insidePopup: false
    property int maximumWidth: 320
    readonly property int gap: 6
    readonly property bool hasTonalDetail: tonalDetail && detail !== ""

    parent: insidePopup ? anchorItem : bar
    visible: ColorSchemes.options.barTooltips && hoverRequested
    popupType: Popup.Window
    delay: 400
    horizontalPadding: 9
    verticalPadding: 6
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0
    width: Math.min(Math.ceil(Math.max(titleRow.implicitWidth,
        detail !== "" ? (hasTonalDetail ? badgeLoader.implicitWidth : detailLabel.implicitWidth) : 0,
        extraContent ? extraLoader.implicitWidth : 0) + leftPadding + rightPadding),
        maximumWidth, tip.parent.Screen.width - 16)
    font: bar.theme.popup.font

    function place() {
        if (!bar || !anchorItem)
            return
        const origin = parent.mapToGlobal(0, 0)
        const center = anchorItem.mapToGlobal(anchorItem.width / 2, anchorItem.height / 2)
        const screen = parent.Screen
        const left = screen.virtualX + 8
        const right = left + screen.width - 16
        const centeredX = Math.round(Math.max(left, Math.min(center.x - width / 2, right - width)) - origin.x)
        if (insidePopup) {
            const below = anchorItem.height + gap
            x = centeredX
            y = origin.y + below + height <= screen.virtualY + screen.height - 8 ? below : -height - gap
            return
        }
        x = bar.edge === "left" ? bar.width + gap
            : bar.edge === "right" ? -width - gap : centeredX
        y = bar.edge === "bottom" ? -height - gap
            : bar.vertical ? Math.round(center.y - origin.y - height / 2) : bar.height + gap
    }

    onAboutToShow: place()
    onOpened: Qt.callLater(place)
    onWidthChanged: place()
    onHeightChanged: place()

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: 90; easing.type: Easing.InCubic }
    }

    background: Rectangle {
        radius: Math.min(width / 2, height / 2,
            (tip.bar.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? tip.bar.theme.popup.radius)
        color: ColorSchemes.popupSurface(tip.bar.theme.popup.background)
        border.width: (tip.bar.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
        border.color: ColorSchemes.popupSurface(tip.bar.theme.popup.border)
    }

    contentItem: ColumnLayout {
        spacing: tip.hasTonalDetail ? 4 : 1

        RowLayout {
            id: titleRow

            Layout.fillWidth: true
            spacing: 6

            Loader {
                active: tip.visible && (tip.iconSource.toString() !== "" || (tip.badgeGlyph !== "" && !tip.hasTonalDetail))
                visible: active

                sourceComponent: Rectangle {
                    id: iconTile

                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 8
                    color: Qt.tint(tip.bar.theme.popup.background, Qt.alpha(tip.badgeTone, 0.16))

                    Image {
                        id: appIcon

                        anchors.centerIn: parent
                        width: 16
                        height: width
                        source: tip.iconSource
                        sourceSize: Qt.size(width, height)
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        text: tip.badgeGlyph
                        font.family: tip.bar.theme.popup.iconFont.family
                        font.pixelSize: 15
                        color: (tip.bar.theme as Themes.FelidbarTheme)?.readableText(tip.badgeTone, iconTile.color)
                            ?? tip.badgeTone
                        Accessible.ignored: true
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                text: tip.text
                textFormat: Text.PlainText
                wrapMode: tip.wrapTitle ? Text.Wrap : Text.NoWrap
                elide: tip.wrapTitle ? Text.ElideNone : Text.ElideRight
                font.weight: Font.DemiBold
                color: tip.bar.theme.colors.text
            }
        }

        Label {
            id: detailLabel

            Layout.fillWidth: true
            visible: text !== "" && !tip.hasTonalDetail
            text: tip.detail
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: 12
            color: tip.bar.theme.colors.textSecondary
        }

        Loader {
            id: badgeLoader

            Layout.fillWidth: true
            visible: active
            active: tip.visible && tip.hasTonalDetail
            sourceComponent: BarInfoBadge {
                theme: tip.bar.theme
                glyph: tip.badgeGlyph
                tone: tip.badgeTone
                text: tip.detail
            }
        }

        Loader {
            id: extraLoader

            Layout.fillWidth: true
            Layout.topMargin: 4
            visible: active
            active: tip.visible && tip.extraContent !== null
            sourceComponent: tip.extraContent
        }
    }
}
