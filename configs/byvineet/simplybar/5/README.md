# SimplyBar

A clean, customizable floating desktop bar for Windows, built as a config for [YASB Reborn](https://github.com/amnweb/yasb) 3.0.

SimplyBar replaces the usual row of utilities with one bar and a few slide-out panels: see the time, weather, music and battery at a glance, change Wi-Fi, Bluetooth and volume from the screen edge, and keep notes and tasks a shortcut away.

**Version 5.0.0** · [Changelog](CHANGELOG.md)

![SimplyBar desktop with Notes & Todo and Control Center open](docs/screenshots/simplybar-hero.png)

## What's inside

### On the bar

| Widget | What it does |
|---|---|
| Workspaces | Komorebi and GlazeWM workspaces with window icons. Komorebi adds a layout switcher. Hidden when neither is running. |
| Weather | Current conditions, hourly curve and 5-day forecast, with city search and offline caching. |
| Clock | Calendar with week numbers, public holidays, personal events and up to eight world clocks. |
| Active Window | Optional. The focused app, with a live preview; click it to bring the window forward. |
| Media | Playback controls, album-art colors, visualizer and word- or line-synced lyrics. |
| System Tray | Pinned and overflow tray icons. |
| Battery | Charge level, Windows power modes and low-battery alerts. |
| Connectivity | Wi-Fi, Bluetooth and volume at a glance. |
| Wallpapers | Gallery in grid or carousel view, with animated transitions (`Alt+E`). |
| Hot Corners | Scroll in the top corners to change brightness or volume. |

### At the screen edges

- **Control Center** (right edge, `Alt+Shift+C`): Wi-Fi networks, Bluetooth devices and their battery levels, output device and per-app volume, brightness, Night Light, microphone mute, Do Not Disturb, theme, snipping tool, notifications, power actions, a media player, extra quick tiles (such as Keep awake, Lock PC and Task Manager), and Pomodoro, Timer and Stopwatch.
- **Notes & Todo** (left edge, `Alt+Shift+N`): quick notes with Markdown, and tasks with priorities and due dates that can show on the calendar.
- **Performance Monitor** (left edge, lower half): CPU, GPU, memory, network and uptime, read only while the panel is open.

### Make it yours

- Dark, Light, or colors taken from your wallpaper (with Matugen).
- Vertical or horizontal sliders, three media player styles, tile size and Compact density in the Control Center.
- Any accent color (hex code or color picker), surface opacity, corner roundness, font, animation speed and Reduce motion.
- **Arrange Widgets** (right-click the bar) to drag widgets into place and reorder or hide Control Center sections.
- Searchable Settings, a guided first-run setup and optional global keyboard shortcuts for each widget.

## Screenshots

![Setup and Settings](docs/screenshots/setup-settings.png)

![Word-synced lyrics in horizontal and vertical views](docs/screenshots/media-lyrics.png)

![Calendar and weather popups](docs/screenshots/calendar-weather.png)

![Performance Monitor and battery popups](docs/screenshots/performance-battery.png)

## Requirements

- Windows 10 or 11
- YASB Reborn 3.0.0 or newer
- Google Sans and Material Symbols Rounded fonts (the setup wizard can install them)
- Optional: [Komorebi](https://github.com/LGUG2Z/komorebi) or [GlazeWM](https://github.com/glzr-io/glazewm) for Workspaces
- Optional: Matugen for wallpaper colors ([how to add it](matugen/README.md))

## Installation

Run `yasbc addons install byvineet.simplybar`, or install it from the YASB Addons window.

To install manually, copy the files from this repository into `%USERPROFILE%\.config\yasb` and restart YASB.

Either way, your YASB config folder is replaced. The addon installer backs up the old one; if you install manually, back it up first. When updating, reapply any edits you made to `config.yaml` and copy `matugen.exe` back into the `matugen` folder.

## Setup wizard

The wizard opens the first time SimplyBar starts. Every choice can be changed later, and you can select **Skip setup** to leave it. To run it again, open Settings and choose **Open wizard**.

1. **Welcome:** select **Install fonts** if Google Sans or Material Symbols Rounded is missing. No administrator access is needed. Restart YASB afterwards.
2. **Look:** choose Match wallpaper, Dark or Light, then set the accent color (Auto, hex code or color picker), bar and popup opacity, and animation speed. Match wallpaper needs `matugen.exe` in the `matugen` folder (see [matugen setup](matugen/README.md)).
3. **Widgets:** switch on the widgets you want. Workspaces needs Komorebi or GlazeWM.
4. **Weather & time:** search for your city, then choose Celsius or Fahrenheit and a 12- or 24-hour clock.
5. **Shortcuts:** optional. Click a shortcut and press the new keys, or press Esc to cancel.
6. **Finish:** shows how to open panels with the mouse and keyboard.

## Privacy

Settings, notes and events are stored on your PC in `%LOCALAPPDATA%\YASB\data\byvineet.simplybar`. Weather, city search, lyrics and holidays use online services and send only what they need, such as location, track details or country code. Lyrics requests to Lastwave also carry a random ID created on your PC, not linked to your name or account.

Keyboard shortcuts run through a small PowerShell helper, [hotkeys.ps1](widgets/bus/hotkeys.ps1), which registers those key combinations with Windows. It does not record your typing.

## License and credits

[MIT License](LICENSE). Adapted code, data sources and fonts are credited in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Weather data by [Open-Meteo](https://open-meteo.com/) (CC BY 4.0). To report a security issue, see the [security policy](SECURITY.md).
