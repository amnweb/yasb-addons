# Changelog

## 5.0.0 (2026-12-29)

This release introduces the Workspaces widget, a redesigned Control Center, drag-and-drop arranging and far deeper appearance controls.

### Added
- **Workspaces widget** for Komorebi and GlazeWM, with window icons, hover titles and a layout switcher (Komorebi).
- **Custom accent colors:** enter a hex code or use the built-in color picker. Text on the accent switches between light and dark to stay readable.
- **Arrange mode:** drag bar widgets, join them into shared pills, and reorder or hide Control Center sections and their items.
- **Control Center media player** in Compact, Card or Cover style.
- **More quick tiles,** including Keep awake, Lock PC, Task Manager, screen recording, Cast and Mute speakers, with tile size and Compact density options.
- **Hot Corners:** Shift + scroll actions, new track, audio output and workspace actions, and an option to pause in fullscreen.
- Font choice, animation speed and Reduce motion.
- Keyboard shortcuts for more widgets, applied as soon as you change them.
- Live window preview in the Active Window popup; click it to bring the window forward.
- More display options for the clock, weather, media, battery, connectivity, system tray and Performance Monitor.
- A choice of line under your name: date, email, your own text or none.
- Drops, Dive and Transform wallpaper transitions.

### Changed
- Redesigned the Control Center, with a bento layout, vertical or horizontal sliders, and new Wi-Fi and Bluetooth pages with animated action menus, sliding tabs and right-click menus.
- Redesigned the calendar popup with Day, Upcoming, Holidays and Clocks tabs.
- Redesigned the setup wizard. The Look step now sets the theme, accent color, opacity and animation speed, with changes applied live.
- Replaced the six preset accent colors with Auto, hex entry and a color picker. A previously chosen preset is kept.
- Reorganized Settings, with search, a resizable window and a reset option for each widget.
- Redesigned Pomodoro. Timer accepts hours, minutes and seconds and can be extended while running; Stopwatch can count up from a chosen time.
- Added rolling digits, new sliders, and consistent empty states, type sizes and corner radii.
- Raised the limits to 500 notes and 200 tasks, with a warning as you approach them.
- Restore default settings now asks for confirmation and keeps your city, events, world clocks, muted apps and wallpaper folder.
- Deleting a task now takes two clicks.
- Side-by-side Connectivity and Sound and display sections now move together.

### Fixed
- Lyrics and holiday loading no longer hang when a server does not respond.
- An unreadable image no longer blocks wallpaper color pre-caching.
- Restore default settings no longer fails with an error.
- Unreadable settings and notes files are now backed up before defaults are saved.
- Restored the hourly forecast and rain reading for the Windows-located city.
- Removed a doubled temperature unit on the bar.
- Corrected the holiday country after a reset.
- Stopped battery alerts repeating across multiple monitors.
- Fixed reset for the wallpaper icon and Notes width.

### Removed
- Minimize and Close buttons in the Active Window popup.
- Click to copy on the clock and calendar.

## 4.0.0 (2026-12-26)

### Added
- Active Window pill with app icon and quick Minimize/Close actions.
- Performance Monitor drawer for CPU, GPU, memory, network and uptime.
- Word-synced lyrics, with line-synced and plain text fallback.
- Media visualizer presets and sensitivity, scrolling titles and smoother player animations.
- User profile header in the Control Center; each detail can be hidden in Settings.
- Reorderable quick tiles, a notification limit and per-app notification muting.
- Bar and popup style settings: spacing, padding, height, border, fonts, icon sizes and corner radius.
- Wallpaper transition styles and duration.
- Screen selection for the Control Center, Notes & Todo and Performance Monitor.

### Changed
- Battery power modes now use YASB's built-in service.
- More consistent animations and hover colors in dark and light themes.

### Fixed
- Wallpaper Accent no longer turns blue on black, white or gray wallpapers.
- "Clear all notifications" now works.
- Bar widgets keep their Left/Center/Right position after a restart.

### Removed
- SimplyEnter command palette and its Alt+Space shortcut.

## 3.0.0 (2026-12-14)

- Updated for YASB 3.0 changes to Wi-Fi, Bluetooth and wallpaper services.
- Settings, notes and timers are now stored in SimplyBar's own YASB data folder.
- Fixed errors after bar reloads and the Settings sidebar contrast.

## 2.0.0

- Added the Settings window, first-launch setup wizard, Notes & Todo, SimplyEnter and the connectivity pill.
- Added public holidays, personal events, world clocks and a larger media visualizer.
- Added offline weather caching, Focus Timers, Power actions and configurable Hot Corners.

## 1.0.0

- First release: floating bar with weather, clock, media, battery, system tray, Control Center, wallpapers and hot corners.
