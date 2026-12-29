pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes

Window {
    id: win

    required property Theme theme

    property string currentPage: "general"
    property bool autostartEnabled: false
    property bool autostartBusy: false
    property string statusBanner: ""
    property string timeZoneInput: ""
    property string timeZoneLabelInput: ""
    property bool closing: false
    property real animProgress: 0

    // Weather city search state
    property bool searchingCity: false
    property string searchError: ""
    property var searchResults: []

    property string searchText: ""
    property int hitIndex: 0
    onSearchTextChanged: hitIndex = 0
    // key = a setting that can be switched straight from the results
    readonly property var pages: ({
        barlayout: [
        { icon: "rounded_corner", title: qsTr("Shape"), summary: qsTr("Outline, corners and top edge"), custom: "", rows: [
            { k: "barShowBorder", l: qsTr("Outline border"), h: qsTr("A thin border around the bar.") },
            { k: "barRadius", l: qsTr("Corner roundness"), h: "", t: "slider", from: 8, to: 24, step: 1, u: "px" },
            { k: "barRailHeight", l: qsTr("Top edge strip"), h: qsTr("Floating removes it."), t: "slider", from: 0, to: 8, step: 1, u: "px", zero: qsTr("Floating") } ] },
        { icon: "width", title: qsTr("Spacing"), summary: qsTr("Room around and between widgets"), custom: "", rows: [
            { k: "barSpacing", l: qsTr("Gap between widgets"), h: "", t: "slider", from: 2, to: 16, step: 1, u: "px" },
            { k: "barPadding", l: qsTr("Side padding"), h: qsTr("Inside both ends of the bar."), t: "slider", from: 4, to: 24, step: 1, u: "px" } ] },
        { icon: "drag_indicator", title: qsTr("Widgets and edges"), summary: qsTr("Drag widgets to place, group or remove them"), custom: "arrange", rows: [
            { k: "edgeHandles", l: qsTr("Edge lines"), h: qsTr("Marks each edge drawer. Hover and click work without it.") } ] } ],
        controlcenter: [
        { icon: "aspect_ratio", title: qsTr("Size and layout"), summary: qsTr("Panel size, spacing and tiles"), custom: "", rows: [
            { k: "ccDensity", l: qsTr("Density"), h: qsTr("Compact fits more on screen."), c: [{ value: "compact", label: qsTr("Compact") }, { value: "comfortable", label: qsTr("Comfortable") }] },
            { k: "ccTileSize", l: qsTr("Quick tile size"), h: "", c: [{ value: "small", label: qsTr("Small") }, { value: "medium", label: qsTr("Medium") }, { value: "large", label: qsTr("Large") }] },
            { k: "controlCenterWidth", l: qsTr("Width"), h: "", t: "slider", from: 320, to: 440, step: 10, u: "px" },
            { k: "controlCenterHeight", l: qsTr("Height"), h: "", t: "slider", from: 360, to: 1080, step: 20, u: "px", auto: qsTr("Auto"), rest: 720 } ] },
        { icon: "open_with", title: qsTr("Opening and shortcut"), summary: qsTr("How the panel opens and closes"), custom: "", rows: [
            { k: "controlCenterHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" },
            { k: "controlCenterOpenOnHover", l: qsTr("Open on right-edge hover"), h: qsTr("When the pointer touches the edge.") },
            { k: "controlCenterEdgeScreen", l: qsTr("Edge trigger screen"), h: qsTr("Which monitors respond."), c: [{ value: "all", label: qsTr("All") }, { value: "primary", label: qsTr("Primary") }, { value: "none", label: qsTr("None") }] },
            { k: "controlCenterStayOpen", l: qsTr("Keep open on outside click"), h: qsTr("Stays until you close it.") } ] },
        { icon: "view_agenda", title: qsTr("Sound and display"), summary: qsTr("Sliders and device pickers"), custom: "", rows: [
            { k: "ccSliderStyle", l: qsTr("Slider style"), h: qsTr("Brightness and volume."), c: [{ value: "vertical", label: qsTr("Vertical") }, { value: "horizontal", label: qsTr("Horizontal") }] },
            { k: "controlCenterSourceSelector", l: qsTr("Audio and display picker"), h: qsTr("Choose the output device and display.") } ] },
        { icon: "view_agenda", title: qsTr("Sections"), summary: qsTr("Switch on or off, drag to reorder"), custom: "panel", rows: [] },
        { icon: "smart_button", title: qsTr("Header buttons"), summary: qsTr("Up to four buttons beside your name"), custom: "header", rows: [] },
        { icon: "account_circle", title: qsTr("Profile header"), summary: qsTr("Your Windows account at the top"), custom: "", rows: [
            { k: "controlCenterShowUserCard", l: qsTr("Show profile header"), h: "" },
            { k: "controlCenterShowUserAvatar", l: qsTr("Picture"), h: qsTr("Your Windows picture."), dep: "controlCenterShowUserCard" },
            { k: "controlCenterShowUserName", l: qsTr("Account name"), h: qsTr("Your Windows name."), dep: "controlCenterShowUserCard" },
            { k: "ccHeaderText", l: qsTr("Line under your name"), h: "", c: [{ value: "date", label: qsTr("Date") }, { value: "email", label: qsTr("Email") }, { value: "custom", label: qsTr("Custom") }, { value: "none", label: qsTr("None") }], dep: "controlCenterShowUserCard" },
            { k: "ccHeaderCustom", l: qsTr("Your text"), h: qsTr("Press Enter to save."), t: "text", dep: "ccHeaderText", eq: "custom" } ] },
        { icon: "grid_view", title: qsTr("Quick tiles"), summary: qsTr("Choose and reorder tiles"), custom: "tiles", rows: [] },
        { icon: "music_note", title: qsTr("Media player"), summary: qsTr("Now-playing card in Control Center"), custom: "", rows: [
            { k: "ccMediaStyle", l: qsTr("Style"), h: qsTr("Cover uses the artwork as the background."), c: [{ value: "compact", label: qsTr("Compact") }, { value: "card", label: qsTr("Card") }, { value: "cover", label: qsTr("Cover") }], dep: "ccShowMedia" },
            { k: "ccMediaAccent", l: qsTr("Album color"), h: qsTr("Tint the controls from the artwork."), dep: "ccShowMedia" },
            { k: "ccMediaProgress", l: qsTr("Progress bar"), h: qsTr("Click or drag it to seek."), dep: "ccShowMedia" },
            { k: "ccMediaTimes", l: qsTr("Track times"), h: qsTr("Elapsed and total, in Card and Cover styles."), dep: "ccShowMedia" },
            { k: "ccMediaArtwork", l: qsTr("Album artwork"), h: qsTr("Show cover art thumbnail."), dep: "ccShowMedia" },
            { k: "ccMediaArtist", l: qsTr("Artist name"), h: qsTr("Show the artist below the title."), dep: "ccShowMedia" },
            { k: "ccMediaControls", l: qsTr("Playback buttons"), h: qsTr("Previous, play/pause, and next."), dep: "ccShowMedia" },
            { k: "ccMediaHideEmpty", l: qsTr("Hide when nothing plays"), h: qsTr("Collapse the card when no media session is active."), dep: "ccShowMedia" } ] },
        { icon: "notifications", title: qsTr("Notifications"), summary: qsTr("Do not disturb, limit and muted apps"), custom: "muted", rows: [
            { k: "controlCenterDndMode", l: qsTr("Do not disturb"), h: qsTr("What still gets through."), c: [{ value: "priority", label: qsTr("Priority") }, { value: "alarms", label: qsTr("Alarms") }] },
            { k: "controlCenterMaxNotifs", l: qsTr("Visible notifications"), h: "", t: "slider", from: 5, to: 50, step: 5, u: "", auto: qsTr("All"), rest: 50 } ] } ],
        clock: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "clockAccentTime", l: qsTr("Accent time"), h: qsTr("Draw the time in your accent color.") },
            { k: "clockDisplay", l: qsTr("Bar shows"), h: qsTr("Date, time or both."), c: [{ value: "both", label: qsTr("Both") }, { value: "date", label: qsTr("Date") }, { value: "time", label: qsTr("Time") }] },
            { k: "clockDateStyle", l: qsTr("Date style"), h: qsTr("How the date is written."), c: [{ value: "ddd, d MMM", label: qsTr("Sat, 2 Jan") }, { value: "d MMM", label: qsTr("2 Jan") }, { value: "dd/MM/yyyy", label: qsTr("02/01/2027") }, { value: "dddd", label: qsTr("Weekday") }] },
            { k: "clock24Hour", l: qsTr("Time format"), h: qsTr("How hours are written."), c: [{ value: true, label: qsTr("24-hour") }, { value: false, label: qsTr("12-hour") }] },
            { k: "clockSeconds", l: qsTr("Seconds"), h: qsTr("Count seconds on the bar.") },
            { k: "clockShowIcon", l: qsTr("Clock icon"), h: qsTr("A small icon before the date.") },
            { k: "clockSeparator", l: qsTr("Separator dot"), h: qsTr("Shown when both date and time are on.") },
            { k: "clockShowTimer", l: qsTr("Focus timer"), h: qsTr("Show active Pomodoro, timer, or stopwatch next to the clock.") } ] },
        { icon: "calendar_month", title: qsTr("Calendar"), summary: qsTr("Week start, holidays and upcoming events"), custom: "", rows: [
            { k: "calendarFirstDayOfWeek", l: qsTr("Week starts on"), h: qsTr("The first column of the calendar."), c: [{ value: -1, label: qsTr("Auto") }, { value: 0, label: qsTr("Sunday") }, { value: 1, label: qsTr("Monday") }] },
            { k: "calendarShowWeekNumbers", l: qsTr("Week numbers"), h: qsTr("Number each week.") },
            { k: "calendarShowUpcomingEvents", l: qsTr("Upcoming events"), h: qsTr("Listed below the calendar.") },
            { k: "calendarShowPublicHolidays", l: qsTr("Public holidays"), h: qsTr("Highlight them in the calendar.") },
            { k: "calendarCountryCode", l: qsTr("Holiday country"), h: qsTr("Two letters, such as IN or US."), t: "text" } ] },
        { icon: "public", title: qsTr("World clocks"), summary: qsTr("Extra time zones in the calendar popup"), custom: "zones", rows: [
             ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "clockHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" } ] } ],
        weather: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "weatherAccentIcon", l: qsTr("Accent icon"), h: qsTr("Color the condition icon.") },
            { k: "weatherIcon", l: qsTr("Condition icon"), h: qsTr("Sun, cloud or rain symbol.") },
            { k: "weatherTemp", l: qsTr("Temperature"), h: qsTr("The current temperature.") },
            { k: "weatherUnitLetter", l: qsTr("Unit letter"), h: qsTr("Add C or F after the degrees.") },
            { k: "weatherShowLocation", l: qsTr("City name"), h: qsTr("Next to the temperature.") } ] },
        { icon: "location_on", title: qsTr("Location and units"), summary: qsTr("City and temperature scale"), custom: "city", rows: [
            { k: "weatherUnits", l: qsTr("Units"), h: qsTr("Temperature scale."), c: [{ value: "metric", label: qsTr("Celsius") }, { value: "imperial", label: qsTr("Fahrenheit") }] } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "weatherHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" } ] } ],
        media: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "mediaRing", l: qsTr("Progress ring"), h: qsTr("Playback position around the artwork.") },
            { k: "mediaArtwork", l: qsTr("Artwork"), h: qsTr("Includes the progress ring.") },
            { k: "mediaTitle", l: qsTr("Track title"), h: qsTr("The current song or video.") },
            { k: "mediaArtist", l: qsTr("Artist name"), h: qsTr("Shown after the title.") },
            { k: "mediaTitleWidth", l: qsTr("Title width"), h: qsTr("Longer titles scroll."), c: [{ value: 100, label: qsTr("Short") }, { value: 150, label: qsTr("Medium") }, { value: 230, label: qsTr("Long") }] },
            { k: "mediaHidePaused", l: qsTr("Hide when paused"), h: qsTr("Only show while playing.") } ] },
        { icon: "palette", title: qsTr("Colors and visualizer"), summary: qsTr("Popup appearance"), custom: "", rows: [
            { k: "mediaDynamicAccent", l: qsTr("Album accent"), h: qsTr("Take the accent from artwork.") },
            { k: "mediaShowDepthColor", l: qsTr("Color backdrop"), h: qsTr("Soft album gradient in the popup.") },
            { k: "mediaVisualizerPreset", l: qsTr("Visualizer"), h: qsTr("Style in the popup."), c: [{ value: "bars", label: qsTr("Bars") }, { value: "mirror", label: qsTr("Mirror") }, { value: "waves", label: qsTr("Waves") }, { value: "dots", label: qsTr("Dots") }, { value: "none", label: qsTr("None") }] },
            { k: "mediaVisualizerSensitivity", l: qsTr("Sensitivity"), h: qsTr("How strongly it moves."), t: "slider", from: 20, to: 150, step: 2, u: "%" } ] },
        { icon: "lyrics", title: qsTr("Lyrics"), summary: qsTr("Synced lyrics in the player"), custom: "", rows: [
            { k: "mediaShowLyrics", l: qsTr("Synced lyrics"), h: qsTr("Show lyric controls.") },
            { k: "mediaLyricsLayout", l: qsTr("Layout"), h: qsTr("Where lyrics appear."), c: [{ value: "horizontal", label: qsTr("Horizontal") }, { value: "vertical", label: qsTr("Vertical") }] },
            { k: "mediaLyricsOffsetMs", l: qsTr("Lyric offset"), h: qsTr("Fix early or late lines."), t: "slider", from: -1000, to: 1000, step: 50, u: "offset" } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "mediaHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes the player."), t: "hotkey" } ] } ],
        workspaces: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "ksLabel", l: qsTr("Workspace label"), h: qsTr("How each one is marked."), c: [{ value: "number", label: qsTr("Number") }, { value: "name", label: qsTr("Name") }, { value: "dot", label: qsTr("Dot") }] },
            { k: "ksHideEmpty", l: qsTr("Hide empty workspaces"), h: qsTr("Keep the active one.") },
            { k: "ksIcons", l: qsTr("App icons"), h: qsTr("Icons of open windows.") },
            { k: "ksIconSize", l: qsTr("Icon size"), h: "", c: [{ value: 12, label: qsTr("Small") }, { value: 14, label: qsTr("Medium") }, { value: 18, label: qsTr("Large") }] },
            { k: "ksMaxIcons", l: qsTr("Icons per workspace"), h: "", c: [{ value: 2, label: qsTr("2") }, { value: 4, label: qsTr("4") }, { value: 0, label: qsTr("All") }] } ] },
        { icon: "tune", title: qsTr("Behavior"), summary: qsTr("Backend, scrolling and layout switcher"), custom: "", rows: [
            { k: "wmBackend", l: qsTr("Window manager"), h: qsTr("Auto uses Komorebi when running, otherwise YASB's native GlazeWM widget."), c: [{ value: "auto", label: qsTr("Auto") }, { value: "komorebi", label: qsTr("Komorebi") }, { value: "glazewm", label: qsTr("GlazeWM") }] },
            { k: "ksHideOffline", l: qsTr("Hide when WM is off"), h: qsTr("Returns when Komorebi or GlazeWM starts.") },
            { k: "ksScroll", l: qsTr("Scroll to switch"), h: qsTr("Use the mouse wheel.") },
            { k: "ksReverse", l: qsTr("Reverse scroll"), h: "" },
            { k: "ksLayoutButton", l: qsTr("Layout switcher button"), h: qsTr("Komorebi layouts, or GlazeWM tiling direction.") } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "workspacesHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Komorebi: layout list. GlazeWM: flips tiling direction."), t: "hotkey" } ] } ],
        systray: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("Icon size and tray layout"), custom: "", rows: [
            { k: "trayIconSize", l: qsTr("Icon size"), h: "", c: [{ value: 0, label: qsTr("Default") }, { value: 14, label: qsTr("Small") }, { value: 18, label: qsTr("Medium") }, { value: 22, label: qsTr("Large") }] },
            { k: "trayPerRow", l: qsTr("Icons per row"), h: qsTr("In the overflow tray."), c: [{ value: 4, label: qsTr("4") }, { value: 5, label: qsTr("5") }, { value: 6, label: qsTr("6") }, { value: 8, label: qsTr("8") }] } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "systrayHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes the overflow tray."), t: "hotkey" } ] } ],
        battery: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "batteryAccentIcon", l: qsTr("Accent icon"), h: qsTr("Color the battery icon.") },
            { k: "batteryIcon", l: qsTr("Battery icon"), h: qsTr("Level and charging state.") },
            { k: "batteryPercent", l: qsTr("Percentage"), h: qsTr("The charge as a number.") },
            { k: "batteryHideFull", l: qsTr("Hide when full"), h: qsTr("While plugged in at 99% or more.") } ] },
        { icon: "notifications", title: qsTr("Alerts"), summary: qsTr("Low and critical warnings"), custom: "", rows: [
            { k: "batteryAlertsEnabled", l: qsTr("Battery alerts"), h: qsTr("Windows notifications while discharging.") },
            { k: "batteryLowThreshold", l: qsTr("Low level"), h: "", t: "slider", from: 5, to: 60, step: 1, u: "%" },
            { k: "batteryLowAlertTitle", l: qsTr("Low title"), h: "", t: "text" },
            { k: "batteryLowAlertMessage", l: qsTr("Low message"), h: qsTr("%1 is the percentage."), t: "text" },
            { k: "batteryCriticalThreshold", l: qsTr("Critical level"), h: "", t: "slider", from: 1, to: 40, step: 1, u: "%" },
            { k: "batteryCriticalAlertTitle", l: qsTr("Critical title"), h: "", t: "text" },
            { k: "batteryCriticalAlertMessage", l: qsTr("Critical message"), h: qsTr("%1 is the percentage."), t: "text" } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "batteryHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" } ] } ],
        statuspill: [
        { icon: "drag_indicator", title: qsTr("Icons"), summary: qsTr("Drag to order, or out to hide"), custom: "pill", rows: [] },
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "pillSpacing", l: qsTr("Icon spacing"), h: "", c: [{ value: 0, label: qsTr("Default") }, { value: 4, label: qsTr("Tight") }, { value: 12, label: qsTr("Wide") }] },
            { k: "pillVolumeText", l: qsTr("Volume percentage"), h: qsTr("Number beside the icon.") } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "statusPillHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Shows or hides the connection summary."), t: "hotkey" } ] } ],
        wallpapers: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "wallpapersShowInBar", l: qsTr("Bar icon"), h: qsTr("The hotkey works even when hidden.") } ] },
        { icon: "animation", title: qsTr("Gallery and transitions"), summary: qsTr("Folder and animation"), custom: "folder", rows: [
            { k: "wallpaperTransition", l: qsTr("Transition"), h: qsTr("Plays when the wallpaper changes."), t: "dropdown", o: [
                { value: "random", icon: "shuffle", label: qsTr("Random"), hint: qsTr("A different one each time.") },
                { value: "circle", icon: "circle", label: qsTr("Circle"), hint: qsTr("Grows from the center.") },
                { value: "circle_top", icon: "vertical_align_top", label: qsTr("Circle from top"), hint: qsTr("Grows from the top edge.") },
                { value: "diamond", icon: "diamond", label: qsTr("Diamond"), hint: qsTr("Opens as a diamond.") },
                { value: "split", icon: "splitscreen", label: qsTr("Split"), hint: qsTr("The screen parts to reveal it.") },
                { value: "sweep", icon: "swipe_right", label: qsTr("Sweep"), hint: qsTr("A soft, slanted wipe.") },
                { value: "zoom", icon: "zoom_in", label: qsTr("Zoom"), hint: qsTr("Zooms into the new one.") },
                { value: "hyperspeed", icon: "rocket_launch", label: qsTr("Hyperspeed"), hint: qsTr("A rush of light streaks.") },
                { value: "drops", icon: "water_drop", label: qsTr("Drops"), hint: qsTr("Spreads like raindrops.") },
                { value: "dive", icon: "south", label: qsTr("Dive"), hint: qsTr("Fly through the old one.") },
                { value: "transform", icon: "view_in_ar", label: qsTr("Transform"), hint: qsTr("3D panels flip over.") } ] },
            { k: "wallpaperTransitionDuration", l: qsTr("Duration"), h: "", t: "slider", from: 200, to: 2000, step: 100, u: "s" },
            { k: "wallpaperFolder", l: qsTr("Folder"), h: qsTr("Empty uses Pictures\\Wallpapers."), t: "text" } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "wallpapersHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" } ] } ],
        activewindow: [
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("What appears on the bar"), custom: "", rows: [
            { k: "activeWindowShowIcon", l: qsTr("App icon"), h: qsTr("Beside the title.") },
            { k: "activeWindowAppName", l: qsTr("App name only"), h: qsTr("Instead of the window title.") },
            { k: "activeWindowPreview", l: qsTr("Live preview"), h: qsTr("Show the window in the popup.") },
            { k: "activeWindowMaxWidth", l: qsTr("Maximum width"), h: "", t: "slider", from: 120, to: 340, step: 10, u: "px" } ] },
        { icon: "open_with", title: qsTr("Position and shortcut"), summary: qsTr("Where it sits on the bar"), custom: "", rows: [
            { k: "activeWindowHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Shows or hides the window preview."), t: "hotkey" } ] } ],
        notestodo: [
        { icon: "aspect_ratio", title: qsTr("Size"), summary: qsTr("Drawer width and height"), custom: "", rows: [
            { k: "notesTodoWidth", l: qsTr("Width"), h: "", t: "slider", from: 320, to: 440, step: 10, u: "px" },
            { k: "notesTodoHeight", l: qsTr("Height"), h: "", t: "slider", from: 360, to: 1080, step: 20, u: "px", auto: qsTr("Auto"), rest: 720 } ] },
        { icon: "tune", title: qsTr("Behavior"), summary: qsTr("Opening, tabs and calendar"), custom: "", rows: [
            { k: "notesTodoHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" },
            { k: "notesTodoOpenOnHover", l: qsTr("Open on left-edge hover"), h: "" },
            { k: "notesTodoEdgeScreen", l: qsTr("Edge trigger screen"), h: "", c: [{ value: "all", label: qsTr("All") }, { value: "primary", label: qsTr("Primary") }, { value: "none", label: qsTr("None") }] },
            { k: "notesTodoDefaultTab", l: qsTr("Opens on"), h: "", c: [{ value: "remember", label: qsTr("Last used") }, { value: "notes", label: qsTr("Notes") }, { value: "todo", label: qsTr("Todo") }] },
            { k: "notesTodoSyncCalendar", l: qsTr("Sync dated tasks with calendar"), h: "" } ] } ],
        performance: [
        { icon: "aspect_ratio", title: qsTr("Size"), summary: qsTr("Drawer width and height"), custom: "", rows: [
            { k: "performanceWidth", l: qsTr("Width"), h: "", t: "slider", from: 320, to: 440, step: 10, u: "px" },
            { k: "performanceHeight", l: qsTr("Height"), h: qsTr("Auto fits the cards."), t: "slider", from: 360, to: 1080, step: 20, u: "px", auto: qsTr("Auto"), rest: 720 } ] },
        { icon: "visibility", title: qsTr("What it shows"), summary: qsTr("Choose the monitors"), custom: "", rows: [
            { k: "perfShowCpu", l: qsTr("Processor"), h: "" },
            { k: "perfShowGpu", l: qsTr("Graphics"), h: qsTr("Only if a GPU is detected.") },
            { k: "perfShowRam", l: qsTr("Memory"), h: "" },
            { k: "perfShowNet", l: qsTr("Network"), h: "" },
            { k: "perfShowSession", l: qsTr("Uptime and session data"), h: "" },
            { k: "perfPercent", l: qsTr("Percentages"), h: qsTr("The % badge on each card.") },
            { k: "perfSubtext", l: qsTr("Extra details"), h: qsTr("Speed, temperature and sizes.") },
            { k: "perfCores", l: qsTr("Per-core load"), h: qsTr("On the Details tab.") } ] },
        { icon: "show_chart", title: qsTr("Graphs"), summary: qsTr("Style, height and history"), custom: "", rows: [
            { k: "perfGraphs", l: qsTr("Show graphs"), h: qsTr("Turn off for a compact list.") },
            { k: "perfGraphStyle", l: qsTr("Graph style"), h: "", c: [{ value: "area", label: qsTr("Area") }, { value: "line", label: qsTr("Line") }, { value: "bars", label: qsTr("Bars") }] },
            { k: "perfGraphHeight", l: qsTr("Card height"), h: "", c: [{ value: 76, label: qsTr("Short") }, { value: 92, label: qsTr("Normal") }, { value: 124, label: qsTr("Tall") }] },
            { k: "perfSamples", l: qsTr("History"), h: qsTr("Samples kept on screen."), c: [{ value: 16, label: qsTr("16") }, { value: 32, label: qsTr("32") }, { value: 64, label: qsTr("64") }] },
            { k: "perfLoadColors", l: qsTr("Load colors"), h: qsTr("Warn when usage is high.") },
            { k: "perfDefaultTab", l: qsTr("Opens on"), h: "", c: [{ value: "last", label: qsTr("Last used") }, { value: "overview", label: qsTr("Overview") }, { value: "details", label: qsTr("Details") }] } ] },
        { icon: "tune", title: qsTr("Behavior"), summary: qsTr("Shortcut, trigger and refresh rate"), custom: "", rows: [
            { k: "performanceHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Opens or closes it from the keyboard."), t: "hotkey" },
            { k: "performanceEdgeScreen", l: qsTr("Edge trigger screen"), h: "", c: [{ value: "all", label: qsTr("All") }, { value: "primary", label: qsTr("Primary") }, { value: "none", label: qsTr("None") }] },
            { k: "performanceIntervalMs", l: qsTr("Refresh every"), h: "", t: "slider", from: 1000, to: 4000, step: 250, u: "s" } ] } ],
        hotcorners: [
        { icon: "open_with", title: qsTr("Shortcut"), summary: qsTr("Turn the corners on or off"), custom: "", rows: [
            { k: "hotCornersHotkey", l: qsTr("Toggle hotkey"), h: qsTr("Turns Hot Corners on or off."), t: "hotkey" } ] },
        { icon: "ads_click", title: qsTr("Actions"), summary: qsTr("What scrolling each corner changes"), custom: "", rows: [
            { k: "hotCornersLeftAction", l: qsTr("Left corner"), h: "", t: "dropdown", o: win.cornerActions },
            { k: "hotCornersLeftShiftAction", l: qsTr("Left corner + Shift"), h: "", t: "dropdown", o: win.cornerActions },
            { k: "hotCornersRightAction", l: qsTr("Right corner"), h: "", t: "dropdown", o: win.cornerActions },
            { k: "hotCornersRightShiftAction", l: qsTr("Right corner + Shift"), h: "", t: "dropdown", o: win.cornerActions },
            { k: "hotCornersPauseFullscreen", l: qsTr("Pause in fullscreen"), h: qsTr("Off during games, videos and presentations.") },
            { k: "hotCornersShowOsd", l: qsTr("Confirmation pill"), h: qsTr("Show the new level.") },
            { k: "hotCornersInvertWheel", l: qsTr("Invert scrolling"), h: "" },
            { k: "hotCornersVolumeStep", l: qsTr("Volume step"), h: "", t: "slider", from: 1, to: 15, step: 1, u: "%" },
            { k: "hotCornersBrightnessStep", l: qsTr("Brightness step"), h: "", t: "slider", from: 1, to: 20, step: 1, u: "%" },
            { k: "hotCornersWidth", l: qsTr("Corner width"), h: "", t: "slider", from: 8, to: 32, step: 1, u: "px" },
            { k: "hotCornersHeight", l: qsTr("Corner height"), h: "", t: "slider", from: 8, to: 32, step: 1, u: "px" } ] } ]
    })
    readonly property var cornerActions: [
        { value: "brightness", label: qsTr("Brightness"), icon: "brightness_6", hint: qsTr("Raise or lower it") },
        { value: "volume", label: qsTr("Volume"), icon: "volume_up", hint: qsTr("Raise or lower it") },
        { value: "media", label: qsTr("Tracks"), icon: "skip_next", hint: qsTr("Previous or next track") },
        { value: "device", label: qsTr("Audio output"), icon: "speaker", hint: qsTr("Cycle through devices") },
        { value: "workspace", label: qsTr("Workspaces"), icon: "view_carousel", hint: qsTr("Komorebi or GlazeWM") },
        { value: "off", label: qsTr("Off"), icon: "block", hint: qsTr("Do nothing") }
    ]
    readonly property var searchIndex: {
        const out = []
        for (const id in pages)
            for (const card of pages[id]) {
                if (card.custom === "zones")
                    out.push({ page: id, section: card.title, label: card.title, keys: "time zone" })
                if (card.custom === "tiles")
                    out.push({ page: id, section: card.title, label: card.title, keys: "night light theme microphone snip do not disturb order" })
                if (card.custom === "muted")
                    out.push({ page: id, section: card.title, label: qsTr("Muted apps"), keys: "unmute notifications" })
                if (card.custom === "arrange")
                    out.push({ page: id, section: card.title, label: qsTr("Widgets"), keys: "order move position drag group tray add remove" })
                for (const row of card.rows) {
                    const isSwitch = !row.t && !row.c
                    out.push({ page: id, section: card.title, label: row.l, keys: row.h + " " + row.k, key: isSwitch ? row.k : "" })
                }
            }
        return out.concat([
            { page: "general", card: "", label: qsTr("Setup wizard"), keys: "welcome tour" },
            { page: "general", card: "", label: qsTr("Restore default settings"), keys: "reset" },
            { page: "appearance", card: "", label: qsTr("Theme and accent color"), keys: "dark light colour" },
            { page: "appearance", card: "", label: qsTr("Surface opacity"), keys: "transparent blur" },
            { page: "appearance", card: "", label: qsTr("Text and icon size"), keys: "font popup corner" },
            { page: "appearance", card: "", label: qsTr("Animation speed and reduce motion"), keys: "smooth" },
            { page: "about", card: "", label: qsTr("Version and release notes"), keys: "license" }
        ])
    }
    readonly property var searchHits: {
        const q = searchText.trim().toLowerCase()
        return q === "" ? [] : searchIndex.filter(e => (e.label + " " + e.keys).toLowerCase().includes(q)).slice(0, 8)
    }

    function settingValue(key: string): bool {
        return readSetting(key) === true
    }
    function readSetting(key: string): var {
        if (key === "barPosition")
            return widgetSlot(currentPage)
        if (key.startsWith("section:"))
            return ControlBus.controlCenterHiddenSections.indexOf(key.slice(8)) === -1
        return key in ControlBus.prefs ? ControlBus.prefs[key] : ControlBus[key]
    }
    function putSetting(key: string, value: var): void {
        if (key === "barPosition")
            setWidgetPosition(currentPage, value)
        else if (key.startsWith("section:")) {
            if (value !== readSetting(key))
                ControlBus.toggleSection(key.slice(8))
        }
        else if (key === "batteryLowThreshold")
            ControlBus.setBatteryLowThreshold(value)
        else if (key === "batteryCriticalThreshold")
            ControlBus.setBatteryCriticalThreshold(value)
        else if (key in ControlBus.prefs)
            ControlBus.setPref(key, value)
        else
            ControlBus.setSetting(key, value)
    }
    function definitionFor(id: string): var {
        return widgetDefinition(id) || ({ barlayout: barDef, controlcenter: controlCenterWidgetDef, notestodo: notesTodoWidgetDef, performance: performanceWidgetDef, hotcorners: hotCornersWidgetDef })[id] || null
    }

    readonly property var barDef: ({ id: "barlayout", label: qsTr("Bar"), subtitle: qsTr("Shape, spacing and arrangement of the bar."), enabledKey: "" })

    function groupOf(page: string): string {
        if (page === "barlayout")
            return qsTr("General")
        return ["controlcenter", "notestodo", "performance", "hotcorners"].includes(page) ? qsTr("Edge and drawers") : qsTr("Widgets")
    }

    function formatValue(row: var, v: var): string {
        if (row.zero !== undefined && v === 0)
            return row.zero
        if (row.u === "s")
            return qsTr("%1 s").arg(Number((v / 1000).toFixed(2)))
        if (row.u === "offset")
            return qsTr("%1 ms").arg((v > 0 ? "+" : "") + Math.round(v))
        if (row.u === "%")
            return Math.round(v) + "%"
        return row.u ? `${Math.round(v)} ${row.u}` : String(Math.round(v))
    }

    // Why a shortcut may not fire, or ""
    function hotkeyNote(key: string): string {
        const keys = ControlBus[key]
        if (!keys)
            return ""
        const other = ControlBus.hotkeyOwner(key, keys)
        if (other)
            return qsTr("Also used by %1, so both will open.").arg(other)
        return HotkeyHub.refused[key] ? qsTr("Windows or another app already uses this. Pick another.") : ""
    }

    function reveal(item: Item): void {
        const y = item.mapToItem(pageBody, 0, 0).y - 14
        settingsFlickable.contentY = Math.max(0, Math.min(y, settingsFlickable.contentHeight - settingsFlickable.height))
    }

    function goTo(entry: var): void {
        currentPage = entry.page
        revealSection = entry.section || ""
        settingsFlickable.contentY = 0
        searchText = ""
    }

    readonly property var navPages: [
        { group: qsTr("General"), id: "general", icon: "home", label: qsTr("Home") },
        { id: "appearance", icon: "palette", label: qsTr("Appearance") },
        { id: "barlayout", icon: "call_to_action", label: qsTr("Bar") },
        { group: qsTr("Widgets"), id: "clock", icon: "schedule", label: qsTr("Clock") },
        { id: "weather", icon: "partly_cloudy_day", label: qsTr("Weather") },
        { id: "media", icon: "music_note", label: qsTr("Media") },
        { id: "workspaces", icon: "grid_view", label: qsTr("Workspaces") },
        { id: "battery", icon: "battery_full", label: qsTr("Battery") },
        { id: "statuspill", icon: "wifi", label: qsTr("Connectivity") },
        { id: "systray", icon: "apps", label: qsTr("System Tray") },
        { id: "wallpapers", icon: "wallpaper", label: qsTr("Wallpapers") },
        { id: "activewindow", icon: "web_asset", label: qsTr("Active Window") },
        { group: qsTr("Edge and drawers"), id: "controlcenter", icon: "tune", label: qsTr("Control Center") },
        { id: "notestodo", icon: "sticky_note_2", label: qsTr("Notes & Todo") },
        { id: "performance", icon: "monitoring", label: qsTr("Performance") },
        { id: "hotcorners", icon: "ads_click", label: qsTr("Hot Corners") },
        { group: qsTr("Help"), id: "about", icon: "info", label: qsTr("About") }
    ]

    // Bar widget switches and panel assignments. defaultSlot mirrors
    // config.yaml, so an empty position map matches the shipped bar.
    readonly property var barWidgetDefs: [
        { id: "workspaces", icon: "grid_view", label: qsTr("Workspaces"), subtitle: qsTr("Komorebi and GlazeWM workspaces, icons and layout switcher."), enabledKey: "ksEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "weather", icon: "partly_cloudy_day", label: qsTr("Weather"), subtitle: qsTr("Current conditions and the forecast."), enabledKey: "weatherEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "clock", icon: "schedule", label: qsTr("Clock"), subtitle: qsTr("Time, date, world clocks and calendar."), enabledKey: "clockEnabled", defaultSlot: "left", defaultEnabled: true },
        { id: "media", icon: "music_note", label: qsTr("Media"), subtitle: qsTr("Playback controls, visualizers, and synced lyrics."), enabledKey: "mediaEnabled", defaultSlot: "center", defaultEnabled: true },
        { id: "systray", icon: "apps", label: qsTr("System Tray"), subtitle: qsTr("Pinned and overflow tray icons."), enabledKey: "systrayEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "battery", icon: "battery_charging_full", label: qsTr("Battery"), subtitle: qsTr("Battery level, charging status, and low-battery alerts."), enabledKey: "batteryEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "statuspill", icon: "wifi", label: qsTr("Connectivity Pill"), subtitle: qsTr("Wi-Fi, Bluetooth and volume indicator."), enabledKey: "controlCenterPillEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "wallpapers", icon: "wallpaper", label: qsTr("Wallpapers"), subtitle: qsTr("Wallpaper picker, transitions, and automatic colors."), enabledKey: "wallpapersEnabled", defaultSlot: "right", defaultEnabled: true },
        { id: "activewindow", icon: "web_asset", label: qsTr("Active Window"), subtitle: qsTr("Optional focused-window pill with a hover preview."), enabledKey: "activeWindowEnabled", defaultSlot: "left", defaultEnabled: false }
    ]

    readonly property var controlCenterWidgetDef: ({
        id: "controlcenter",
        icon: "tune",
        label: qsTr("Control Center"),
        subtitle: qsTr("Right-edge quick settings, focus timers and notifications."),
        enabledKey: "controlCenterEnabled"
    })

    readonly property var notesTodoWidgetDef: ({
        id: "notestodo",
        icon: "sticky_note_2",
        label: qsTr("Notes & Todo"),
        subtitle: qsTr("Left-edge notes, tasks, priorities and calendar sync."),
        enabledKey: "notesTodoEnabled"
    })

    readonly property var performanceWidgetDef: ({
        id: "performance",
        icon: "monitoring",
        label: qsTr("Performance Monitor"),
        subtitle: qsTr("Left-edge CPU, GPU, memory and network monitor."),
        enabledKey: "performanceEnabled"
    })

    readonly property var hotCornersWidgetDef: ({
        id: "hotcorners",
        icon: "ads_click",
        label: qsTr("Hot Corners"),
        subtitle: qsTr("Scroll or Shift+scroll in a top corner."),
        enabledKey: "hotCornersEnabled"
    })

    function widgetDefinition(widgetName: string): var {
        return barWidgetDefs.find(widget => widget.id === widgetName) || null
    }

    function widgetIsEnabled(widget: var): bool {
        if (widget === null)
            return false
        return (widget.enabledKey in ControlBus.prefs ? ControlBus.prefs[widget.enabledKey] : ControlBus[widget.enabledKey]) === true
    }

    function setWidgetEnabled(widget: var, value: bool): void {
        if (widget.enabledKey in ControlBus.prefs)
            ControlBus.setPref(widget.enabledKey, value)
        else
            ControlBus.setSetting(widget.enabledKey, value)
    }

    // Widgets per bar zone, in bar order; "off" is the tray
    function widgetZones(): var {
        const usual = ["workspaces", "weather", "clock", "activewindow", "media", "systray", "battery", "statuspill", "wallpapers"]
        const order = ControlBus.barWidgetOrder.length ? Array.from(ControlBus.barWidgetOrder) : usual
        const rank = id => order.indexOf(id) < 0 ? order.length + usual.indexOf(id) : order.indexOf(id)
        const zones = { left: [], center: [], right: [], off: [] }
        for (const widget of barWidgetDefs.slice().sort((a, b) => rank(a.id) - rank(b.id)))
            zones[widgetIsEnabled(widget) ? widgetSlot(widget.id) : "off"].push(widget.id)
        return zones
    }
    function applyWidgetZones(zones: var, groups: var): void {
        const positions = Object.assign({}, ControlBus.barWidgetPositions)
        for (const slot of ["left", "center", "right"])
            for (const id of zones[slot])
                positions[id] = slot
        ControlBus.setSetting("barWidgetOrder", zones.left.concat(zones.center, zones.right, zones.off))
        ControlBus.setSetting("barWidgetPositions", positions)
        ControlBus.setSetting("barWidgetGroups", groups)
        for (const widget of barWidgetDefs) {
            const on = !zones.off.includes(widget.id)
            if (on !== widgetIsEnabled(widget))
                setWidgetEnabled(widget, on)
        }
    }

    function widgetSlot(widgetName: string): string {
        const widget = widgetDefinition(widgetName)
        if (!widget)
            return "left"
        const positions = ControlBus.barWidgetPositions || ({})
        const saved = positions[widgetName]
        return ["left", "center", "right"].includes(saved) ? saved : widget.defaultSlot
    }

    function setWidgetPosition(widgetName: string, slotName: string): void {
        if (!widgetDefinition(widgetName) || !["left", "center", "right"].includes(slotName))
            return
        const next = Object.assign({}, ControlBus.barWidgetPositions || ({}))
        next[widgetName] = slotName
        ControlBus.setSetting("barWidgetPositions", next)
    }

    function openPage(page: string) {
        if (page && page.length > 0)
            currentPage = page === "widgets" ? "clock" : page
        statusBanner = ""
        searchError = ""
        searchResults = []
        checkAutostart()
        if (visible && !closing) {
            raise()
            requestActivate()
            return
        }
        placeWindow()
        closing = false
        closeAnim.stop()
        ControlBus.settingsOpen = true
        show()
        raise()
        requestActivate()
        openAnim.restart()
    }

    function closeSettings() {
        if (!visible || closing)
            return
        saveSize()
        closing = true
        HotkeyHub.paused = false
        openAnim.stop()
        closeAnim.restart()
    }

    onCurrentPageChanged: {
        pageEnter.restart()
        if (settingsFlickable)
            settingsFlickable.contentY = 0
    }

    NumberAnimation {
        id: openAnim
        target: win
        property: "animProgress"
        from: 0
        to: 1
        duration: ControlBus.motionSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: ControlBus.motionSpatialCurve
    }

    SequentialAnimation {
        id: closeAnim
        NumberAnimation {
            target: win
            property: "animProgress"
            to: 0
            duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ControlBus.motionFadeOutCurve
        }
        ScriptAction {
            script: {
                win.closing = false
                win.hide()
                ControlBus.settingsOpen = false
            }
        }
    }

    function checkAutostart() {
        autostartChecker.run()
    }

    function toggleAutostart(enable: bool) {
        if (autostartBusy)
            return
        autostartBusy = true
        const action = enable ? "enable-autostart" : "disable-autostart"
        autostartToggler.command = [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            `$y = (Get-Command yasbc.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1); if (-not $y) { $y = 'C:\\Program Files\\YASB\\yasbc.exe' }; if (Test-Path -LiteralPath $y) { & $y ${action} }`
        ]
        autostartToggler.run()
    }

    function searchCity(query: string) {
        const trimmed = (query || "").trim()
        if (trimmed.length < 2) {
            searchError = qsTr("Please enter at least 2 characters.")
            searchResults = []
            return
        }
        if (!ControlBus.isOnline) {
            searchError = qsTr("You're offline. Check your connection and try again.")
            searchResults = []
            return
        }
        searchingCity = true
        searchError = ""
        searchResults = []

        const req = new XMLHttpRequest()
        req.timeout = 10000
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE)
                return
            searchingCity = false
            if (req.status !== 200) {
                searchError = qsTr("Unable to reach weather geocoding service.")
                return
            }
            try {
                const json = JSON.parse(req.responseText)
                const list = json && json.results ? json.results : []
                if (list.length === 0) {
                    searchError = qsTr("No matching cities found for \"%1\".").arg(trimmed)
                    return
                }
                searchResults = list.map(item => {
                    const parts = [item.name]
                    if (item.admin1 && item.admin1 !== item.name)
                        parts.push(item.admin1)
                    if (item.country)
                        parts.push(item.country)
                    return {
                        label: parts.join(", "),
                        lat: item.latitude,
                        lon: item.longitude
                    }
                })
            } catch (e) {
                searchError = qsTr("Failed to parse location results.")
            }
        }
        req.open("GET", `https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(trimmed)}&count=5&language=en&format=json`)
        req.send()
    }

    function addTimeZone() {
        const zone = timeZoneInput.trim()
        const label = timeZoneLabelInput.trim()
        if (!zone || !(zone === "UTC" || /^[A-Za-z_+-]+(?:\/[A-Za-z0-9_+-]+)+$/.test(zone))) {
            statusBanner = qsTr("Enter a valid IANA time zone, such as Asia/Tokyo.")
            return
        }
        ControlBus.addClockTimeZone(zone, label)
        timeZoneInput = ""
        timeZoneLabelInput = ""
        statusBanner = qsTr("Time zone added")
    }

    Process {
        id: autostartChecker
        format: "text"
        command: [
            "powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            "if (Get-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run' -Name 'YASB' -ErrorAction SilentlyContinue) { '1' } else { '0' }"
        ]
        onFinished: win.autostartEnabled = (String(output).trim() === "1")
    }

    Process {
        id: autostartToggler
        format: "text"
        onFinished: {
            win.autostartBusy = false
            win.checkAutostart()
        }
        onFailed: win.autostartBusy = false
    }

    Process {
        id: folderPicker
        format: "text"
        timeout: 600000
        command: [
            "powershell", "-NoProfile", "-STA", "-WindowStyle", "Hidden", "-Command",
            "Add-Type -AssemblyName System.Windows.Forms;" +
            "$d = New-Object System.Windows.Forms.FolderBrowserDialog;" +
            "$d.Description = 'Select Wallpaper Folder';" +
            "if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $d.SelectedPath }"
        ]
        onFinished: {
            const p = String(output).trim()
            if (p.length > 0) {
                ControlBus.setSetting("wallpaperFolder", p)
            }
        }
    }

    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    width: 1180
    height: 872
    onWidthChanged: if (visible && !closing) sizeSaver.restart()
    onHeightChanged: if (visible && !closing) sizeSaver.restart()

    // Size and position are set once on opening. A binding here would snap the
    // window back whenever a popup changes the target screen.
    function placeWindow(): void {
        const area = ControlBus.resolveScreenRect(Screen)
        width = Math.max(minimumWidth, Math.min(ControlBus.settingsWidth || 1180, area.width - 40))
        height = Math.max(minimumHeight, Math.min(ControlBus.settingsHeight || 872, area.height - 40))
        x = Math.round(area.virtualX + (area.width - width) / 2)
        y = Math.round(area.virtualY + (area.height - height) / 2)
    }
    function saveSize(): void {
        sizeSaver.stop()
        if (width !== ControlBus.settingsWidth)
            ControlBus.setSetting("settingsWidth", width)
        if (height !== ControlBus.settingsHeight)
            ControlBus.setSetting("settingsHeight", height)
    }
    // Frees the Search button if the city lookup never answers
    Timer {
        interval: 12000
        running: win.searchingCity
        onTriggered: {
            win.searchingCity = false
            win.searchError = qsTr("Unable to reach weather geocoding service.")
        }
    }

    Timer { id: sizeSaver; interval: 500; onTriggered: win.saveSize() }

    property string revealSection: ""
    minimumWidth: 900
    minimumHeight: 600
    title: qsTr("SimplyBar Settings")

    Shortcut { sequence: "Ctrl+K"; onActivated: { searchField.forceActiveFocus(); searchField.selectAll() } }

    component Card: Rectangle {
        radius: 14
        color: win.theme.colors.card
        border.width: 1
        border.color: win.theme.colors.cardBorder
    }

    component ToggleRow: RowLayout {
        id: trow
        property string title: ""
        property string subtitle: ""
        property bool checked: false
        signal toggled(bool value)

        Layout.fillWidth: true
        spacing: 12

        Column {
            Layout.fillWidth: true
            spacing: 2

            Text {
                width: parent.width
                text: trow.title
                color: win.theme.colors.text
                font.family: win.theme.popup.font.family
                font.pixelSize: 13
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                visible: trow.subtitle !== ""
                wrapMode: Text.WordWrap
                text: trow.subtitle
                color: win.theme.colors.textSecondary
                font.family: win.theme.popup.font.family
                font.pixelSize: 11
            }
        }

        Rectangle {
            Layout.preferredWidth: 42
            Layout.preferredHeight: 24
            radius: 12
            color: trow.checked ? win.theme.colors.accent : win.theme.colors.control
            border.width: 1
            border.color: trow.checked ? win.theme.colors.accent : win.theme.colors.controlBorder
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

            Rectangle {
                x: trow.checked ? parent.width - width - 3 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                radius: 9
                color: trow.checked ? win.theme.colors.textOnAccent : win.theme.colors.text
                Behavior on x { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: trow.toggled(!trow.checked)
            }
        }
    }

    component PillButton: Rectangle {
        id: pbtn
        property string text: ""
        property bool primary: false
        signal clicked()

        implicitWidth: Math.max(76, pLbl.implicitWidth + 24)
        implicitHeight: 32
        radius: 8
        color: primary
            ? (pMouse.pressed ? Qt.alpha(win.theme.colors.accent, 0.85) : pMouse.containsMouse ? Qt.alpha(win.theme.colors.accent, 0.92) : win.theme.colors.accent)
            : (pMouse.pressed ? win.theme.colors.controlPressed : pMouse.containsMouse ? win.theme.colors.controlHover : win.theme.colors.control)
        border.width: primary ? 0 : 1
        border.color: win.theme.colors.controlBorder

        Text {
            id: pLbl
            anchors.centerIn: parent
            text: pbtn.text
            color: pbtn.primary ? win.theme.colors.textOnAccent : win.theme.colors.text
            font.family: win.theme.popup.font.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: pMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pbtn.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Qt.alpha(win.theme.colors.background, ControlBus.surfaceOpacity)
        border.width: 1
        border.color: win.theme.colors.border
        opacity: win.animProgress
        scale: 0.95 + 0.05 * win.animProgress
        transformOrigin: Item.Center

        Behavior on color { ColorAnimation { duration: ControlBus.ms(240) } }

        // Search results
        Rectangle {
            z: 10
            x: 268; y: 64
            width: parent.width - 324
            height: Math.min(parent.height - 76, Math.max(80, 44 + win.searchHits.length * 58))
            clip: true
            visible: win.searchText.trim() !== ""
            radius: 14
            color: Qt.tint(win.theme.colors.background, win.theme.colors.card)
            border.width: 1
            border.color: Qt.alpha(win.theme.colors.accent, 0.3)
            MouseArea { anchors.fill: parent; hoverEnabled: true }

            Text { x: 18; y: 12; text: win.searchHits.length === 0 ? qsTr("No matching settings") : win.searchHits.length === 1 ? qsTr("1 result") : qsTr("%1 results").arg(win.searchHits.length); color: win.theme.colors.textTertiary; font.family: win.theme.popup.font.family; font.pixelSize: 12; font.weight: Font.DemiBold }

            Column {
                x: 8; y: 36
                width: parent.width - 16
                Repeater {
                    model: win.searchHits
                    delegate: Rectangle {
                        id: hit
                        required property var modelData
                        required property int index
                        readonly property var nav: win.navPages.find(n => n.id === modelData.page)
                        width: parent.width
                        height: 58
                        radius: 10
                        color: win.hitIndex === index ? win.theme.colors.selected : "transparent"

                        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: win.hitIndex = hit.index; onClicked: win.goTo(hit.modelData) }
                        SbGlyph { x: 14; anchors.verticalCenter: parent.verticalCenter; theme: win.theme; text: hit.nav ? hit.nav.icon : "widgets"; font.pixelSize: 18; color: win.theme.colors.accent }
                        Column {
                            x: 48
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text { text: hit.modelData.label; color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 14 }
                            Text {
                                text: (win.pages[hit.modelData.page] ? [win.groupOf(hit.modelData.page)] : []).concat(hit.nav ? hit.nav.label : [], hit.modelData.section || []).join(" › ")
                                color: win.theme.colors.textTertiary; font.family: win.theme.popup.font.family; font.pixelSize: 12
                            }
                        }
                        SbPillSwitch {
                            visible: !!hit.modelData.key
                            anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                            theme: win.theme
                            checked: !!hit.modelData.key && win.settingValue(hit.modelData.key)
                            onToggled: win.putSetting(hit.modelData.key, checked)
                        }
                        SbGlyph { visible: !hit.modelData.key; anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter; theme: win.theme; text: "arrow_forward"; font.pixelSize: 18; color: win.theme.colors.textSecondary }
                    }
                }
            }
        }

        // Close
        Rectangle {
            z: 11
            anchors.right: parent.right; anchors.rightMargin: 15
            y: 20
            width: 32; height: 32; radius: 9
            color: closeArea.containsMouse ? win.theme.colors.backgroundSecondary : "transparent"
            SbGlyph { anchors.centerIn: parent; theme: win.theme; text: "close"; font.pixelSize: 18 }
            MouseArea { id: closeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.closeSettings() }
        }

        // Drag any corner to resize
        Repeater {
            model: [Qt.TopEdge | Qt.LeftEdge, Qt.TopEdge | Qt.RightEdge, Qt.BottomEdge | Qt.LeftEdge, Qt.BottomEdge | Qt.RightEdge]
            delegate: MouseArea {
                required property int modelData
                readonly property bool atRight: (modelData & Qt.RightEdge) !== 0
                readonly property bool atBottom: (modelData & Qt.BottomEdge) !== 0
                z: 20
                width: atRight && !atBottom ? 10 : 18
                height: width
                x: atRight ? parent.width - width : 0
                y: atBottom ? parent.height - height : 0
                cursorShape: atRight === atBottom ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                onPressed: win.startSystemResize(modelData)
            }
        }
        SbGlyph { z: 19; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 3; theme: win.theme; text: "south_east"; font.pixelSize: 11; color: win.theme.colors.textTertiary }

        // Status messages
        Text {
            z: 11
            anchors.right: parent.right; anchors.rightMargin: 28
            anchors.bottom: parent.bottom; anchors.bottomMargin: 8
            text: win.statusBanner
            color: win.theme.colors.accent
            font.family: win.theme.popup.font.family
            font.pixelSize: 12
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Sidebar
            Rectangle {
                Layout.preferredWidth: 240
                Layout.fillHeight: true
                color: win.theme.colors.backgroundSecondary
                radius: 20

                DragHandler { target: null; onActiveChanged: if (active) win.startSystemMove() }

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 12
                    clip: true
                    contentHeight: navColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }

                    Column {
                        id: navColumn
                        width: parent.width

                        Text {
                            leftPadding: 10
                            topPadding: 4
                            bottomPadding: 4
                            text: "SimplyBar"
                            color: win.theme.colors.text
                            font.family: win.theme.popup.font.family
                            font.pixelSize: 18
                            font.weight: Font.Bold
                        }

                        Repeater {
                            model: win.navPages
                            delegate: Column {
                                id: nav
                                required property var modelData
                                readonly property bool active: win.currentPage === modelData.id
                                width: navColumn.width
                                bottomPadding: 1

                                Text {
                                    visible: !!nav.modelData.group
                                    leftPadding: 10
                                    topPadding: 8
                                    bottomPadding: 6
                                    text: nav.modelData.group || ""
                                    color: win.theme.colors.textTertiary
                                    font.family: win.theme.popup.font.family
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                                Rectangle {
                                    width: parent.width
                                    height: 32
                                    radius: 9
                                    color: nav.active ? win.theme.colors.selected : navMouse.containsMouse ? win.theme.colors.hover : "transparent"

                                    Rectangle { visible: nav.active; width: 3; height: 20; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: win.theme.colors.accent }
                                    SbGlyph { x: 12; anchors.verticalCenter: parent.verticalCenter; theme: win.theme; text: nav.modelData.icon; font.pixelSize: 18; color: nav.active ? win.theme.colors.accent : win.theme.colors.textSecondary }
                                    Text { x: 42; anchors.verticalCenter: parent.verticalCenter; text: nav.modelData.label; color: nav.active ? win.theme.colors.text : win.theme.colors.textSecondary; font.family: win.theme.popup.font.family; font.pixelSize: 13 }
                                    MouseArea {
                                        id: navMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            win.currentPage = nav.modelData.id
                                            settingsFlickable.contentY = 0
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Content Area
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Search bar
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 62
                    DragHandler { target: null; onActiveChanged: if (active) win.startSystemMove() }

                    TextField {
                        id: searchField
                        x: 28; y: 18
                        width: parent.width - 84
                        height: 40
                        leftPadding: 42
                        placeholderText: qsTr("Search settings, for example “hide date”")
                        placeholderTextColor: win.theme.colors.textTertiary
                        color: win.theme.colors.text
                        font.family: win.theme.popup.font.family
                        font.pixelSize: 13
                        verticalAlignment: TextInput.AlignVCenter
                        text: win.searchText
                        onTextEdited: win.searchText = text
                        onAccepted: if (win.searchHits.length > 0) win.goTo(win.searchHits[win.hitIndex])
                        Keys.onDownPressed: win.hitIndex = Math.min(win.hitIndex + 1, win.searchHits.length - 1)
                        Keys.onUpPressed: win.hitIndex = Math.max(win.hitIndex - 1, 0)
                        Keys.onEscapePressed: if (text !== "") win.searchText = ""; else win.closeSettings()
                        background: Rectangle { radius: 12; color: win.theme.colors.card; border.width: 1; border.color: searchField.activeFocus ? win.theme.colors.accent : win.theme.colors.cardBorder }

                        SbGlyph { x: 14; anchors.verticalCenter: parent.verticalCenter; theme: win.theme; text: "search"; font.pixelSize: 18; color: win.theme.colors.textTertiary }
                        Rectangle {
                            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                            width: 52; height: 22; radius: 6
                            color: win.theme.colors.control
                            Text { anchors.centerIn: parent; text: "Ctrl K"; color: win.theme.colors.textTertiary; font.family: win.theme.popup.font.family; font.pixelSize: 11 }
                        }
                    }
                }

                // Scrollable page body
                Flickable {
                    id: settingsFlickable
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    Layout.topMargin: 6
                    contentHeight: pageBody.implicitHeight + 24
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    Item {
                        id: pageBody
                        width: parent.width - 56
                        x: 28
                        height: implicitHeight
                        implicitHeight: win.currentPage === "general" ? generalPage.implicitHeight
                            : win.currentPage === "appearance" ? appearancePage.implicitHeight
                            : win.pages[win.currentPage] ? widgetPage.implicitHeight
                            : aboutPage.implicitHeight

                        ParallelAnimation {
                            id: pageEnter
                            NumberAnimation { target: widgetPage; property: "opacity"; from: 0; to: 1; duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pageShift; property: "y"; from: 8; to: 0; duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve }
                        }

                        // ONE PAGE PER WIDGET, ALSO THE BAR AND CONTROL CENTER
                        ColumnLayout {
                            id: widgetPage
                            readonly property var cards: win.pages[win.currentPage] || []
                            readonly property var def: win.definitionFor(win.currentPage)
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            visible: def !== null
                            spacing: 10
                            transform: Translate { id: pageShift }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.bottomMargin: 6
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text { text: widgetPage.def?.label ?? ""; color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 26; font.weight: Font.Bold }
                                    Text { text: widgetPage.def?.subtitle ?? ""; color: win.theme.colors.textTertiary; font.family: win.theme.popup.font.family; font.pixelSize: 13 }
                                }
                                Text { visible: !!widgetPage.def?.enabledKey && !widgetPage.def.defaultSlot; text: win.widgetIsEnabled(widgetPage.def) ? qsTr("On") : qsTr("Off"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 13 }
                                SbPillSwitch { visible: !!widgetPage.def?.enabledKey && !widgetPage.def.defaultSlot; theme: win.theme; checked: win.widgetIsEnabled(widgetPage.def); onToggled: { win.setWidgetEnabled(widgetPage.def, checked); checked = Qt.binding(() => win.widgetIsEnabled(widgetPage.def)) } }
                            }
                            Repeater {
                                model: widgetPage.cards
                                delegate: SbCard {
                                    id: group
                                    required property var modelData
                                    required property int index
                                    theme: win.theme
                                    Timer { id: scrollTo; interval: 120; onTriggered: win.reveal(group) }
                                    function revealIfAsked(): void {
                                        if (win.revealSection !== modelData.title)
                                            return
                                        open = true
                                        win.revealSection = ""
                                        scrollTo.restart()
                                    }
                                    Component.onCompleted: revealIfAsked()
                                    Connections { target: win; function onRevealSectionChanged() { group.revealIfAsked() } }
                                    icon: modelData.icon; title: modelData.title; summary: modelData.summary

                                    Repeater {
                                        model: group.modelData.rows
                                        delegate: SbRow {
                                            id: opt
                                            required property var modelData
                                            readonly property var current: win.readSetting(modelData.k)
                                            readonly property string note: modelData.t === "hotkey" ? win.hotkeyNote(modelData.k) : ""
                                            readonly property bool isAuto: modelData.auto !== undefined && current <= 0
                                            visible: !modelData.dep || win.readSetting(modelData.dep) === (modelData.eq ?? true)
                                            theme: win.theme
                                            title: modelData.l
                                            hint: note || modelData.h
                                            choices: modelData.c ?? (modelData.t === "position" ? [{ value: "left", label: qsTr("Left") }, { value: "center", label: qsTr("Center") }, { value: "right", label: qsTr("Right") }] : [])
                                            toggle: !modelData.c && !modelData.t
                                            value: current
                                            onPicked: v => win.putSetting(modelData.k, v)

                                            Text {
                                                visible: opt.modelData.t === "slider"
                                                text: !visible ? "" : opt.isAuto ? opt.modelData.auto : win.formatValue(opt.modelData, opt.current)
                                                horizontalAlignment: Text.AlignRight
                                                Layout.preferredWidth: 64
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 12
                                                font.features: { "tnum": 1 }
                                            }
                                            Loader {
                                                active: opt.modelData.t === "slider"; visible: active
                                                sourceComponent: SbSlider {
                                                    theme: win.theme
                                                    implicitWidth: 200
                                                    from: opt.modelData.from; to: opt.modelData.to; stepSize: opt.modelData.step
                                                    value: opt.isAuto ? opt.modelData.rest : opt.current
                                                    format: v => opt.isAuto ? opt.modelData.auto : win.formatValue(opt.modelData, v)
                                                    onMoved: v => win.putSetting(opt.modelData.k, Math.round(v))
                                                }
                                            }
                                            PillButton {
                                                visible: opt.modelData.auto !== undefined && !opt.isAuto
                                                text: opt.modelData.auto ?? ""
                                                onClicked: win.putSetting(opt.modelData.k, 0)
                                            }
                                            Loader {
                                                active: opt.modelData.t === "dropdown"; visible: active
                                                sourceComponent: SbDropdown {
                                                    theme: win.theme
                                                    options: opt.modelData.o
                                                    value: opt.current
                                                    onPicked: v => win.putSetting(opt.modelData.k, v)
                                                }
                                            }
                                            Loader {
                                                active: opt.modelData.t === "text"; visible: active
                                                sourceComponent: TextField {
                                                    implicitWidth: 320
                                                    text: opt.current
                                                    onTextChanged: if (!activeFocus) cursorPosition = 0
                                                    Component.onCompleted: cursorPosition = 0
                                                    color: win.theme.colors.text
                                                    background: Rectangle { radius: 8; color: win.theme.colors.control }
                                                    onEditingFinished: {
                                                        const t = text.trim()
                                                        if (opt.modelData.k !== "calendarCountryCode")
                                                            win.putSetting(opt.modelData.k, t)
                                                        else if (/^[A-Za-z]{2}$/.test(t))
                                                            win.putSetting(opt.modelData.k, t.toUpperCase())
                                                        else
                                                            win.statusBanner = qsTr("Enter a two-letter country code, such as IN or US.")
                                                    }
                                                }
                                            }
                                            Loader {
                                                active: opt.modelData.t === "hotkey"; visible: active
                                                sourceComponent: SbHotkeyPicker {
                                                    theme: win.theme
                                                    value: opt.current
                                                    action: opt.modelData.k
                                                    defaultValue: ({ wallpapersHotkey: "alt+e", notesTodoHotkey: "alt+shift+n", controlCenterHotkey: "alt+shift+c" })[opt.modelData.k] ?? ""
                                                    onHotkeyPicked: keys => win.putSetting(opt.modelData.k, keys)
                                                }
                                            }
                                        }
                                    }

                                    // Widget tray and groups
                                    Loader {
                                        Layout.fillWidth: true
                                        Layout.bottomMargin: 8
                                        active: group.modelData.custom === "arrange"
                                        visible: active
                                        sourceComponent: SbWidgetTray {
                                            theme: win.theme
                                            widgets: win.barWidgetDefs
                                            zones: win.widgetZones()
                                            groups: ControlBus.barWidgetGroups
                                            onEdited: (zones, groups) => win.applyWidgetZones(zones, groups)
                                        }
                                    }

                                    Loader {
                                        Layout.fillWidth: true
                                        Layout.bottomMargin: 8
                                        active: ["panel", "header", "pill"].includes(group.modelData.custom)
                                        visible: active
                                        sourceComponent: group.modelData.custom === "panel" ? panelEditor
                                            : group.modelData.custom === "header" ? headerEditor : pillEditor
                                    }

                                    Component {
                                        id: panelEditor
                                        SbSectionList {
                                            // Side by side, the two sections share one row and one switch
                                            readonly property bool joined: ControlBus.prefs.ccSliderStyle === "vertical" && ControlBus.prefs.ccSideBySide
                                                && ControlBus.controlCenterHiddenSections.includes("connectivity") === ControlBus.controlCenterHiddenSections.includes("sliders")
                                            theme: win.theme
                                            items: (joined ? [{ id: "sliders", label: qsTr("Wi-Fi, Bluetooth, sound and display"), glyph: "tune" }]
                                                    : [{ id: "connectivity", label: qsTr("Wi-Fi and Bluetooth"), glyph: "wifi" },
                                                        { id: "sliders", label: qsTr("Sound and display"), glyph: "tune" }])
                                                .concat([{ id: "toggles", label: qsTr("Quick tiles"), glyph: "grid_view" },
                                                    { id: "media", label: qsTr("Media player"), glyph: "music_note" },
                                                    { id: "utilities", label: qsTr("Focus and time"), glyph: "timer" },
                                                    { id: "notifications", label: qsTr("Notifications"), glyph: "notifications" }])
                                            order: ControlBus.controlCenterOrder.sections
                                            hidden: ControlBus.controlCenterHiddenSections.concat(ControlBus.prefs.ccShowMedia ? [] : ["media"])
                                            onEdited: (order, hidden) => {
                                                if (!joined) {
                                                    ControlBus.setSections(order, hidden)
                                                    return
                                                }
                                                const off = hidden.filter(id => id !== "connectivity")
                                                if (off.includes("sliders"))
                                                    off.push("connectivity")
                                                ControlBus.setSections(order, off)
                                            }
                                        }
                                    }
                                    Component {
                                        id: headerEditor
                                        SbTileEditor {
                                            theme: win.theme
                                            locked: ["settings"]
                                            limit: 4
                                            tiles: [{ id: "arrange", label: qsTr("Arrange"), glyph: "drag_indicator" },
                                                { id: "settings", label: qsTr("Settings"), glyph: "settings" },
                                                { id: "power", label: qsTr("Power"), glyph: "power_settings_new" },
                                                { id: "lock", label: qsTr("Lock"), glyph: "lock" },
                                                { id: "snip", label: qsTr("Snip"), glyph: "screenshot_region" },
                                                { id: "theme", label: qsTr("Theme"), glyph: "palette" },
                                                { id: "mute", label: qsTr("Mute"), glyph: "volume_off" },
                                                { id: "taskManager", label: qsTr("Task Manager"), glyph: "monitoring" }]
                                            active: ControlBus.ccHeaderButtons
                                            activeTitle: qsTr("In the header · up to four")
                                            onEdited: next => ControlBus.setSetting("ccHeaderButtons", Array.from(next))
                                        }
                                    }
                                    Component {
                                        id: pillEditor
                                        SbTileEditor {
                                            readonly property var keys: ({ network: "pillNetwork", bluetooth: "pillBluetooth", volume: "pillVolume" })
                                            theme: win.theme
                                            activeTitle: qsTr("In the pill · drag to reorder")
                                            tiles: [{ id: "network", label: qsTr("Network"), glyph: "wifi" },
                                                { id: "bluetooth", label: qsTr("Bluetooth"), glyph: "bluetooth" },
                                                { id: "volume", label: qsTr("Volume"), glyph: "volume_up" }]
                                            active: ControlBus.prefs.pillOrder.filter(id => ControlBus.prefs[keys[id]])
                                            onEdited: next => {
                                                const order = Array.from(next)
                                                ControlBus.setPref("pillOrder", order.concat(Object.keys(keys).filter(id => !order.includes(id))))
                                                for (const id in keys)
                                                    ControlBus.setPref(keys[id], order.includes(id))
                                            }
                                        }
                                    }

                                    // Quick tiles: a drag-and-drop picker
                                    Loader {
                                        Layout.fillWidth: true
                                        Layout.bottomMargin: 8
                                        active: group.modelData.custom === "tiles"
                                        visible: active
                                        sourceComponent: SbTileEditor {
                                            readonly property var meta: ({
                                                nightLight: [qsTr("Night light"), "nightlight"], theme: [qsTr("Dark or light theme"), "palette"],
                                                microphone: [qsTr("Microphone mute"), "mic"], dnd: [qsTr("Do not disturb"), "do_not_disturb_on"],
                                                snip: [qsTr("Screen snip"), "screenshot_region"], mute: [qsTr("Mute"), "volume_off"],
                                                keepAwake: [qsTr("Keep awake"), "coffee"], lock: [qsTr("Lock PC"), "lock"],
                                                taskManager: [qsTr("Task Manager"), "monitoring"], record: [qsTr("Screen recording"), "videocam"],
                                                cast: [qsTr("Cast"), "cast"], airplane: [qsTr("Airplane mode"), "flight"],
                                                hotspot: [qsTr("Hotspot"), "wifi_tethering"], batterySaver: [qsTr("Battery saver"), "battery_saver"]
                                            })
                                            theme: win.theme
                                            tiles: Object.keys(meta).map(id => ({ id: id, label: meta[id][0], glyph: meta[id][1] }))
                                            active: ControlBus.controlCenterQuickTiles
                                            onEdited: next => ControlBus.setQuickTiles(next)
                                        }
                                    }

                                    // Muted notification apps
                                    SbRow {
                                        visible: group.modelData.custom === "muted"
                                        theme: win.theme
                                        title: qsTr("Muted apps")
                                        hint: ControlBus.controlCenterMutedApps.length > 0 ? qsTr("Click an app to unmute it.") : qsTr("None. Mute an app from its header in Control Center.")
                                    }
                                    Flow {
                                        visible: group.modelData.custom === "muted" && ControlBus.controlCenterMutedApps.length > 0
                                        Layout.fillWidth: true
                                        Layout.bottomMargin: 8
                                        spacing: 6
                                        Repeater {
                                            model: ControlBus.controlCenterMutedApps
                                            delegate: PillButton {
                                                required property string modelData
                                                text: `${modelData} ×`
                                                onClicked: ControlBus.unmuteNotifApp(modelData)
                                            }
                                        }
                                    }

                                    // World clocks
                                    ColumnLayout {
                                        visible: group.modelData.custom === "zones"
                                        spacing: 0
                                Repeater {
                                    model: ControlBus.clockTimeZones
                                    delegate: SbRow {
                                        id: zoneRow
                                        required property var modelData
                                        required property int index
                                        theme: win.theme
                                        title: typeof modelData === "string" ? modelData : (modelData.label || modelData.zone)
                                        hint: typeof modelData === "string" ? "" : modelData.zone
                                        PillButton { text: qsTr("Remove"); onClicked: ControlBus.removeClockTimeZone(zoneRow.index) }
                                    }
                                }
                                SbRow {
                                    theme: win.theme; title: qsTr("Add a time zone"); hint: qsTr("Up to eight, using IANA names.")
                                    TextField { implicitWidth: 150; placeholderText: "Asia/Tokyo"; placeholderTextColor: win.theme.colors.textTertiary; color: win.theme.colors.text; text: win.timeZoneInput; onTextEdited: win.timeZoneInput = text; onAccepted: win.addTimeZone(); background: Rectangle { radius: 8; color: win.theme.colors.control } }
                                    TextField { implicitWidth: 120; placeholderText: qsTr("Label (optional)"); placeholderTextColor: win.theme.colors.textTertiary; color: win.theme.colors.text; text: win.timeZoneLabelInput; onTextEdited: win.timeZoneLabelInput = text; onAccepted: win.addTimeZone(); background: Rectangle { radius: 8; color: win.theme.colors.control } }
                                    PillButton { text: qsTr("Add"); primary: true; onClicked: win.addTimeZone() }
                                }
                                    }

                                    // City search
                                    SbRow {
                                        visible: group.modelData.custom === "city"
                                        theme: win.theme; title: qsTr("City"); hint: win.searchError || ControlBus.weatherCity || qsTr("Search to set your city.")
                                        TextField { id: cityInput; implicitWidth: 200; placeholderText: qsTr("Search new city…"); placeholderTextColor: win.theme.colors.textTertiary; color: win.theme.colors.text; onAccepted: win.searchCity(text); background: Rectangle { radius: 8; color: win.theme.colors.control } }
                                        PillButton { text: win.searchingCity ? qsTr("Searching…") : qsTr("Search"); onClicked: win.searchCity(cityInput.text) }
                                    }
                                    Repeater {
                                        model: group.modelData.custom === "city" ? win.searchResults : []
                                        delegate: PillButton {
                                            required property var modelData
                                            text: modelData.label
                                            onClicked: { ControlBus.setWeatherLocation(modelData.label, modelData.lat, modelData.lon); win.searchResults = [] }
                                        }
                                    }

                                    PillButton { visible: group.modelData.custom === "folder"; text: qsTr("Browse for folder"); onClicked: folderPicker.run(); Layout.bottomMargin: 8 }
                                }
                            }

                            PillButton {
                                Layout.alignment: Qt.AlignRight
                                text: qsTr("Reset this page to default")
                                onClicked: {
                                    const positions = Object.assign({}, ControlBus.barWidgetPositions)
                                    delete positions[win.currentPage]
                                    ControlBus.setSetting("barWidgetPositions", positions)
                                    ControlBus.resetKeys(widgetPage.cards.flatMap(c => c.rows.map(r => r.k)).filter(k => !k.startsWith("section:"))
                                    .concat(win.currentPage === "clock" ? ["clockShowIcon"] : [],
                                        win.currentPage === "controlcenter" ? ["controlCenterQuickTiles", "controlCenterHiddenSections", "controlCenterOrder", "ccShowMedia", "ccHeaderButtons"] : [],
                                        win.currentPage === "statuspill" ? ["pillNetwork", "pillBluetooth", "pillVolume", "pillOrder"] : [],
                                        win.currentPage === "barlayout" ? ["barWidgetOrder", "barWidgetPositions", "barWidgetGroups"] : []))
                                }
                            }
                        }

                        // GENERAL
                        ColumnLayout {
                            id: generalPage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "general" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "general" ? 1 : 0
                            transform: Translate { y: generalPage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: genCol1.implicitHeight + 24

                                ColumnLayout {
                                    id: genCol1
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ToggleRow {
                                        title: qsTr("Start with Windows")
                                        subtitle: qsTr("Automatically launch YASB when you sign in.")
                                        checked: win.autostartEnabled
                                        onToggled: val => win.toggleAutostart(val)
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: qsTr("Welcome and setup wizard")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                            }
                                            Text {
                                                text: qsTr("Reopen the first-launch tour and initial setup.")
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                        PillButton {
                                            text: qsTr("Open wizard")
                                            onClicked: {
                                                win.closeSettings()
                                                ControlBus.openOnboardingOn(win.screen)
                                            }
                                        }
                                    }
                                }
                            }

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: genCol2.implicitHeight + 24

                                ColumnLayout {
                                    id: genCol2
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Version")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: `${ControlBus.projectName} v${ControlBus.projectVersion}`
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Settings file")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: ControlBus.settingsLoaded && ControlBus.settingsFilePath !== "" ? qsTr("Active (YASB DataFolder)") : qsTr("Using defaults")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 11
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: qsTr("Restore default settings")
                                                color: win.theme.colors.text
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                            }
                                            Text {
                                                text: qsTr("Resets appearance, widgets, shortcuts and behavior. Keeps your city, events, world clocks, muted apps and wallpaper folder.")
                                                width: parent.width
                                                wrapMode: Text.WordWrap
                                                color: win.theme.colors.textSecondary
                                                font.family: win.theme.popup.font.family
                                                font.pixelSize: 11
                                            }
                                        }
                                        PillButton {
                                            id: resetButton
                                            property bool confirming: false
                                            text: confirming ? qsTr("Click again to reset") : qsTr("Reset defaults")
                                            Timer { id: resetConfirmTimer; interval: 3000; onTriggered: resetButton.confirming = false }
                                            onClicked: {
                                                if (!resetButton.confirming) {
                                                    resetButton.confirming = true
                                                    resetConfirmTimer.restart()
                                                    return
                                                }
                                                resetButton.confirming = false
                                                resetConfirmTimer.stop()
                                                ControlBus.resetToDefaults(true)
                                                win.statusBanner = qsTr("Defaults restored")
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // APPEARANCE
                        ColumnLayout {
                            id: appearancePage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "appearance" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "appearance" ? 1 : 0
                            transform: Translate { y: appearancePage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: appCol.implicitHeight + 24

                                ColumnLayout {
                                    id: appCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text {
                                        text: qsTr("Theme mode")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "wallpaper", label: qsTr("Wallpaper accent") },
                                                { id: "dark", label: qsTr("Dark") },
                                                { id: "light", label: qsTr("Light") }
                                            ]
                                            delegate: PillButton {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                text: modelData.label
                                                primary: ControlBus.themeMode === modelData.id
                                                onClicked: ControlBus.setSetting("themeMode", modelData.id)
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    Text {
                                        text: qsTr("Accent color")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    SbAccentPicker {
                                        theme: win.theme
                                        value: ControlBus.customAccent
                                        onPicked: hex => ControlBus.setSetting("customAccent", hex)
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: qsTr("Bar and popup opacity")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 13
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: `${Math.round(ControlBus.surfaceOpacity * 100)}%`
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 12
                                        }
                                    }

                                    SbSlider {
                                        theme: win.theme
                                        format: v => Math.round(v * 100) + "%"
                                        Layout.fillWidth: true
                                        from: 0.45
                                        to: 0.95
                                        stepSize: 0.05
                                        value: ControlBus.surfaceOpacity
                                        onMoved: v => ControlBus.setSetting("surfaceOpacity", v)
                                    }

                                }
                            }
                            Card {
                                Layout.fillWidth: true
                                implicitHeight: barTextCol.implicitHeight + 28
                                ColumnLayout {
                                    id: barTextCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: qsTr("Popups and text size")
                                            color: win.theme.colors.text
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: qsTr("Tune hover popup corners along with text and icon readability.")
                                            color: win.theme.colors.textSecondary
                                            font.family: win.theme.popup.font.family
                                            font.pixelSize: 11
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Popup corner roundness"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.popupRadius} px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { theme: win.theme; format: v => Math.round(v) + " px"; Layout.fillWidth: true; from: 10; to: 24; stepSize: 1; value: ControlBus.popupRadius; onMoved: v => ControlBus.setSetting("popupRadius", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Bar text size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barFontSize} px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { theme: win.theme; format: v => Math.round(v) + " px"; Layout.fillWidth: true; from: 11; to: 16; stepSize: 1; value: ControlBus.barFontSize; onMoved: v => ControlBus.setSetting("barFontSize", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Popup text size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.popupFontSize} px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { theme: win.theme; format: v => Math.round(v) + " px"; Layout.fillWidth: true; from: 11; to: 16; stepSize: 1; value: ControlBus.popupFontSize; onMoved: v => ControlBus.setSetting("popupFontSize", Math.round(v)) }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: qsTr("Bar icon size"); color: win.theme.colors.text; font.family: win.theme.popup.font.family; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Text { text: `${ControlBus.barIconSize} px`; color: win.theme.colors.accent; font.family: win.theme.popup.font.family; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        SbSlider { theme: win.theme; format: v => Math.round(v) + " px"; Layout.fillWidth: true; from: 13; to: 20; stepSize: 1; value: ControlBus.barIconSize; onMoved: v => ControlBus.setSetting("barIconSize", Math.round(v)) }
                                    }
                                }
                            }
Card {
 Layout.fillWidth: true
 implicitHeight: motionCol.implicitHeight + 28
                                ColumnLayout {
                                    id: motionCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    SbPrefRows {
                                        theme: win.theme
                                        title: qsTr("Font and motion")
                                        rows: [
                                            { key: "fontFamily", label: qsTr("Font"), hint: qsTr("Used on the bar and in popups."), choices: [{ value: "Google Sans", label: "Google Sans" }, { value: "Segoe UI", label: "Segoe UI" }, { value: "Bahnschrift", label: "Bahnschrift" }] },
                                            { key: "motionScale", label: qsTr("Animation speed"), hint: qsTr("How quickly things open and move."), choices: [{ value: 0.6, label: qsTr("Fast") }, { value: 1.0, label: qsTr("Normal") }, { value: 1.35, label: qsTr("Relaxed") }] },
                                            { key: "reduceMotion", label: qsTr("Reduce motion"), hint: qsTr("Panels and highlights change instantly instead of sliding.") }
                                        ]
                                        resetKeys: ["fontFamily", "motionScale", "reduceMotion"]
                                    }
                                }
}
                        }

// ABOUT
                        ColumnLayout {
                            id: aboutPage
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            property real yShift: win.currentPage === "about" ? 0 : 8
                            visible: opacity > 0.01
                            opacity: win.currentPage === "about" ? 1 : 0
                            transform: Translate { y: aboutPage.yShift }
                            Behavior on opacity { NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve } }
                            Behavior on yShift { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve } }
                            spacing: 10

                            Card {
                                Layout.fillWidth: true
                                implicitHeight: abtCol.implicitHeight + 24

                                ColumnLayout {
                                    id: abtCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    Text {
                                        text: `${ControlBus.projectName} v${ControlBus.projectVersion}`
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: qsTr("A customizable Windows desktop bar with widgets, quick settings, a calendar, media controls, weather, and flexible appearance options.")
                                        color: win.theme.colors.textSecondary
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 12
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }
                                }
                            }

                            Card {
                                Layout.fillWidth: true
                                Layout.minimumHeight: 280
                                Layout.preferredHeight: 400
                                Layout.maximumHeight: 520

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 9

                                    Text {
                                        text: qsTr("Release history")
                                        color: win.theme.colors.text
                                        font.family: win.theme.popup.font.family
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                    ScrollView {
                                        id: aboutChangelogScroll
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        clip: true
                                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                        ColumnLayout {
                                            width: aboutChangelogScroll.availableWidth
                                            spacing: 12

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: "v" + ControlBus.projectVersion
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• New Control Center layout with side-by-side sliders, a media player and more quick tiles.\n• Redesigned calendar, Pomodoro and setup wizard, and a live Active Window preview.\n• Added custom accent colors by hex code or color picker.\n• Reorganized Settings with search, open cards, and live-applying keyboard shortcuts.\n• Added drag-and-drop Arrange mode for bar widgets and Control Center sections.\n• Added a Workspaces widget, font choice, reduce motion, and animation speed controls.\n• Added Drops, Dive, and Transform wallpaper transitions and new readable sliders.\n• Fixed Restore default settings and per-card reset behavior.\n• Removed Active Window Minimize and Close buttons, and click to copy on the clock and calendar.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    lineHeight: 1.35
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v4.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• New Active Window pill and Performance Monitor drawer.\n• Word-synced lyrics, new visualizer options and smoother media controls.\n• User profile header, reorderable quick tiles and per-app notification muting.\n• Bar and popup style controls, wallpaper transitions and per-monitor edge panels.\n• Fixes for Clear all notifications and widget positions after restart.\n• Removed the SimplyEnter command palette.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    lineHeight: 1.35
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v3.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• Left-edge Notes & Todo drawer, right-edge Control Center, Hot Corners, and wallpaper adaptive accent theming.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    lineHeight: 1.35
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v2.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• Arrange supported widgets in the left, center, or right section of the bar, and show or hide them from Settings.\n• Expand the calendar with personal events, public holidays, configurable week layout, world clocks, and separate scrollable Upcoming and Holidays lists.\n• Set low and critical battery warning levels and customize alert messages.\n• Configure each Hot Corner for brightness, volume, or Off, with adjustable size and scroll steps.\n• Countdown and stopwatch state is retained across bar reloads and restarts.\n• Use a compact five-bar media visualizer and a separate detailed visualizer in the player; lyrics include improved matching, cached results, and retry handling.\n• Long system-tray icon lists scroll inside a height-limited popup.\n• Shared connection status and clearer offline states help widgets keep useful saved information visible.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    lineHeight: 1.35
                                                }
                                            }

                                            Rectangle { Layout.fillWidth: true; height: 1; color: win.theme.colors.divider }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    text: qsTr("v1.0.0")
                                                    color: win.theme.colors.accent
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    font.weight: Font.DemiBold
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    wrapMode: Text.WordWrap
                                                    text: qsTr("• Floating desktop bar with popouts and a first-launch setup wizard.\n• Integrated settings and Wallpaper Accent, Dark, and Light appearance modes.\n• Control Center with network, Bluetooth, volume, brightness, quick toggles, notifications, and Focus & Time tools.\n• Clock with date, month navigation, and world clocks.\n• Media playback controls, artwork, audio visualizers, lyrics, and optional artwork-based accent colors.\n• Weather with city search, current conditions, hourly details, and a five-day forecast.\n• Wallpaper gallery with grid and carousel views.\n• Hot Corners, system tray, and battery status widget.")
                                                    color: win.theme.colors.textSecondary
                                                    font.family: win.theme.popup.font.family
                                                    font.pixelSize: ControlBus.fs(12)
                                                    lineHeight: 1.35
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                    }
                }
            }
        }
    }
}
