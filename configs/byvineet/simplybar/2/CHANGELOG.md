# SimplyBar Changelog

All notable changes between SimplyBar v1 and v2.0.0.

---

## v2.0.0

### Major Additions

- **Settings Window (`SettingsWindow.qml`)**: Integrated a dedicated, animated Settings window organized into **General**, **Appearance**, **Widgets**, and **About** pages. Configure theme mode, accent color, surface opacity, bar corner radius, widget visibility, Left/Center/Right bar placement, custom hotkeys, and per-widget options without editing `config.yaml` manually.
- **First-Launch Setup Wizard (`OnboardingWindow.qml`)**: Added an interactive 6-step onboarding wizard covering the bar overview, widget tour, weather city setup, automated font installation (`install-fonts.ps1`), optional Matugen detection, and theme/media accent preferences.
- **Notes & Todo (`notestodo`)**: Added a left-edge drawer (`yasb-edge-left`, toggleable with `Alt+Shift+N`) for quick notes, tasks, priorities, and calendar event synchronization.
- **SimplyEnter (`SimplyEnter.qml`)**: Added a centered quick command palette (`Alt+Space` default) supporting bar/Windows actions, inline math (`=`), app/command execution (`>`), and web search (`?` via Google, DuckDuckGo, or Bing).
- **Connectivity Pill (`statuspill`)**: Replaced `amnweb.controlcenter` on the main bar with a dedicated `statuspill` widget for Wi-Fi, Bluetooth, and volume status.
- **Centralized Settings Persistence (`ControlBus.qml`)**: Settings are now saved to `%LOCALAPPDATA%\YASB\user-settings.json` with automatic schema migration (`configVersion: 10`), keeping user preferences intact across config updates.
- **Shared Connectivity Status (`OnlineStatus.qml`)**: Added a shared internet connectivity probe so all online widgets (Weather, Calendar holidays, Media lyrics, Settings/Onboarding city search) report consistent offline/online states and recover automatically on reconnect.

### Architecture & Package Structure

- **Standardized Widget & Layout Naming**: Renamed `premium.*` and PascalCase widget folders (`premium.battery`, `premium.bus`, `premium.controlcenter`, `premium.hotcorners`, `premium.media`, `premium.weather`, `Clock`, `Systray`, `Wallpapers`) to clean lowercase folders (`battery`, `bus`, `controlcenter`, `hotcorners`, `media`, `weather`, `clock`, `systray`, `wallpapers`), and renamed `layouts/YasbIslandDrawer.qml` to `layouts/IslandDrawer.qml`.
- **YASB Addons & Open-Source Packaging**: Added root `manifest.json` (`byvineet.simplybar`, `version: 2`), `config.example.yaml`, `LICENSE` (MIT), `SECURITY.md`, `THIRD_PARTY_NOTICES.md`, `docs/screenshots/`, and `.gitignore`.
- **Excluded Bundled Binaries & Fonts**: Removed `matugen/matugen.exe` and bundled `.ttf` files from the repository. Added `fonts/install-fonts.ps1` (with download validation and size limits) and `matugen/README.md` so optional dependencies are fetched cleanly from official sources.

### Animations & Motion

- **Unified Motion Language (`ControlBus.qml`)**: Standardized spatial reveal curves, fade durations, and `0.68` exit timing scales across `Popout`, `IslandDrawer`, `SimplyEnter`, `SettingsWindow`, and `OnboardingWindow`.
- **Weather City Search Animation**: Added smooth expand/collapse height, fade, and vertical slide animations when opening and closing the inline **Change City** menu in `Weather.qml`, with automatic input focus.
- **Settings & Setup Wizard Animations**: Added animated open/close transitions (fade + scale) to both `SettingsWindow` and `OnboardingWindow`, plus smooth crossfade and vertical slide transitions when switching pages in Settings.
- **In-Panel Transitions**: Added smooth expand/collapse animations for Settings widget cards, Calendar event details, Upcoming/Holidays lists, and bar/border color transitions.

### Widget Improvements

- **Clock & Calendar**: Added public holidays by country code with offline caching, an Upcoming events list, personal events (Event, Festival, Birthday categories), week numbers, configurable first day of week, and up to eight world clocks managed in Settings. Fixed month-heading alignment when navigating months/years.
- **Media Player**: Separated the 5-bar compact visualizer from a 36-band expanded visualizer (active only when open and playing), added scroll-over-island volume control, adjustable lyrics timing offset (`-1000 ms` to `+1000 ms`), improved track/duration matching, in-memory lyrics caching, and retry handling.
- **Weather**: Added persistent forecast caching for offline/refresh states, last-updated timestamps, request timeouts, retry actions, and fixed hourly `Now` alignment.
- **Control Center**: Split Wi-Fi, Bluetooth, Focus Timers (with persistent countdown/stopwatch state across reloads), and Power actions (with confirmation for Sign out, Restart, and Shut down) into dedicated sub-pages.
- **Battery**: Added `power-mode.ps1`, configurable low/critical thresholds, and customizable Windows alert notifications.
- **Hot Corners**: Made left and right corners independently configurable (Brightness, Volume, or Off) with adjustable zone dimensions and scroll steps.
- **System Tray**: Added a max-height scrollable overflow popup and improved drag-and-drop pinning calculations.

---

## v1.0.0

- Initial release as a floating modular desktop bar (`Unified Glass UI`) with `Popout` and `YasbIslandDrawer` panels, Weather, Clock, Media, Battery, Systray, Control Center, Wallpapers, and Hot Corners.