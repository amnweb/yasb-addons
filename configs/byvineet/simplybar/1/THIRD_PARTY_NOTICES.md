# Third-Party Notices

SimplyBar is original work by Vineet, licensed under the MIT License (see
[LICENSE](LICENSE)). Parts of it are adapted from other MIT-licensed projects,
and it relies on optional fonts and external services listed here. This file
keeps the attribution those projects require. Each third-party component keeps
its own license; nothing here is relicensed by SimplyBar.

## Adapted code

### YASBElestia (config for YASB)

- Source: <https://github.com/amnweb/yasb-addons> (published as the config
  addon `ashbornxs.yasbelestia`)
- Author: AshbornXS
- License: MIT License, Copyright (c) 2026 AshbornXS — permits use, copying,
  modification and redistribution with this notice preserved.

Parts of SimplyBar's layouts and widgets were adapted from YASBElestia and
then modified. The most closely derived files:

| SimplyBar file | Derived from |
| --- | --- |
| `layouts/Popout.qml` | YASBElestia `layouts/Popout.qml` |
| `layouts/YasbIslandDrawer.qml` | YASBElestia `layouts/FrameDrawer.qml` |
| `layouts/bar.qml` | YASBElestia `layouts/frame.qml` |
| `widgets/controlcenter/PomodoroTimer.qml` | YASBElestia `widgets/FrameUtilities/PomodoroTimer.qml` |

Design patterns (the edge drawer, hover popout, control-center structure and
media island) also follow YASBElestia's approach, rewritten and restyled for
SimplyBar.

### amnweb.pomodoro (widget addon for YASB)

- Source: the `amnweb.pomodoro` addon published in
  <https://github.com/amnweb/yasb-addons> (`widgets/amnweb/pomodoro/`)
- Author: amnweb, who also maintains the yasb-addons repository
- License: MIT License, Copyright (c) 2026 amnweb — the repository's
  [LICENSE](https://github.com/amnweb/yasb-addons/blob/main/LICENSE) applies
  to the addons published in it; its contributing guide states "addons in
  yasb-addons are published under the MIT License". The addon package itself
  carries no separate license file, so the repository license is the terms
  under which the code is published.

`widgets/controlcenter/PomodoroTimer.qml` descends from this addon through
YASBElestia (see above): YASBElestia's MIT-licensed
`widgets/FrameUtilities/PomodoroTimer.qml` carries the timer with attribution
("From the amnweb.pomodoro addon (MIT, github.com/amnweb/yasb-addons),
unchanged"), and SimplyBar adapted it further — the persistent state moved
into this addon's data folder, and end-of-part notifications are handled by
SimplyBar's own Control Center instead of the addon's Notifier calls.

### YASB itself

- Source: <https://github.com/amnweb/yasb> (license: see its repository)
- Role: the application SimplyBar configures. SimplyBar does not include or
  redistribute YASB's code or binaries; it only runs on top of it.

## Fonts (downloaded at runtime, never bundled)

Both fonts are downloaded from their official sources by the optional font
installer — no font binaries are distributed inside this repository.

### Google Sans

- Source: <https://github.com/google/fonts/tree/main/ofl/googlesans>
- License: SIL Open Font License 1.1, Copyright 2025 The Google Sans Project
  Authors (<https://openfontlicense.org>)
- Use in SimplyBar: text font. Any similar UI font (for example Segoe UI
  Variable) can be substituted in `themes/yasb.qml`.

### Material Symbols Rounded

- Source: <https://github.com/google/material-design-icons> (variable font)
- License: Apache License 2.0, Copyright Google LLC
- Use in SimplyBar: every icon. SimplyBar's icons are Material Symbols
  ligature names, so this font is the one that matters for correct rendering.

## External services

SimplyBar itself does not run a server and does not collect data. These are
the services its widgets talk to (see the README's privacy section for what
is sent):

- **Open-Meteo** — weather and city search. <https://open-meteo.com/>
- **LRCLIB** — synced lyrics for the media widget. <https://lrclib.net/>
- **GitHub** — optional Matugen download during onboarding.
  <https://github.com/InioX/matugen>
- **google.com / github.com font sources** — optional font download during
  onboarding (see above).

Matugen (by InioX, GPL-2.0 — <https://github.com/InioX/matugen>) is an
optional external program downloaded from its official releases; it is never
bundled with SimplyBar.
