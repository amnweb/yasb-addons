import QtQuick
import QtQuick.Dialogs
import "LiquidStrings.js" as Strings

FolderDialog {
    required property Item ownerBar
    title: Strings.tr("Wallpaper folder")
    Component.onCompleted: {
        const path = ownerBar.prefs.wallpaperFolder
        if (path) currentFolder = (path.startsWith("//") ? "file:" : "file:///") +
            encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")
    }
    onAccepted: {
        const path = ownerBar.folderPath(selectedFolder)
        if (path) ownerBar.setPref("wallpaperFolder", path)
    }
    onVisibleChanged: if (!visible) destroy()
}
