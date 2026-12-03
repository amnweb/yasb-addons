<div align="center">

<img src=".github/screenshots/logo.gif" alt="yasbelestia" width="520">

# yasbelestia

**A [Caelestia](https://github.com/caelestia-dots/shell)-style shell for Windows, built on [YASB](https://github.com/amnweb/yasb) 3.0**

A thin frame around your screen, panels that grow out of it, and colours taken from your wallpaper.

[![YASB](https://img.shields.io/badge/YASB-3.0%20alpha-8aadf4?style=for-the-badge&logo=qt&logoColor=white)](https://github.com/amnweb/yasb)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078d4?style=for-the-badge&logo=windows11&logoColor=white)](https://www.microsoft.com/windows)
[![komorebi](https://img.shields.io/badge/komorebi-tiling-a6da95?style=for-the-badge)](https://github.com/LGUG2Z/komorebi)
[![matugen](https://img.shields.io/badge/matugen-Material%20You-f5a97f?style=for-the-badge)](https://github.com/InioX/matugen)
[![License: MIT](https://img.shields.io/badge/License-MIT-eed49f?style=for-the-badge)](LICENSE)

![Desktop](.github/screenshots/desktop.png)

</div>

## ✨ Features

- 🖼️ **Frame** – four bars drawn as one frame with rounded inner corners, on the main screen or on every screen.
- 🧩 **Workspaces** – [komorebi](https://github.com/LGUG2Z/komorebi) workspaces as pills; the active one shows its
  windows' icons. Above them, a live drawing of the layout that opens a layout picker and start/stop/reload/pause.
- 🪟 **Active window** – icon and title, with a live thumbnail on hover.
- 🔊 **Status pill** – sound and microphone, network, Bluetooth (hidden without an adapter), battery and
  notifications, each with its own panel.
- 📊 **Dashboard** – hover the top edge for an overview, media with synced lyrics ([lrclib](https://lrclib.net)),
  performance graphs and the weather.
- 🎛️ **Right edge** – notification toasts, a volume/brightness OSD, a session menu and a utilities panel with quick
  toggles, notification history, colour scheme, power mode and a Pomodoro timer.
- 🔎 **Launcher** – `Alt+Space` or a click on the bottom edge's middle: apps with their icons, `/` files, `=` maths, `>` system
  commands, `?` the web, and `:` the theme's actions (colour scheme, dark or light).
- 📝 **Notes and tasks** – hover the top edge's right end: quick notes to pin or edit in place, and tasks to tick
  off, shared with the Notes and Todo addons.
- 🌄 **Wallpapers** – a picker for pictures in your folders or a [Wallpaper Engine](https://www.wallpaperengine.io)
  playlist.
- 🎨 **Dynamic colours** – [matugen](https://github.com/InioX/matugen) turns the wallpaper into a Material You scheme
  for the bar, komorebi's window borders and, when installed, [tacky-borders](https://github.com/lukeyou05/tacky-borders).
- 🤖 **Claude usage** – your Claude plan limits on the dashboard, from Claude Code's sign-in.

## 📸 Screenshots

| Dashboard | Media |
|---|---|
| ![Dashboard](.github/screenshots/dashboard.png) | ![Media](.github/screenshots/media.png) |
| **Performance** | **Weather** |
| ![Performance](.github/screenshots/performance.png) | ![Weather](.github/screenshots/weather.png) |
| **Utilities** | **Wallpapers** |
| ![Utilities](.github/screenshots/utilities.png) | ![Wallpapers](.github/screenshots/wallpapers.png) |
| **Launcher** | **Small player** |
| ![Launcher](.github/screenshots/launcher.png) | ![Small player](.github/screenshots/player.png) |
| **Notes** | **Tasks** |
| ![Notes](.github/screenshots/notes.png) | ![Tasks](.github/screenshots/tasks.png) |
| **Welcome** | **Setup check** |
| ![Welcome](.github/screenshots/welcome.gif) | ![Setup check](.github/screenshots/setup.png) |

| komorebi | Tray | Sound |
|---|---|---|
| ![komorebi](.github/screenshots/komorebi.png) | ![Tray](.github/screenshots/systray.png) | ![Sound](.github/screenshots/sound.png) |
| **Network** | **Notifications** | **Clock** |
| ![Network](.github/screenshots/network.png) | ![Notifications](.github/screenshots/notifications.png) | ![Clock](.github/screenshots/clock.png) |

![Power menu](.github/screenshots/power.png)

## 📦 Requirements

- YASB 3.0 (the QML rewrite, alpha)
- komorebi and whkd
- Fonts: [Rubik](https://fonts.google.com/specimen/Rubik) and [Material Symbols Rounded](https://fonts.google.com/icons),
  downloaded from Google's repositories and installed in Windows for your user on the first start, without
  administrator rights
- Windows' "Automatically hide the taskbar" on, as the frame takes the taskbar's place (the guide turns it on)
- matugen – `cargo install matugen` (looked up on the `PATH`, then in `~/.cargo/bin`)
- Optional: Wallpaper Engine, tacky-borders, Claude Code signed in for the Claude card, and
  [PawnIO](https://pawnio.eu) for the CPU temperature on AMD Ryzen (see below)

## 🚀 Install

```powershell
yasbc addons install https://github.com/AshbornXS/yasbelestia
```

It replaces your config folder, which YASB first saves as a ZIP file in `~\.config\yasb-backups`, and restarts YASB.
YASB warns first, as the theme isn't in YASB's reviewed addons. The bars appear on the main screen, and the welcome
guide opens. Update it with `yasbc addons update ashbornxs.yasbelestia`.

Or with git, after backing up `~\.config\yasb`:

```powershell
git clone https://github.com/AshbornXS/yasbelestia "$env:USERPROFILE\.config\yasb"
yasbc reload
```

## 👋 First start

A welcome guide opens on the first start. It checks what the theme needs, picks the colours and the settings (the
weather's place, units, clock, screen recorder, wallpaper source, the screens the frame is on, YASB's update check
and the taskbar's auto-hide), shows where things are and offers the extras.
After an update it shows what changed instead. The bar menu opens the guide, its settings and the changes again.
The settings are kept in `%LOCALAPPDATA%\YASB\yasbelestia-settings.json`, so updates of the theme keep them.

The version is `version` in [manifest.json](manifest.json) and the notes are in [changelog.json](changelog.json): for a
new release, raise the one and add an entry to the other.

## ⌨️ Usage

| Where / key | What |
|---|---|
| Top edge, middle | Dashboard |
| Top edge, right end | Notes and tasks (click in the panel to type) |
| Right edge, middle | Volume and brightness |
| Right edge, bottom | Utilities |
| `Alt+Space`, or a click on the bottom edge's middle | Launcher (`hotkey` and `openOnHover` in [FrameLauncher.qml](widgets/FrameLauncher/FrameLauncher.qml)) |
| `Alt+Shift+U` | Session menu |
| `Alt+B` | Wallpaper picker, on the screen under the pointer |
| Right-click a bar | Bar menu, with the welcome guide and what's new |

## 🌄 Wallpapers

Set `source` at the top of [FrameWallpapers.qml](widgets/FrameWallpapers/FrameWallpapers.qml):

| `source` | Shows |
|---|---|
| `auto` (default) | Wallpaper Engine when it is installed, folders otherwise |
| `folders` | Pictures in `folders` (your Pictures folder when empty) |
| `wallpaperengine` | The Wallpaper Engine playlist named in `playlist` (`YASB`; every wallpaper until it exists) |

## 🌡️ CPU temperature

Windows only gives the CPU temperature to administrators. On AMD Ryzen with [PawnIO](https://pawnio.eu) installed,

```powershell
& "$env:USERPROFILE\.config\yasb\widgets\FrameDashboard\cpu-temp.ps1" -Install
```

asks for administrator rights once, downloads PawnIO's signed `AMDFamily17` module, copies it and the script to
`%ProgramFiles%\yasbelestia` and registers a startup task that runs the script as SYSTEM, writing the temperature
there for the dashboard. `-Uninstall` removes both. Without it the dashboard leaves the temperature out.

## 🎨 Colours

[FrameWallpaperSync](widgets/FrameWallpaperSync/FrameWallpaperSync.qml) watches Windows' wallpaper (Wallpaper Engine
sets it to a picture of what it shows) and runs [matugen/apply.ps1](matugen/apply.ps1):

| Template | Writes |
|---|---|
| `yasb-theme.template` | `themes/matugen.qml` |
| `tacky-colors.template` | komorebi's `border_colours` (saved and applied live) and the colour lines of `~\.config\tacky-borders\config.yaml` |

Edit the templates, not their output. The scheme variant and dark/light mode are picked in the utilities panel and
kept in `matugen/scheme.txt`. To colour more apps, add a `matugen/local.ps1`; `apply.ps1` runs it with matugen's
path, the picture, the mode and the scheme, and git ignores it.

## 🗂️ Layout

```
config.yaml   bars and which widgets they hold
layouts/      the frame, its shared popout and edge drawers, the bar menu
themes/       matugen.qml, generated from the wallpaper
widgets/      one folder per widget; Frame* are this theme's
matugen/      templates and apply.ps1
```

Each widget's options are the properties at the top of its QML file.

## 💜 Credits

- [Caelestia](https://github.com/caelestia-dots/shell), the design this follows
- [YASB](https://github.com/amnweb/yasb) by amnweb: `FrameMenu.qml` is based on its bar menu, and from its
  [addons](https://github.com/amnweb/yasb-addons), `HistoryGraph.qml` comes from hwmonitor, `PomodoroTimer.qml` from
  pomodoro, `claude-usage.ps1` from Claude Usage, and `NotesStore.qml` and `TodoStore.qml` from Notes and Todo, which
  keep the same files, so those addons' widgets show the same notes and tasks
- [Rubik](https://github.com/googlefonts/rubik) (SIL Open Font License 1.1) and
  [Material Symbols](https://github.com/google/material-design-icons) (Apache License 2.0), both by Google

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for the full text.
