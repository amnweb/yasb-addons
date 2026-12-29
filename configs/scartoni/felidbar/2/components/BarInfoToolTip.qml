pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Bar
import "../layouts" as Layouts
import "../themes" as Themes
import "../themes/ColorSchemes"

QtObject {
    id: tip

    default property list<QtObject> data
    required property BarBase bar
    required property Item anchorItem
    readonly property WindowToolTip presenter: (bar as Layouts.PopupWatchingBar)?.barTip ?? null
    property string text: ""
    property int delay: 400
    property int horizontalPadding: 9
    property int verticalPadding: 6
    property font font: bar.theme.popup.font
    property real cornerRadius: (bar.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? bar.theme.popup.radius
    property color surfaceColor: bar.theme.popup.background
    readonly property bool visible: presenter?.source === tip
    property bool requested: ColorSchemes.options.barTooltips && hoverRequested
    signal aboutToShow()
    signal opened()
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
    readonly property bool hasTonalDetail: tonalDetail && detail !== ""

    property real width: 0

    onRequestedChanged: {
        if (requested)
            presenter?.schedule(tip)
        else
            presenter?.cancel(tip)
    }
    Component.onCompleted: if (requested) presenter?.schedule(tip)
    Component.onDestruction: presenter?.cancel(tip)

    property Component contentItem: ColumnLayout {
        spacing: tip.hasTonalDetail ? 4 : 1

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Loader {
                active: (tip.iconSource.toString() !== "" || (tip.badgeGlyph !== "" && !tip.hasTonalDetail))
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
            Layout.fillWidth: true
            visible: text !== "" && !tip.hasTonalDetail
            text: tip.detail
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: 12
            color: tip.bar.theme.colors.textSecondary
        }

        Loader {
            Layout.fillWidth: true
            visible: active
            active: tip.hasTonalDetail
            sourceComponent: BarInfoBadge {
                theme: tip.bar.theme
                glyph: tip.badgeGlyph
                tone: tip.badgeTone
                text: tip.detail
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.topMargin: 4
            visible: active
            active: tip.extraContent !== null
            sourceComponent: tip.extraContent
        }
    }
}
