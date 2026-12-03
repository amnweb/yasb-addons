# WHKD Hotkeys

Shows your whkd hotkeys in one window, where you can filter, add and change them by pressing the keys

```
yasbc addons install amnweb.whkd
```

Shows all your [whkd](https://github.com/LGUG2Z/whkd) hotkeys in one window, grouped by the comments in your `whkdrc`.

- Filter by key, command or category
- Click a hotkey to change it, and press the new keys instead of typing them
- Add hotkeys and categories, and give a hotkey its own command in some apps
- Set the shell and the hotkey that pauses whkd

**Needs:** whkd, and the Segoe Fluent Icons font, which comes with Windows 11.

**Options:** at the top of `Whkd.qml`. Set `hotkey`, such as `"alt+h"`, to open the window with keys. Change `restartCommand` if you start whkd in another way.

**What it does on your PC:**

- It reads `whkdrc`, and changes it only when you save.
- To record keys, it runs a small PowerShell script (`record.ps1`) that reads the keyboard until you press a combination, for 10 seconds at most. Some antivirus apps may warn about it.
- **Restart whkd** closes whkd and starts it again, so it uses your changes.

<!-- changes -->
## Changes

### Version 1 (2026-12-03)

Initial release
