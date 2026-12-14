# SimplyBar

SimplyBar is a customizable floating desktop bar for Windows, built for **YASB Reborn**. It brings everyday desktop controls, live information, quick notes, and a command palette into one cohesive, translucent interface along the edges of your screen.

**Version 2.0.0**

![SimplyBar desktop overview](docs/screenshots/bar-overview.png)

## What SimplyBar does

### A modular floating bar

Keep the widgets you use and hide the ones you do not. Arrange supported widgets across the left, center, and right sections of the bar directly from Settings. Every popout and edge drawer shares one translucent surface style and motion language.

### Quick settings and Control Center

The right-edge Control Center brings together Wi-Fi and Bluetooth management (including connected device battery levels), audio output and volume controls, brightness, Night Light, theme mode, microphone mute, Do Not Disturb, snipping, power actions, notifications, and Focus & Time tools (Pomodoro sessions, countdowns, and a stopwatch).

### Notes & Todo

The left-edge Notes & Todo drawer keeps quick notes, tasks, priorities, and calendar-synced items one hover or shortcut (`Alt+Shift+N`) away.

### SimplyEnter command palette

Press `Alt+Space` to open SimplyEnter—a centered quick launcher for toggling bar panels and Windows settings, evaluating inline math (`=`), launching apps or commands (`>`), and searching the web (`?`).

### Clock, calendar, and world clocks

The clock popout includes a monthly calendar, world clocks for up to eight time zones, public holidays for your selected country, and personal events with categories. Upcoming events and holidays open in separate scrollable lists.

### Music and media

Control media playback, view album artwork, and use the compact audio visualizer on the bar. The expanded player adds a 36-band visualizer, synchronized lyrics with adjustable timing offset, and optional artwork-driven accent colors. Scroll over the compact media island to adjust volume.

### Weather and wallpapers

Weather provides current conditions, an hourly curve, and a five-day forecast with inline city search and offline forecast caching. The wallpaper gallery (`Alt+E`) lets you browse and apply wallpapers in grid or carousel views, with optional Material You accent extraction via Matugen alongside built-in Dark and Light modes.

### Battery and Hot Corners

The battery widget shows charge status, power-mode controls, and configurable low and critical battery alerts. Hot Corners let you assign brightness, volume, or no action to each top screen corner with adjustable zone size and scroll steps.

## Screenshots

### Bar and popouts
![Bar and popouts](docs/screenshots/top-bar-popout.png)

### Control Center
![Control Center](docs/screenshots/control-center.png)

### Media player
![Media player](docs/screenshots/media-player.png)

### Weather
![Weather](docs/screenshots/weather-drawer.png)

### Wallpapers
![Wallpaper gallery](docs/screenshots/wallpapers-gallery.png)

### Setup and settings
![Setup wizard](docs/screenshots/onboarding.png)
![Settings](docs/screenshots/settings-ui.png)

## Requirements

- Windows 10 or Windows 11.
- YASB Reborn v3.0.0 or newer.
- Google Sans and Material Symbols Rounded fonts for the intended appearance. Install them during setup or later with `fonts\manage-fonts.bat`.
- Matugen is optional and is only needed for Wallpaper Accent. Dark and Light themes work without it.

SimplyBar's included features do not require you to enter API keys. Online features (such as weather, lyrics, and public holidays) need an internet connection, and previously saved weather and holiday data remain visible while offline.

## Installation

### Through YASB Addons

1. Open **YASB Addons → Config** (or run `yasbc addons install byvineet.simplybar`).
2. Follow the first-launch setup wizard.

### Manual installation

1. Install [YASB Reborn](https://github.com/amnweb/yasb) v3.0.0 or newer.
2. Back up your existing YASB configuration, if you have one.
3. Download this repository and place its contents in your YASB configuration folder (`%USERPROFILE%\.config\yasb`).
4. Restart YASB.
5. Follow the setup wizard and install the recommended fonts.

## Personalizing SimplyBar

Open the **Control Center** and select **Settings** (or run it from SimplyEnter):

- **General**: Toggle Windows autostart, reopen the setup wizard, or restore default settings.
- **Appearance**: Choose Wallpaper Accent, Dark, or Light mode, pick a custom accent color, and adjust surface opacity and bar corner radius.
- **Widgets**: Show or hide widgets, move bar widgets between Left, Center, and Right slots, and configure hotkeys, weather units/city, world clocks, calendar holidays, battery alerts, Hot Corners, and SimplyEnter.

User preferences are stored in `%LOCALAPPDATA%\YASB\data\byvineet.simplybar\user-settings.json` so configuration updates do not overwrite your personal settings.

For Wallpaper Accent, place a Windows Matugen executable named `matugen.exe` in the `matugen` folder. Matugen is optional and is not bundled with SimplyBar.

## Troubleshooting

- **Icons look incorrect:** Install the recommended fonts via the setup wizard or `fonts\manage-fonts.bat`, then restart YASB.
- **Wallpaper Accent is unavailable:** Check that `matugen.exe` is in the `matugen` folder. Dark and Light themes do not require it.
- **Weather has no location:** Open the Weather drawer and click **Change City**.
- **A widget does not respond:** Restart YASB and check its log (`yasbc log`) for details.

## Privacy

Widget preferences, notes, and personal calendar events are stored locally on your device. Online features send only the data required for the action you trigger (such as your selected city for weather or current track metadata for lyrics). Before sharing desktop screenshots, verify that they do not reveal network names, device names, notifications, or other private details.

## Release notes

- [Changelog](CHANGELOG.md)

## License

SimplyBar is licensed under the [MIT License](LICENSE). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for required third-party notices.
