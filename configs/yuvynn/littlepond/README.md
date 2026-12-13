# LittlePond

A YASB 3.0 sidebar theme inspired by Pond (bflycomputer/pond-interface).

```
yasbc addons install yuvynn.littlepond
```

A floating card-stack sidebar theme for YASB 3.0 inspired by Pond, featuring between Expanded (156px) and Compact (48px) modes, 5 built-in palettes (`wisteria`, `north`, `hazel`, `daylight`, `unthemed`), and interactive Windows 11 system popups.

Includes widgets: 
- PondClock
- PondWeather
- PondMinimap
- PondMedia
- PondNotifications,
- PondQuickBar (Mic mute, DND, Pomodoro)
- PondSystem
- PondGPU
- PondOBS
- PondControls (Wi-Fi, Audio/Mixer, Settings & Power Menu, Collapse/Expand).

Requirements:
- Windows 11 (uses Segoe UI Variable, Segoe Fluent Icons, Consolas, and PowerShell for system actions)
- YASB 3.0 (Qt Quick / QML)
- IBM Plex Serif font (recommended for headings), Onest (for body text), and Advent Pro (for clock widget)

Reads/writes:
- Uses PowerShell to save theme preferences, keybinds, wallpaper state, and config thickness.
- Weather and system monitoring widgets use YASB's built-in services.

Notes:
If you want default wallpaper download from [Pond Wallpaper](https://github.com/bflycomputer/pond-interface/tree/main/wallpaper/included) and drop to your config folder `%USERPROFILE%\.config\yasb\widgets\PondShared\assets\wallpapers`

Credits:
Pond Interface: https://github.com/bflycomputer/pond-interface
Butterfly / Pond Website: https://butterfly.so/
