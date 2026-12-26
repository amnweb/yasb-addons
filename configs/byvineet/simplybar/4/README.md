# SimplyBar

SimplyBar is a modern, customizable floating desktop bar and quick-utility suite for Windows, built for **YASB Reborn 3.0**. It combines everyday system controls, live information, and personal productivity tools into one cohesive, translucent interface.

**Version 4.0.0**

![SimplyBar desktop with Notes & Todo and Control Center open](docs/screenshots/simplybar-hero.png)

## Features

### Modular Floating Bar & Layouts
- **Flexible Bar Placement**: Arrange widgets freely across the left, center, and right sections directly from Settings, with reliable persistence across restarts.
- **Cohesive Glass Design**: Built with Google Sans typography, Material Symbols Rounded icons, and adaptive translucent surfaces with smooth motion across every popout and edge drawer.
- **Adaptive Theming**: Supports Dark, Light, and Wallpaper-driven Material You color palettes (via Matugen) with customizable accent color, surface opacity, and corner radius.

### Control Center & Quick Settings
- **User Profile Header**: Displays your Windows account name, picture, and account details at the top of the drawer, alongside quick shortcuts to Settings and Power actions.
- **Connectivity & Audio**: Manage Wi-Fi networks, Bluetooth devices (with connected battery levels), master volume, output device switching, and per-app audio mixing.
- **System Toggles & Focus Tools**: Quick access to Display Brightness, Night Light, Microphone Mute, Do Not Disturb, Theme Mode, Snipping Tool, Notification Center (with one-click Clear All), and built-in Focus & Time utilities (Pomodoro, Countdown, Stopwatch).

### Edge Drawers (`Notes & Todo` & `Performance Monitor`)
- **Notes & Todo (`Alt+Shift+N`)**: Left-edge slide-out drawer for capturing quick notes and managing tasks with priorities, due dates, and calendar integration.
- **Performance Monitor**: Left-edge bottom-half drawer with on-demand CPU, GPU, memory, network graphs, and native uptime reporting, configurable from **Settings → Edge Drawers & Launchers**.

### Clock, Calendar & World Clocks
- Monthly calendar view with week numbers, public holidays, personal events, and up to eight world clocks.

### Active Window, Media, Weather, Battery & Hot Corners
- **Active Window**: Optional zero-polling focused-window pill powered by YASB 3's native `ActiveWindowTracker`, with app icons and quick Minimize/Close controls.
- **Media**: Compact bar player with instant album-art color extraction, smooth crossfades, playback scale motion, optional audio visualizer, and word-synced (or line-synced) lyrics with smooth album-colored sliding fill, subtle active-word zoom, and offset adjustment.
- **Weather**: Current conditions, hourly curve, and 5-day forecast with city search and offline caching.
- **Wallpapers (`Alt+E`)**: Grid and slanted-carousel gallery with configurable transition styles (`Circle`, `Circle Top`, `Diamond`, `Split`, `Sweep`, `Zoom`, `Hyperspeed`), adjustable transition duration, and optional bar icon visibility.
- **Battery & Hot Corners**: Charge status, native Windows power-mode switching (`PowerModes`), customizable low/critical battery alerts, and screen-corner scroll gestures for volume and brightness.

## Screenshots

![Word-synced lyrics in horizontal and vertical views](docs/screenshots/media-lyrics.png)

![Calendar and weather popups](docs/screenshots/calendar-weather.png)

![Performance Monitor and battery popups](docs/screenshots/performance-battery.png)

![Setup wizard, Settings and wallpaper gallery](docs/screenshots/setup-settings-wallpapers.png)

## Requirements

- Windows 10 or 11.
- YASB Reborn 3.0.0 or newer.
- Google Sans and Material Symbols Rounded fonts (the setup wizard can install them).
- Matugen, only for Wallpaper Accent. See [matugen/README.md](matugen/README.md).

## Installation

Run `yasbc addons install byvineet.simplybar`, or install it from the YASB Addons window. A config addon replaces your YASB config folder; YASB backs up the old one first.

To install manually, back up `%USERPROFILE%\.config\yasb`, copy this repository's files into it and restart YASB.

## Your data and privacy

Settings, notes and events are stored on your PC in `%LOCALAPPDATA%\YASB\data\byvineet.simplybar`. Weather, city search, lyrics and holiday features contact online services and send what they need, such as the location, track details or country code.

## Credits and license

[MIT License](LICENSE). Adapted code, data sources and fonts are credited in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Weather data by [Open-Meteo](https://open-meteo.com/) (CC BY 4.0). See the [changelog](CHANGELOG.md) and [security policy](SECURITY.md).