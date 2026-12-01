pragma Singleton

import QtQuick

// Lets the bar menu open the welcome guide, which lives in FrameWelcome on the main screen's top bar
QtObject {
    // "guide" for the whole guide, "settings" for its settings page, "changes" for the notes of each version
    signal openRequested(string page)
}
