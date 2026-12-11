# SimplyBar v2.0.0

SimplyBar v2.0.0 builds on the original floating desktop bar with a more configurable layout, an expanded calendar, improved media controls, better offline handling, and refinements throughout the interface. It also brings several everyday options into Settings, making the bar easier to personalize without manually changing its configuration.

## Settings and personalization

- Reorganized the Settings window into four main sections: General, Appearance, Widgets, and About.
- Brought individual widget settings together under the Widgets section instead of keeping separate Media, Weather, and Behavior pages.
- Added controls to show or hide supported widgets directly from Settings.
- Added the ability to position widgets independently in the Left, Center, and Right sections of the bar.
- Added individual expandable settings cards for widgets, keeping each widget's options grouped together.
- Added controls for resetting widget settings and positions.
- Widget positions are retained after restarting the bar.
- Added more animated expansion and collapse transitions to widget settings cards.
- Improved the consistency of the bar, popup, onboarding, and settings window surfaces.
- Refined how surface opacity is applied so translucent backgrounds follow the selected opacity more consistently.
- Retained Wallpaper Accent, Dark, and Light appearance modes.
- Refined secondary surface colors, borders, and icon sizing for more consistent appearance across themes.
- Improved the onboarding descriptions and made the setup instructions easier to understand.
- Added clearer offline feedback when searching for a weather location during setup.
- Kept the setup wizard accessible from Settings after the first launch.

## Clock and calendar

- Added public holiday support to the calendar.
- Added a country selection option to display holidays for the selected region.
- Added the ability to turn public holiday highlighting on or off.
- Added a dedicated Holidays section showing holidays for the currently displayed month.
- Added an estimated-date description for holidays whose dates may change.
- Added saved holiday information so previously loaded holidays can remain visible when offline.
- Added loading, unavailable, and offline states for public holidays.
- Added a retry action when holiday information cannot be refreshed.
- Added an Upcoming section displaying the next five upcoming calendar entries.
- Upcoming and Holidays can be expanded and collapsed independently.
- Added separate scrolling areas for Upcoming and Holidays.
- Limited the expanded list heights so opening a long list does not continuously increase the calendar popup's height.
- Added scrolling within long selected-day event lists.
- Added personal calendar events with a title, optional description, and category.
- Added Event, Festival, and Birthday categories for personal events.
- Added the ability to remove personal events.
- Added navigation from an upcoming event directly to its calendar date.
- Improved navigation between dates containing events, including next and previous event navigation.
- Improved event ordering so entries are displayed consistently by date and title.
- Improved duplicate handling to prevent the same visible event from appearing repeatedly.
- Improved calendar refresh behavior so the date grid, selected-day events, Upcoming list, and Holidays list update together when their information changes.
- Fixed the month-heading alignment issue where the displayed month could be one month ahead of the dates and holidays.
- Improved month normalization when navigating between years and months.
- Improved alignment between the month heading, weekday labels, date grid, and holiday list.
- Added a setting to show or hide week numbers.
- Added a setting for the first day of the week, with Automatic, Sunday, and Monday options.
- Added world clock management directly in Settings.
- Added support for up to eight additional time zones.
- Added optional custom labels for world clocks.
- Added the ability to remove configured world clocks.
- Improved calendar localization and weekday handling.
- Added animated transitions when opening the event details panel and expanding the Upcoming and Holidays sections.

## Battery

- Added configurable low-battery and critical-battery warning thresholds.
- Added an option to enable or disable battery alerts.
- Added customizable titles and messages for low-battery notifications.
- Added separate notification messages for critical battery warnings.
- Added automatic battery percentage insertion into custom notification messages.
- Added Windows notifications when the configured battery thresholds are reached while discharging.
- Prevented repeated alerts at the same threshold during an ongoing discharge cycle.
- Alerts become eligible again after the battery recovers above the configured low threshold.
- Updated the battery status colors to follow the configured warning thresholds.
- Improved consistency between the battery indicator and its expanded battery card.

## Hot Corners

- Made the left and right Hot Corners independently configurable.
- Added Brightness, Volume, and Off actions for each corner.
- Both corners can now control the same function or perform different actions.
- Added customizable corner-zone width and height.
- Retained independent volume and brightness adjustment steps.
- Retained scroll-direction inversion.
- Retained the option to show or hide the on-screen confirmation indicator.
- Improved the confirmation indicator's positioning so it appears beside the corner that was used.
- Improved its vertical positioning relative to the actual bar position.
- Disabled corner zones no longer intercept scroll input.
- Kept the corner zones small enough to avoid interfering with normal bar interactions.

## Media player and visualizer

- Kept the compact media visualizer to five bars.
- Separated the compact visualizer from the expanded player's visualizer.
- Added a separate, higher-resolution visualizer with 36 bands for the expanded media player.
- The expanded visualizer only runs while the media popup is open, playback is active, and the visualizer setting is enabled.
- This prevents the detailed visualizer from running unnecessarily when the player is closed.
- Retained the album artwork, playback controls, track information, and dynamic artwork accent.
- Added volume adjustment by scrolling over the compact media island.
- Added a temporary volume indicator that replaces the track title while adjusting volume.
- The temporary indicator displays the current volume level and muted state.
- Volume scrolling uses the same configured step size and direction as Hot Corners.
- Added an adjustable lyrics timing offset.
- Lyrics timing can be adjusted from -1000 ms to +1000 ms in 50 ms increments.
- Positive offsets delay the highlighted lyrics, while negative offsets bring them forward.
- Improved track matching using normalized title and artist information.
- Improved result selection to avoid incorrectly matching covers, live versions, and similarly named tracks.
- Improved matching by considering track duration and whether synchronized lyrics are available.
- Added an in-memory lyrics cache for recently played tracks.
- Added expiration handling for cached lyric results.
- Added cancellation of outdated lyrics requests when the playing track changes.
- Improved media-session change handling so lyrics from a previous track do not incorrectly appear for a new track.
- Improved lyrics behavior when playback information temporarily disappears and returns.
- Added request timeout and error handling for lyrics.
- Added a retry action when lyrics cannot be retrieved.
- Added clearer messages for loading, unavailable, offline, and missing lyrics states.
- Improved handling of tracks with plain lyrics that do not contain timestamps.
- Improved synchronized lyric parsing and word-level highlighting.
- Improved timestamp parsing to handle different fractional-second formats.
- Improved handling of empty lyric lines and malformed lyric data.
- Improved the timing calculations used to highlight individual words.
- Fixed the total track duration display so it uses the correct duration value.
- Fixed lyric-line seeking so selecting a synchronized line seeks to its intended timestamp.
- Simplified some continuously updating media animations, including the visualizer bar-height and seek-progress animations.

## Weather

- Added persistent caching for forecasts from the selected custom city.
- Previously saved weather information can remain visible after restarting the bar.
- Previously saved weather information remains available when a refresh fails or the computer is offline.
- Added a last-updated date and time for saved forecasts.
- Kept cached weather visible while a newer forecast is being retrieved.
- Added clearer status messages for offline, loading, refreshing, cached, and unavailable states.
- Added an interactive retry area when weather information cannot be retrieved.
- Improved retry handling to avoid repeatedly restarting an already active request.
- Improved cache handling when changing cities or temperature units.
- Changing the selected location clears information belonging to the previous location.
- Improved validation of weather values when some fields are missing or unavailable.
- Fixed hourly forecast alignment so the Now entry represents the actual current reading.
- Future hourly entries now begin after the current hour instead of potentially displaying an earlier forecast entry as Now.
- Improved hourly time formatting.
- Improved handling of missing hourly temperatures and weather conditions.
- Improved consistency between the current conditions, hourly forecast, and five-day outlook.
- Kept saved forecast details available while newer information is being retrieved.

## Control Center

- Refined the Control Center's overall layout and visual consistency.
- Retained the main connectivity, volume and brightness, quick-toggle, Focus & Time, and notification sections.
- Retained Wi-Fi and Bluetooth management within the Control Center.
- Retained the device-management pages and connected-device information.
- Retained volume and brightness controls, including available device selection.
- Retained Night Light, Theme, Microphone, Do Not Disturb, and Snip quick toggles.
- Moved power actions into a dedicated in-panel Power page.
- Added a confirmation step before Sign out, Restart, and Shut down.
- Added clearer descriptions explaining the effect of each power action.
- Lock and Sleep remain directly accessible without the additional confirmation.
- Improved the power-action buttons and their pressed and hover feedback.
- Improved the handling of timer state shared between the Control Center and other parts of the bar.
- Moved countdown and stopwatch state into shared timer handling.
- Countdown and stopwatch progress is now retained across bar reloads and Windows restarts.
- The same countdown and stopwatch state is shared by panels instead of each panel maintaining separate state.
- Improved timer timekeeping by using saved start and end times.
- Retained countdown presets, custom durations, pause, resume, and reset controls.
- Retained stopwatch start, pause, resume, lap, and reset controls.
- Kept Pomodoro sessions and their existing focus and break functionality.
- Retained timer-completion notifications.
- Improved the consistency of the Control Center's interactive surfaces and button feedback.

## System tray

- Added a height limit to the system-tray overflow popup.
- Added scrolling inside the overflow popup when there are more icons than fit on screen.
- Prevented long icon lists from making the popup extend beyond the available screen space.
- Improved drag-and-drop insertion calculations for wrapped icon layouts.
- Improved icon placement when moving items between pinned and unpinned sections.
- Improved drag-and-drop handling for both row-based and column-based layouts.
- Added safer handling of invalid drag-and-drop icon identifiers.
- Retained existing icon pinning and system-tray interactions.

## Bar, popups, and animations

- Refined the motion behavior shared by the bar popouts, calendar drawer, and Control Center.
- Standardized the opening and closing motion so panels feel more consistent throughout the interface.
- Updated the main popout expansion duration from 300 ms to 400 ms.
- Updated the edge drawer expansion duration from 260 ms to 400 ms.
- Refined the expansion easing curve with a more pronounced spring-like overshoot.
- Updated popout content fade timing from 200 ms to 220 ms.
- Updated edge drawer content fade timing from 180 ms to 220 ms.
- Made closing transitions use approximately 70% of their opening duration, allowing panels to close more quickly.
- Unified fade-in and fade-out easing across popouts and drawers.
- Refined the relationship between panel movement and content fading so the contents appear and disappear in sync with the panel.
- Shortened the bar background and border color transitions from 700 ms to 320 ms.
- Improved the consistency of popup background and border color transitions.
- Made artwork-backed popup opacity follow the selected surface-opacity setting.
- Added animated expansion and collapse for calendar lists and event details.
- Added animated expansion and fading for widget settings cards.
- Refined smaller hover and press feedback transitions throughout Settings and the Control Center.
- Adjusted onboarding button press animation timing slightly.
- Simplified some small, frequently updating animations in the media player and connectivity indicator to avoid unnecessary visual movement.
- Kept meaningful transitions for opening panels, changing settings, expanding lists, and responding to user interactions.

## Onboarding, appearance, and general reliability

- Simplified onboarding descriptions and instructions.
- Added clearer offline feedback during city searches.
- Improved the displayed Matugen status and its setup instructions.
- Clarified that Wallpaper Accent is optional and Dark and Light modes work without Matugen.
- Made the onboarding and Settings backgrounds follow the selected surface opacity more consistently.
- Improved theme surface colors and small icon presentation.
- Added shared connection-status handling so widgets can respond consistently to connectivity changes.
- Improved recovery behavior when an internet connection becomes available again.
- Improved settings migration so existing preferences can be carried forward when upgrading from earlier configurations.
- Added clearer handling of saved weather and holiday information.
- Improved request cancellation and retry behavior in widgets that retrieve online information.

## Project quality and security

- Updated the project version to 2.0.0.
- Updated project descriptions and documentation to reflect SimplyBar as a complete desktop bar.
- Reorganized and simplified the README installation, configuration, and personalization instructions.
- Added a security policy explaining how to report vulnerabilities and avoid publishing sensitive information.
- Added repository ignore rules for local settings, credentials, logs, temporary files, downloaded executables, and generated data.
- Added consistent text-file formatting rules.
- Improved font installation download validation and added a maximum download-size limit.
- Restricted optional Matugen detection to its designated project folder rather than searching arbitrary executable locations.
- Kept Matugen optional and excluded its executable from the public project package.
- Updated and reviewed documentation screenshots for public sharing.
- Retained required third-party license notices.

## Platform

- Windows 10 or Windows 11.
- YASB Reborn v3.0.0 or newer.


# SimplyBar v1.0.0

The first SimplyBar release brings a floating desktop bar, quick settings, and a collection of everyday widgets together in one customizable Windows desktop interface.

## Floating bar and setup

- Introduced a modular floating desktop bar with separate widget islands.
- Added hover-based popouts and click-to-open panels.
- Added a first-launch welcome wizard.
- Added an integrated Settings window.
- Added persistent user preferences.
- Added a setup experience for fonts, appearance, weather location, and basic interactions.

## Appearance

- Added Wallpaper Accent for wallpaper-based interface colors.
- Added Dark and Light appearance modes.
- Added customizable accent and surface opacity settings.
- Added consistent themes for the bar, popouts, and widgets.

## Hot Corners

- Added a top-left Hot Corner for brightness adjustment.
- Added a top-right Hot Corner for volume adjustment.
- Added mouse-wheel controls for changing brightness and volume.
- Added on-screen indicators showing the current adjustment.

## Control Center

- Added a floating Quick Settings panel.
- Added Wi-Fi and Bluetooth management.
- Added connected-device information.
- Added volume and brightness sliders.
- Added Night Light, Theme, Microphone, Do Not Disturb, and Snip quick toggles.
- Added notification management.
- Added Focus & Time tools.
- Added a power menu with Lock, Sleep, Sign out, Restart, and Shut down actions.
- Added a Control Center customization page for arranging sections, selecting quick toggles, choosing slider visibility, and adjusting the quick-toggle layout.

## Focus & Time

- Added Pomodoro focus sessions and breaks.
- Added a countdown timer with presets and custom durations.
- Added pause, resume, and reset controls.
- Added a stopwatch with lap tracking.
- Added timer completion notifications.
- Added timer information to the shared bar state.

## Clock and calendar

- Added a clock and date widget.
- Added month navigation and a calendar drawer.
- Added optional world clock display.
- Added weekday and date grid rendering.
- Added event navigation and calendar display foundations.

## Media player

- Added a compact now-playing island.
- Added album artwork and track information.
- Added playback controls.
- Added compact and expanded audio visualizers.
- Added synchronized lyrics and word-level highlighting.
- Added optional dynamic accent colors derived from album artwork.

## Weather

- Added city search and location selection.
- Added a current weather display.
- Added an hourly forecast.
- Added a five-day forecast.
- Added temperature units and weather details.

## Wallpapers

- Added a wallpaper gallery accessible with Alt+E.
- Added grid and carousel browsing modes.
- Added wallpaper selection.
- Added automatic palette generation and caching.

## System tray and battery

- Added a system-tray widget with icon pinning.
- Added a compact battery status display.
- Added an expanded battery information card.

## Platform

- Windows 10 or Windows 11.
- YASB Reborn v3.0.0 or newer.