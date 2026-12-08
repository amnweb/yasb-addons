# SimplyBar

A clean, modular desktop bar and quick-settings suite for **YASB Reborn** on
Windows 10/11 — with a first-launch setup wizard, an integrated Settings
window, wallpaper-based theming and interactive widgets.

![SimplyBar Desktop Overview](docs/screenshots/bar-overview.png)

---

## Features

- **Floating bar and popouts** — modular top-bar islands with smooth
  spring-animated hover cards and click-to-open drawers.
- **First-launch setup wizard** — walks you through the bar's interactions,
  the widgets, your weather city and appearance, and only runs once. Reopen it
  any time from Settings.
- **Integrated Settings window** — a 7-page UI (General, Appearance, Widgets,
  Media, Weather, Behavior, About), opened from the Control Center. Your
  preferences live in SimplyBar's addon data folder
  (`%LOCALAPPDATA%\YASB\data\byvineet.simplybar`), separate from the
  installation, so updates never overwrite them.
- **Three appearance modes** — Wallpaper Accent (colors derived from your
  current wallpaper via Matugen), Dark, and Light.
- **Control Center** — live Wi-Fi and Bluetooth management (with connected
  device battery), volume/brightness sliders, quick toggles (Night Light,
  theme, microphone, do-not-disturb, snip), focus timers (Pomodoro, countdown,
  stopwatch) and grouped notifications. Opens from the status pill, the right
  screen edge, or `Alt+Shift+C`.
- **Media island** — now-playing card with artwork, playback controls, an
  audio visualizer, and synced lyrics from LRCLIB.
- **Weather** — current conditions, hourly strip and 5-day forecast from
  Open-Meteo, with built-in city search (no API key). Works without a
  configured city, and tells you clearly when you're offline.
- **Wallpapers gallery** (`Alt+E`) — pick wallpapers from your folder with
  carousel and grid modes, plus cached wallpaper palettes.
- **Hot corners** — scroll the top-left corner to change brightness, the
  top-right corner to change volume, with an on-screen indicator.

---

## Showcase

### Top Bar & Hover Popouts
![Top Bar and Popouts](docs/screenshots/top-bar-popout.png)

### Control Center
Wi-Fi & Bluetooth management (with connected device battery), volume and
brightness sliders, quick toggles, focus timers and grouped notifications.
![Control Center](docs/screenshots/control-center.png)

### Media Player & Synced Lyrics
Now-playing island with artwork, playback controls, visualizer, synced lyrics
and toggleable artwork accent.
![Media Player](docs/screenshots/media-player.png)

### Weather & Inline City Search
Current weather pill, hover summary, hourly temperature curve, 5-day forecast
and built-in city search — plus a clear offline state with a retry button.
![Weather Drawer](docs/screenshots/weather-drawer.png)

### Wallpapers Gallery (`Alt+E`)
Interactive wallpaper selector with carousel and grid modes and automatic
palette caching.
![Wallpapers Gallery](docs/screenshots/wallpapers-gallery.png)

### Onboarding & Settings
First-launch setup wizard and the 7-page Settings interface.
![Settings UI](docs/screenshots/settings-ui.png)

---

## Requirements

- Windows 10 or Windows 11
- [YASB Reborn](https://github.com/amnweb/yasb) **3.0.0 or newer** (the
  alpha/preview builds that include the QML widget and addons system) —
  see the [documentation](https://docs.yasb.dev/) for installation

### Required

| Dependency | Why |
| --- | --- |
| [YASB Reborn](https://github.com/amnweb/yasb) | the status bar SimplyBar configures. Get it from its official repository or docs; no unofficial builds are needed. |

That's it. Everything below is optional.

### Optional

| Dependency | What it adds | Official source |
| --- | --- | --- |
| Material Symbols Rounded (font) | correct icon rendering — every icon in SimplyBar is a Material Symbols name | [Google Fonts icons](https://fonts.google.com/icons) / [repo](https://github.com/google/material-design-icons) |
| Google Sans (font) | SimplyBar's text typeface; any UI font can be substituted | [Google Fonts](https://fonts.google.com/) |
| [Matugen](https://github.com/InioX/matugen) | **Wallpaper Accent** mode — colors generated from your wallpaper. Without it, use Dark or Light mode (or Windows accent) | [Releases](https://github.com/InioX/matugen/releases) |

Fonts and the Matugen binary are **never bundled** in this repository. The
onboarding wizard can download them for you, or you can install them manually
(see below).

SimplyBar stays fully usable without any of these: without the icon font the
icons fall back to text (everything else works), and without Matugen the bar
simply uses Dark/Light mode.

---

## Installation

### Through YASB's addon system

With YASB Reborn installed:

```
yasbc addons install https://github.com/byvineet/simplybar
```

You can also browse and install addons from the Addons window in YASB's tray
menu. SimplyBar can be installed directly from this repository. Submission to the official [yasb-addons](https://github.com/amnweb/yasb-addons) collection is planned — until it is
listed there, installing from the GitHub link above works the same way, with
YASB noting that the addon comes from outside the collection.

**Important:** SimplyBar is a *config addon* — it replaces your entire YASB
configuration folder (`%USERPROFILE%\.config\yasb`). Before replacing it,
YASB asks for confirmation and saves your current configuration as a dated
ZIP in `%USERPROFILE%\.config\yasb-backups`, so you can go back any time.
Your `.env` file and YASB's logs are left untouched.

### Manual install

1. Back up your existing configuration at `%USERPROFILE%\.config\yasb`.
2. Copy this repository's files (not the `.git` folder) into
   `%USERPROFILE%\.config\yasb`.
3. Restart YASB (`yasbc stop` then `yasbc start`, or use the tray menu).

To remove SimplyBar: uninstall it like any config (`yasbc` or by deleting the
folder), restore a backup from `yasb-backups` if you had one, and optionally
remove SimplyBar's data folder (`%LOCALAPPDATA%\YASB\data\byvineet.simplybar`)
and run
`fonts\manage-fonts.bat` → *Uninstall fonts* to remove fonts SimplyBar
installed.

---

## First-time setup

On first launch the **Welcome Wizard** opens by itself. It's six short pages:

1. **Welcome & fonts** — optionally install the fonts in one click, or skip.
2. **Understanding the bar** — what hovering, clicking and the hot corners do.
3. **Widgets** — a one-line summary of each widget.
4. **Weather** — search and pick your city (or set it later in the widget).
5. **Appearance** — Wallpaper Accent, Dark or Light; optionally install
   Matugen here.
6. **Finish.**

Every optional step can be skipped; the wizard's *Skip* button (top right)
ends setup immediately. The wizard can be reopened later from
**Settings → General → Open Wizard**.

### Manual font setup

If you skip the automatic install:

- **Material Symbols Rounded** (icons — the important one): download the
  variable font from the [official repo](https://github.com/google/material-design-icons/releases)
  (file `MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf`) and double-click
  it → *Install*. Or run `fonts\manage-fonts.bat` and choose *Install*.
- **Google Sans** (text): from [Google Fonts](https://fonts.google.com/) —
  run `fonts\manage-fonts.bat`, which fetches it from Google's official
  repository.

The font installer installs for the current user only (no administrator
rights), skips fonts you already had, and its uninstaller removes only the
fonts it installed itself.

### Manual Matugen setup

Download `matugen.exe` from [Matugen releases](https://github.com/InioX/matugen/releases)
and place it in the `matugen\` folder inside your SimplyBar install (or
anywhere on your `PATH`). Once present, Wallpaper Accent starts working after
a YASB restart.

---

## Configuration & customization

Most users never need to edit a file:

- Open the **Control Center** (status pill, right screen edge, or
  `Alt+Shift+C`) and click the **Settings** icon.
- Preferences are stored in SimplyBar's addon data folder
  (`%LOCALAPPDATA%\YASB\data\byvineet.simplybar`) — outside the installation
  directory, so addon updates keep your settings.
- Advanced users can edit bars, screens and widget placement in
  [`config.yaml`](config.yaml); [`config.example.yaml`](config.example.yaml)
  is a clean template to start from. Widgets live in `widgets/` and are plain
  QML — YASB hot-reloads them on save.

---

## Troubleshooting

- **Icons show as text or boxes** — install Material Symbols Rounded (see
  above) and restart YASB.
- **Wallpaper Accent doesn't update** — check that your wallpaper folder
  exists (default `%USERPROFILE%\Pictures\Wallpapers`, changeable in
  **Settings → Widgets**), that `matugen\matugen.exe` is present, and that
  your theme mode is *Wallpaper Accent*.
- **Weather shows "No internet"** — that's the offline state; reconnect and
  press **Retry** in the weather drawer, or just wait a moment. If it says
  *Set location*, click the widget and pick your city.
- **Media island is gone** — it only appears while something titled is
  playing.
- **Autostart toggle fails in Settings** — make sure `yasbc.exe` is reachable
  on your `PATH`, or toggle autostart from YASB's tray menu.
- **Check logs** — run `yasbc log` in a terminal for QML or runtime messages.
  The log file also sits in your config folder as `yasb.log` (never committed).

---

## Privacy & external services

SimplyBar has **no built-in analytics or telemetry** — no usage reporting, no
crash reporting, no accounts, and no server of SimplyBar's own. It works
offline, and nothing about how you use it is sent anywhere by SimplyBar
itself.

That said, SimplyBar is not a fully offline program. A few features are online
by nature, and using them means contacting external services and sending the
small amount of information those features need:

| Service | When | What is sent |
| --- | --- | --- |
| [Open-Meteo](https://open-meteo.com/) | weather refresh (every 15 min) and city search | your chosen city's coordinates (or the city name you typed, for search). No API key needed. |
| [LRCLIB](https://lrclib.net/) | only while the lyrics pane is open | the playing track's title and artist |
| [GitHub](https://github.com/) | only when you click *Install* for Matugen or the fonts in the wizard, or when the font installer downloads them | standard download requests |

These requests go directly from your PC to those services. In addition to
feature-specific information, external providers may receive standard
connection metadata, such as your IP address and request details, as part
of normal network communication. SimplyBar does not control what external
providers log or retain. Please refer to their respective privacy policies
for details.

SimplyBar does not add its own analytics or telemetry to these requests.

Weather results and lyrics are kept in memory and are not written to disk by
SimplyBar. Everything SimplyBar does store — settings, the wallpaper palette
cache, the Pomodoro state, and font/Matugen install state — stays local, in
this addon's data folder (`%LOCALAPPDATA%\YASB\data\byvineet.simplybar`).
The Night Light toggle in the Control Center reads and writes its setting in
your own `HKCU` registry (the standard user-level Windows setting — no admin
rights, no system-wide changes). The font installer registers per-user fonts
in `HKCU` as well. Nothing runs in the background beyond YASB itself; Matugen
and the install helpers run only when triggered and exit when done.

SimplyBar is offline-friendly: with no connection, weather shows a clear
offline state (cached data, clearly marked, if any) and the rest of the bar
keeps working.

---

## Third-party acknowledgements

SimplyBar adapts code from **YASBElestia** by AshbornXS (MIT) — the popout
panel, the island drawer and the bar layout — and its Pomodoro timer, which
traces back to the **amnweb.pomodoro** addon (MIT). Icons are Material Symbols
(Apache-2.0), text uses Google Sans (OFL-1.1); both are optional downloads,
never bundled. Weather by Open-Meteo, lyrics by LRCLIB, wallpaper colors by
Matugen. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details.

---

## License

Licensed under the [MIT License](LICENSE) — Copyright (c) 2026 Vineet.
Third-party components keep their own licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## Contributing

Bug reports, fixes and ideas are welcome — see
[CONTRIBUTING.md](CONTRIBUTING.md) for how to report issues and set up a
development copy.
