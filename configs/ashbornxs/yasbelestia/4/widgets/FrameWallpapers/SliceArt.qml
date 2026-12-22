import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Yasb

// A wallpaper cut into a parallelogram; the picked one bigger, and moving when its preview is animated
Item {
    id: slice

    // The picker, for its sizes, colours and functions
    required property var picker
    required property int index
    required property string title
    required property string preview
    required property string key
    property string full
    property bool isPicked
    readonly property bool inHaven: picker.view === "wallhaven"
    readonly property bool applied: inHaven ? picker.appliedKey.includes("wallhaven-" + key) : key === picker.appliedKey
    readonly property bool animated: preview.toLowerCase().endsWith(".gif")
    // The mask takes the picture itself: a hidden layer around it would keep its first, empty frame
    readonly property Item shownPicture: moving.status === AnimatedImage.Ready ? moving : still
    readonly property real lean: picker.skew * height / picker.sliceHeight
    // The picked one's neighbours load sharp too, so stepping to them shows them sharp at once
    property bool near

    width: isPicked ? picker.pickedWidth : picker.sliceWidth + picker.skew
    height: isPicked ? picker.pickedHeight : picker.sliceHeight

    Behavior on width {
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }
    Behavior on height {
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }

    // Made once at the size of the picked one, and kept by YASB
    WallpaperThumbnail {
        id: thumb

        path: picker.remote(slice.preview) ? "" : slice.preview
        size: Qt.size(Math.round(picker.wideWidth * Screen.devicePixelRatio), Math.round(picker.pickedHeight * Screen.devicePixelRatio))
    }

    Image {
        id: still

        anchors.fill: parent
        visible: false
        source: picker.remote(slice.preview) ? slice.preview : thumb.source
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        asynchronous: true
    }

    Sharp {
        id: sharp

        picker: slice.picker
        anchors.fill: parent
        url: slice.inHaven ? slice.full : ""
        wanted: slice.isPicked || slice.near
        sourceSize: thumb.size
    }

    AnimatedImage {
        id: moving

        anchors.fill: parent
        visible: false
        source: slice.isPicked && slice.animated ? picker.previewUrl(slice.preview) : ""
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: true
    }

    Shape {
        id: cut

        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "white"
            strokeWidth: -1
            startX: slice.lean
            startY: 0
            PathLine { x: slice.width; y: 0 }
            PathLine { x: slice.width - slice.lean; y: slice.height }
            PathLine { x: 0; y: slice.height }
            PathLine { x: slice.lean; y: 0 }
        }
    }

    // The placeholder, and the picked one's outline
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: picker.placeholderColor
            strokeWidth: -1
            startX: slice.lean
            startY: 0
            PathLine { x: slice.width; y: 0 }
            PathLine { x: slice.width - slice.lean; y: slice.height }
            PathLine { x: 0; y: slice.height }
            PathLine { x: slice.lean; y: 0 }
        }
    }

    MultiEffect {
        id: sliceEffect

        anchors.fill: parent
        source: slice.shownPicture
        visible: slice.shownPicture.status === Image.Ready
        maskEnabled: true
        maskSource: cut
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        brightness: slice.isPicked || sliceHover.hovered ? 0 : -0.35
        saturation: slice.isPicked ? 0 : -0.3

        Behavior on brightness {
            NumberAnimation { duration: 200 }
        }
    }

    // The sharp picture, fading in over the thumbnail
    MultiEffect {
        anchors.fill: parent
        source: sharp
        visible: opacity > 0 && moving.status !== AnimatedImage.Ready
        opacity: sharp.status === Image.Ready ? 1 : 0
        maskEnabled: true
        maskSource: cut
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        brightness: sliceEffect.brightness
        saturation: sliceEffect.saturation

        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
    }

    Shape {
        visible: slice.isPicked
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: picker.accentColor
            strokeWidth: 2
            joinStyle: ShapePath.MiterJoin
            startX: slice.lean + 1
            startY: 1
            PathLine { x: slice.width - 1; y: 1 }
            PathLine { x: slice.width - slice.lean - 1; y: slice.height - 1 }
            PathLine { x: 1; y: slice.height - 1 }
            PathLine { x: slice.lean + 1; y: 1 }
        }
    }

    // The picked one's name, on it
    Rectangle {
        visible: slice.isPicked && slice.width > picker.sliceWidth * 3
        anchors.horizontalCenter: parent.horizontalCenter
        y: slice.height - height - 24
        width: Math.min(nameLabel.implicitWidth + 24, slice.width - slice.lean * 2)
        height: 26
        radius: 13
        color: Qt.alpha("#000000", 0.55)

        Text {
            id: nameLabel

            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 24)
            text: slice.title
            elide: Text.ElideMiddle
            color: "#ffffff"
            font.family: picker.nameFont.family
            font.pixelSize: 12
            font.weight: 600
        }
    }

    // What the screen shows: an accent bar along its foot
    Rectangle {
        visible: slice.applied
        x: slice.lean / 2 + 8
        y: slice.height - 12
        width: slice.width - slice.lean - 16
        height: 4
        radius: 2
        color: picker.accentColor
    }

    Badges {
        picker: slice.picker
        x: slice.width - slice.lean / 2 - width - 6
        y: 8
        favorite: picker.favorites.includes(slice.key)
        keptLocally: slice.inHaven && picker.savedFile(slice.key) !== ""
    }

    HoverHandler {
        id: sliceHover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: {
            if (slice.isPicked) {
                picker.apply(picker.picked)
            } else {
                picker.moved = true
                picker.pickedKey = slice.key
            }
        }
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: picker.toggleFavorite(slice.key)
    }
}
