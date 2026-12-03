# yasbelestia

A Caelestia-style frame for Windows, with panels that grow out of it and colours from your wallpaper

```
yasbc addons install ashbornxs.yasbelestia
```

A Caelestia-style shell for YASB 3: a thin frame around every screen, with panels that grow out of it (dashboard with media, lyrics, performance and weather; notifications; volume; utilities; launcher; wallpaper picker; notes and tasks) and Material You colours taken from your wallpaper with matugen. Needs komorebi, whkd, matugen, and the Rubik and Material Symbols Rounded fonts; a welcome guide checks them on the first start.
What it reads and runs: PowerShell scripts for matugen, Wallpaper Engine and the setup check; lyrics from lrclib.net; Claude plan limits from Claude Code's sign-in (api.anthropic.com), only if signed in; OBS through its local WebSocket, only if picked as the recorder. The optional CPU temperature (AMD Ryzen) asks for administrator rights to install a task that runs as SYSTEM through PawnIO.

<!-- changes -->
## Changes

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
