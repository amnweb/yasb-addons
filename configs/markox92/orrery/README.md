# Orrery

A floating bar of gauge rings, a stacked clock and a dashboard, with nine colour schemes and a settings window to move it to any edge

```
yasbc addons install markox92.orrery
```

# Orrery

A floating bar for YASB 3, built from rings and orbits. It starts as a rail on the left edge of the screen and moves
to any edge from its settings window, with nine colour schemes, each in dark and light.

## On the rail

- **OrreryHub**: a small orrery whose planets turn while you point at it. A badge counts your notifications, and
  the planets turn for a moment when a new one comes in. A click opens the dashboard; a right-click opens the
  settings.
- **OrreryLaunch**: YASB's own Quick Launch, centred across the bar.
- **OrreryDesktops**: your virtual desktops as dots. The one in view stretches into a pill. Click a dot to go
  there, scroll to step through them, middle-click to add one.
- **OrreryClock**: the hours stacked over the minutes, with the weekday and day under them. A click opens a calendar.
- **Systray**: YASB's own tray.
- **OrreryGauges**: rings for the CPU, memory, battery and volume. Hover a ring for its value. Scroll the volume ring
  to change it and click it to mute. The other rings open Task Manager or power settings.
- **OrreryPower**: a power button. Sign out, restart and shut down ask for a second click.

## The dashboard

Your picture, name and uptime, a large clock with the weather, rings for the CPU, memory, GPU and battery,
what's playing with its cover and controls, volume and brightness sliders, do not disturb and dark mode switches, and
power buttons. Beside them, your notifications, which you can open, dismiss or clear, and your wallpapers, to set one
or pick one at random. Its readers run only while it is open.

## Settings

Click the gear in the dashboard, or right-click the orrery:

- **Position**: left, right, top or bottom. Orrery rewrites the lines of `config.yaml` marked `# orrery-...`, and
  YASB reloads its bars. The slots are `start`, `middle` and `end` on every edge, so the widgets stay as they are.
- **Colour scheme**: Brass, Nebula, Tide, Ember, Moss, Rose, Cobalt, Graphite or Frost. Every ring follows the scheme's accent.
- **Appearance**: follow Windows' mode or keep dark or light, use Windows' accent colour, the accent seam, the bar's
  opacity and its corner roundness.
- **Weather**: search for your town or city, and choose °C or °F.
- **Wallpapers**: the folder the dashboard's wallpapers come from; the Pictures folder until you choose one.

These are kept in Orrery's data folder in `%LOCALAPPDATA%\YASB\data`.

## Change it

- The palettes: `widgets\OrreryHub\OrreryStore.qml`. Fonts and the rest of the theme: `themes\orrery.qml`.
- The bar's shape: `layouts\orrery.qml`.
- Each widget's options, with their defaults, are at the top of its file in `widgets\`.

## What it reads and runs

Orrery reads the CPU, memory, GPU, battery, volume, brightness, media, virtual desktops, notifications and the images
in your wallpaper folder through YASB's services, and your account name and picture from Windows. It can set your
wallpaper, Windows' dark mode and do not disturb when you ask it to. The weather and the place search come from
Open-Meteo, through YASB's weather service, while the dashboard or the settings are open. It starts `taskmgr.exe` and the Windows power settings page when you click
those rings. Its settings window writes its choices to `settings.json` in Orrery's data folder, and a change of
position rewrites the marked lines of `config.yaml`. It sends nothing else anywhere and writes no other files.

<!-- changes -->
## Changes

### Version 1 (2026-12-09)

Initial release
