# yasbelestia

A Caelestia-style frame for Windows, with panels that grow out of it and colours from your wallpaper

```
yasbc addons install ashbornxs.yasbelestia
```

A Caelestia-style shell for YASB 3: a thin frame around every screen, with panels that grow out of it and Material You colours taken from your wallpaper with matugen.

**Panels**
- Dashboard with media, lyrics, performance and weather
- Notifications
- Volume
- Utilities
- Launcher
- Wallpaper picker
- Notes and tasks

**Needs**
- komorebi
- whkd
- matugen
- The Rubik and Material Symbols Rounded fonts

A welcome guide checks them on the first start.

**What it reads and runs**
- PowerShell scripts for matugen, Wallpaper Engine and the setup check
- Lyrics from lrclib.net
- Claude plan limits from Claude Code's sign-in (api.anthropic.com), only if signed in
- OBS through its local WebSocket, only if picked as the recorder
- The optional CPU temperature (AMD Ryzen) asks for administrator rights to install a task that runs as SYSTEM through PawnIO

<!-- changes -->
## Changes

### Version 3 (2026-12-07)

Version 3

- Workspaces from GlazeWM and LeopardWM as well as komorebi, or Windows' virtual desktops without a window manager
- An app bar under the workspaces (off by default); right-click an app for its details, windows, jump list and actions
- Utilities panel redone as a control centre like Windows' quick settings, with Windows Update, winget, Scoop and theme updates
- Notifications grouped by app in stacks, with dismiss buttons and middle-click to dismiss; pop-ups from the same app stack
- Sound panel with each app's volume, output and microphone devices, and sliders that scroll
- komorebi's panel lists your whkd hotkeys, searchable, with buttons to edit whkdrc and restart whkd (from amnweb's WHKD Hotkeys)
- Calendars mark your country's public holidays
- Settings redone in a sidebar, with changeable shortcuts and a Colours section for the scheme and dark or light mode
- Performance page reads CPU and GPU temperature, clock, voltage and power through LibreHardwareMonitor with PawnIO
- Tray icons can be pinned from the panel; the weather's place changes from a pencil on its page
- Panels use less memory while closed
- Settings, colour scheme, notes and tasks are kept in YASB's data folder (%LOCALAPPDATA%\YASB\data); the old files move there on the first start
- Fewer background checks: temperatures are read only while the dashboard shows, external monitors' brightness only at start

### Version 2 (2026-12-02)

**Welcome guide**
- A new welcome guide in six pages: what the theme needs, colours, settings, where things are and extras
- Animations of the frame, with pictures of each panel and where it grows out of the screen
- The check of what's needed gives the command to install anything missing, ready to copy

**Fonts**
- Rubik and Material Symbols install themselves on the first start

**Settings**
- The frame is on the main screen by default; the guide's settings put it on every screen
- Settings for YASB's update check and for hiding the taskbar on its own, which the frame needs

**Fixes**
- The komorebi button hides when komorebi isn't installed
- The Pomodoro's buttons stay inside the utilities panel

### Version 1 (2026-12-01)

Initial release
