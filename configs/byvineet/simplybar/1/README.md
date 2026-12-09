# SimplyBar

A clean, modular desktop bar and quick-settings suite for **YASB** on Windows 10/11 — featuring a first-launch setup wizard, an integrated Settings UI, wallpaper-based theming, and interactive widgets.

<!-- Add your main bar screenshot here -->
![SimplyBar Desktop Overview](docs/screenshots/bar-overview.png)

---

## Features

- **Clean Floating Bar & Popouts**: Modular top-bar islands with smooth spring-animated hover cards and click-to-open drawers.
- **First-Launch Setup Wizard**: Guides new users through bar interactions, hot corners, included widgets, weather city setup, and theme/media accent preferences. Runs only once on initial setup and can be reopened anytime from Settings.
- **Integrated Settings Window**: 7-page Settings UI (General, Appearance, Widgets, Media, Weather, Behavior, About) accessible from Control Center with persistent storage in `%LOCALAPPDATA%\YASB\user-settings.json`.
- **Three Appearance Modes**:
  - **Wallpaper Accent**: Automatically derives an accent palette from your current wallpaper.
  - **Dark**: Deep neutral dark surfaces with high-contrast text.
  - **Light**: Crisp light surfaces with dark text.
- **Hot Corners**:
  - **Top-left corner**: Scroll mouse wheel to adjust display brightness with an on-screen pill indicator.
  - **Top-right corner**: Scroll mouse wheel to adjust system volume with an on-screen pill indicator.

---

## Showcase

### Top Bar & Hover Popouts
<!-- Replace with screenshot of the top bar and a hover popout -->
![Top Bar and Popouts](docs/screenshots/top-bar-popout.png)

### Control Center
Live Wi-Fi & Bluetooth management (with connected device battery reporting), volume/brightness sliders, quick toggles (Night Light, Theme, Microphone, Do Not Disturb, Snip), Focus & Time (Pomodoro, Countdown Timer, Stopwatch), and grouped notifications.
<!-- Replace with screenshot of the Control Center panel -->
![Control Center](docs/screenshots/control-center.png)

### Media Player & Synced Lyrics
Now-playing island with circular artwork, playback controls, audio visualizer, synced lyrics, and toggleable dynamic artwork accent.
<!-- Replace with screenshot of the Media widget and lyrics -->
![Media Player](docs/screenshots/media-player.png)

### Weather & Inline City Search
Current weather pill, hover summary, hourly temperature curve, 5-day forecast, and built-in city search (no API key required).
<!-- Replace with screenshot of the Weather drawer -->
![Weather Drawer](docs/screenshots/weather-drawer.png)

### Wallpapers Gallery (`Alt+E`)
Interactive wallpaper selector with carousel and grid modes plus automatic palette caching.
<!-- Replace with screenshot of the Wallpapers gallery -->
![Wallpapers Gallery](docs/screenshots/wallpapers-gallery.png)

### Onboarding & Settings
First-launch setup wizard and 7-page Settings interface.
<!-- Replace with screenshots of Onboarding and Settings -->
![Settings UI](docs/screenshots/settings-ui.png)

---

## Requirements

- **Windows 10 or Windows 11**
- **YASB Reborn v3.0.0+** (`yasb.exe` / `yasbc.exe`)
- **Fonts** *(required for the intended appearance)*: `Google Sans` and `Material Symbols Rounded` — installed per-user from the official Google Fonts and Google Material Design Icons repositories via the Welcome Wizard’s **Appearance & Dependencies** page or `fonts\manage-fonts.bat` (font binaries are not bundled).
- **Matugen** *(optional)*: Used only for **Wallpaper Accent** mode. Download the Windows build from [Matugen Releases](https://github.com/InioX/matugen/releases) and save it as `matugen\matugen.exe`, or make it available on `PATH` (not bundled in the repo).

---

## Installation

1. **Install YASB Reborn** (v3.0.0 or newer).
2. **Back up** your existing configuration at `%USERPROFILE%\.config\yasb` if present.
3. **Clone or copy** this repository into `%USERPROFILE%\.config\yasb`:
   ```powershell
   git clone https://github.com/<your-username>/SimplyBar.git "$env:USERPROFILE\.config\yasb"
   ```
4. **Start or restart YASB**:
   ```powershell
   yasbc stop
   yasbc start
   ```
5. On first launch, the **Welcome Wizard** will open automatically. On the **Appearance & Dependencies** page, install `Google Sans` and `Material Symbols Rounded` using the font installer. The page shows each font's individual status, live download progress, and installation log. Matugen is optional; download it manually from [Matugen Releases](https://github.com/InioX/matugen/releases) if you want Wallpaper Accent. You can also run `fonts\manage-fonts.bat` anytime.

---

## Configuration & Personalization

Most users do not need to edit any files manually:

- Open **Control Center** (click the status pill, hover the right screen edge, or press `Alt+Shift+C`) and click the **Settings** icon.
- User preferences are stored in `%LOCALAPPDATA%\YASB\user-settings.json`, separate from the installation directory, so updates will not overwrite your settings.
- Advanced users can customize bar layout, screens, and hotkeys in [`config.yaml`](config.yaml) (see [`config.example.yaml`](config.example.yaml) for the clean default template).

---

## Project Structure

```text
├── config.yaml                 # Active bar & widget configuration
├── config.example.yaml         # Clean default configuration template
├── docs/screenshots/           # Screenshots for documentation
├── fonts/                      # Shared PowerShell font installer and .bat launcher
├── layouts/                    # Bar, edge, popout, and drawer layouts
├── matugen/                    # Wallpaper color extraction binary
├── themes/                     # Base theme tokens (yasb.qml)
└── widgets/
    ├── battery/                # Battery status pill & ring popout
    ├── bus/                    # ControlBus singleton, Onboarding, and Settings UI
    ├── clock/                  # Clock pill & calendar drawer
    ├── controlcenter/          # Edge Quick Settings, focus timers & notifications
    ├── hotcorners/             # Top-left/top-right scroll wheel zones
    ├── media/                  # Now-playing island, visualizer, and lyrics
    ├── statuspill/             # Top-bar Wi-Fi, Bluetooth & volume pill
    ├── systray/                # System tray widget
    ├── wallpapers/             # Wallpaper gallery & palette runner
    └── weather/                # Weather pill, Open-Meteo & forecast drawer
```

---

## Troubleshooting

- **Icons appear as text or boxes**: Install `Material Symbols Rounded` using the Welcome Wizard or `fonts\manage-fonts.bat`, then restart YASB. If installation fails, review the font installer log in the Welcome Wizard; the shared PowerShell installer is `fonts\install-fonts.ps1`.
- **Wallpaper Accent doesn't update**: Ensure your wallpaper folder exists (default `%USERPROFILE%\Pictures\Wallpapers`, configurable in **Settings → Widgets**) and that `matugen\matugen.exe` is present.
- **Weather shows "Set location"**: Click the Weather widget and use **Change City** to search and select your city, or configure it in **Settings → Weather**.
- **Check logs**: Run `yasbc log` in a terminal to inspect QML or runtime messages.

---

## Uninstallation

1. Stop YASB: `yasbc stop`
2. Disable autostart if enabled: `yasbc disable-autostart`
3. Remove `%USERPROFILE%\.config\yasb` and optionally `%LOCALAPPDATA%\YASB\user-settings.json`.
4. Optionally run `fonts\manage-fonts.bat` and choose **2. Uninstall fonts**.

---

## License

Licensed under the [MIT License](LICENSE) — **Vineet**.
