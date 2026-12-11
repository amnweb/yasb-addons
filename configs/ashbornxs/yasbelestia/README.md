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
