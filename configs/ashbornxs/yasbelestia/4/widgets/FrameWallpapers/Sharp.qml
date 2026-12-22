import QtQuick
import Yasb

// Wallhaven only gives 300×200 thumbnails: after a short stay on one, wallpaper-files.ps1 fetches the full picture
// and keeps it shrunk to the shown size, which then fades in over the thumbnail, at once next time. Passing over
// one starts nothing; leaving before its turn drops it from the queue
Image {
    id: sharp

    // The picker, for its sizes, colours and functions
    required property var picker
    property string url
    property bool wanted
    readonly property string file: url !== "" && sourceSize.width > 0 ? picker.sharpFile(url, sourceSize) : ""
    readonly property bool cached: file !== "" && picker.sharpLanded >= 0 && FileStore.exists(file)
    // Not cached yet: Qt loads it straight from Wallhaven while the script caches it, so it shows without waiting
    // for PowerShell; kept once shown, so the cache landing doesn't fade it in again
    property string direct: ""

    visible: false
    source: direct !== "" ? direct : cached ? "file:///" + file.replace(/\\/g, "/") : ""
    fillMode: Image.PreserveAspectCrop
    smooth: true
    mipmap: true
    asynchronous: true
    onUrlChanged: direct = ""
    onWantedChanged: {
        if (!wanted && status !== Image.Ready)
            direct = ""
        if (!wanted && !cached && file !== "")
            picker.wantSharp(url, sourceSize, false)
    }

    Timer {
        running: sharp.wanted && !sharp.cached && sharp.file !== ""
        interval: 300
        onTriggered: {
            sharp.direct = sharp.url
            picker.wantSharp(sharp.url, sharp.sourceSize, true)
        }
    }
}
