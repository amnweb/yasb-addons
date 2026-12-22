import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Yasb

// The grid's card, the wall's tile and the honeycomb's cell: the picture cut to a rounded rectangle or a hexagon,
// the picked one outlined, what the screen shows with a check
Item {
    id: tile

    // The picker, for its sizes, colours and functions
    required property var picker
    property var item: null
    property bool hex: false
    property bool isPicked: false
    readonly property string key: item?.key ?? ""
    readonly property string preview: item?.preview ?? ""
    readonly property bool inHaven: picker.view === "wallhaven"
    readonly property bool applied: inHaven ? picker.appliedKey.includes("wallhaven-" + key) : key !== "" && key === picker.appliedKey
    readonly property bool animated: preview.toLowerCase().endsWith(".gif")
    readonly property Item shownPicture: moving.status === AnimatedImage.Ready ? moving : still

    WallpaperThumbnail {
        id: thumb

        path: picker.remote(tile.preview) ? "" : tile.preview
        size: Qt.size(Math.round(tile.width * Screen.devicePixelRatio), Math.round(tile.height * Screen.devicePixelRatio))
    }

    Image {
        id: still

        anchors.fill: parent
        visible: false
        source: picker.remote(tile.preview) ? tile.preview : thumb.source
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        asynchronous: true
    }

    // Big tiles and the picked one; small ones show the thumbnail at about its own size anyway
    Sharp {
        id: sharp

        picker: tile.picker
        anchors.fill: parent
        url: tile.inHaven ? tile.item?.full ?? "" : ""
        wanted: tile.isPicked || tile.width > 300
        sourceSize: thumb.size
    }

    AnimatedImage {
        id: moving

        anchors.fill: parent
        visible: false
        source: tile.isPicked && tile.animated ? picker.previewUrl(tile.preview) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Shape {
        id: hexagon

        anchors.fill: parent
        visible: false
        layer.enabled: tile.hex
        layer.smooth: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "white"
            strokeWidth: -1
            startX: tile.width / 2
            startY: 0
            PathLine { x: tile.width; y: tile.height / 4 }
            PathLine { x: tile.width; y: tile.height * 3 / 4 }
            PathLine { x: tile.width / 2; y: tile.height }
            PathLine { x: 0; y: tile.height * 3 / 4 }
            PathLine { x: 0; y: tile.height / 4 }
            PathLine { x: tile.width / 2; y: 0 }
        }
    }

    Rectangle {
        id: rounded

        anchors.fill: parent
        visible: false
        layer.enabled: !tile.hex
        radius: picker.cardRadius
    }

    Rectangle {
        visible: !tile.hex
        anchors.fill: parent
        radius: picker.cardRadius
        color: picker.placeholderColor
    }

    MultiEffect {
        id: tileEffect

        anchors.fill: parent
        source: tile.shownPicture
        visible: tile.shownPicture.status === Image.Ready
        maskEnabled: true
        maskSource: tile.hex ? hexagon : rounded
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        brightness: tile.isPicked || tileHover.hovered ? 0 : -0.18
    }

    // The sharp picture, fading in over the thumbnail
    MultiEffect {
        anchors.fill: parent
        source: sharp
        visible: opacity > 0 && moving.status !== AnimatedImage.Ready
        opacity: sharp.status === Image.Ready ? 1 : 0
        maskEnabled: true
        maskSource: tileEffect.maskSource
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        brightness: tileEffect.brightness

        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
    }

    // The outline: the accent for what the screen shows, the text colour for the picked one
    Rectangle {
        visible: !tile.hex
        anchors.fill: parent
        radius: picker.cardRadius
        color: "transparent"
        border.width: tile.isPicked || tile.applied ? 3 : tileHover.hovered ? 2 : 0
        border.color: tile.applied ? picker.accentColor : tile.isPicked ? picker.textColor : picker.theme.colors.border
    }
    Shape {
        visible: tile.hex && (tile.isPicked || tile.applied || tileHover.hovered)
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeWidth: tile.isPicked || tile.applied ? 3 : 2
            strokeColor: tile.applied ? picker.accentColor : tile.isPicked ? picker.textColor : picker.theme.colors.border
            joinStyle: ShapePath.RoundJoin
            startX: tile.width / 2
            startY: 1.5
            PathLine { x: tile.width - 1.5; y: tile.height / 4 }
            PathLine { x: tile.width - 1.5; y: tile.height * 3 / 4 }
            PathLine { x: tile.width / 2; y: tile.height - 1.5 }
            PathLine { x: 1.5; y: tile.height * 3 / 4 }
            PathLine { x: 1.5; y: tile.height / 4 }
            PathLine { x: tile.width / 2; y: 1.5 }
        }
    }

    Rectangle {
        visible: tile.applied
        anchors.horizontalCenter: tile.hex ? parent.horizontalCenter : undefined
        anchors.right: tile.hex ? undefined : parent.right
        anchors.top: parent.top
        anchors.margins: tile.hex ? tile.height * 0.12 : 8
        width: 22
        height: 22
        radius: 11
        color: picker.accentColor

        Text {
            anchors.centerIn: parent
            text: "check"
            color: picker.theme.colors.textOnAccent
            font.family: picker.iconFont.family
            font.pixelSize: 14
        }
    }

    Badges {
        picker: tile.picker
        anchors.horizontalCenter: tile.hex ? parent.horizontalCenter : undefined
        anchors.left: tile.hex ? undefined : parent.left
        anchors.bottom: parent.bottom
        anchors.margins: tile.hex ? tile.height * 0.12 : 8
        favorite: picker.favorites.includes(tile.key)
        keptLocally: tile.inHaven && picker.savedFile(tile.key) !== ""
    }

    HoverHandler {
        id: tileHover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: {
            if (tile.isPicked) {
                picker.apply(picker.picked)
            } else {
                picker.moved = true
                picker.pickedKey = tile.key
            }
        }
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: picker.toggleFavorite(tile.key)
    }
}
