pragma Singleton

import QtQuick

// Lets the bar menu open the welcome guide, which lives in FrameWelcome on the main screen's top bar
QtObject {
    // "guide" for the whole guide, "settings" for its settings page, "changes" for the notes of each version
    signal openRequested(string page)
    // While the fonts install on the first start; the bars hide their widgets, which would show without icons
    property bool installingFonts: false
    // The font files the guide installed: YASB sees fonts new to Windows only when it starts again, so until then it
    // loads each from where install-fonts.ps1 put it
    property list<string> fontFiles: []
    readonly property bool fontsInstalled: fontFiles.length > 0
    property FontLoader textFont: FontLoader {
        source: fontFile("Rubik-VariableFont_wght.ttf")
    }
    property FontLoader iconFont: FontLoader {
        source: fontFile("MaterialSymbolsRounded.ttf")
    }

    function fontFile(name: string): string {
        const path = fontFiles.find(file => file.replace(/\\/g, "/").endsWith("/" + name))
        return path ? "file:///" + path.replace(/\\/g, "/") : ""
    }
}
