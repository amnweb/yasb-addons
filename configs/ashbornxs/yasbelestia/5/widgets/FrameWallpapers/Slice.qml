import QtQuick

// A wallpaper cut into a parallelogram; the picked one taller and wide, and moving when its preview is animated
// A slot in the strip, every one as wide, so the list knows where each is; the picked slice draws wider over its own
// and the others move aside to make room
Item {
    id: slot

    // The picker, for its sizes, colours and functions
    required property var picker
    required property int index
    required property string title
    required property string preview
    required property string key
    required property string full
    readonly property bool isPicked: ListView.isCurrentItem
    readonly property int current: slot.ListView.view.currentIndex
    readonly property real room: (picker.pickedWidth - picker.sliceWidth - picker.skew) / 2

    width: picker.sliceWidth + picker.skew
    height: slot.ListView.view.height
    z: isPicked ? 1 : 0
    transform: Translate {
        x: slot.index < slot.current ? -slot.room : slot.index > slot.current ? slot.room : 0

        Behavior on x {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
        }
    }

    SliceArt {
        picker: slot.picker
        x: (slot.width - width) / 2
        y: (slot.height - height) / 2
        index: slot.index
        title: slot.title
        preview: slot.preview
        key: slot.key
        full: slot.full
        isPicked: slot.isPicked
        near: Math.abs(slot.index - slot.current) === 1
    }
}
