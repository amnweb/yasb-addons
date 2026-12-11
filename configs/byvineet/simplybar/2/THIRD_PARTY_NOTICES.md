# Third-Party Notices

SimplyBar is original work by Vineet and is licensed under the MIT License. See [LICENSE](LICENSE).

Some files contain code adapted from other MIT-licensed projects. SimplyBar also supports optional fonts and tools that are distributed under their own licenses. These components retain their respective licenses and attributions. Nothing in this document changes those terms.

## Adapted code

### YASBElestia

- Source: [YASB Addons](https://github.com/amnweb/yasb-addons), published as the `ashbornxs.yasbelestia` config addon.
- Original author: AshbornXS.
- License: MIT License. Copyright © 2026 AshbornXS.

The following SimplyBar files contain adapted code from YASBElestia:

| SimplyBar file                            | Original file                              |
| ----------------------------------------- | ------------------------------------------ |
| `layouts/Popout.qml`                      | `layouts/Popout.qml`                       |
| `layouts/YasbIslandDrawer.qml`            | `layouts/FrameDrawer.qml`                  |
| `widgets/controlcenter/PomodoroTimer.qml` | `widgets/FrameUtilities/PomodoroTimer.qml` |

The applicable MIT license notice must be retained when redistributing these adapted portions.

### amnweb.pomodoro

- Source: [YASB Addons](https://github.com/amnweb/yasb-addons), `widgets/amnweb/pomodoro/`.
- Original author: amnweb.
- License: MIT License, as stated by the YASB Addons repository and its contribution terms.

`widgets/controlcenter/PomodoroTimer.qml` descends from the `amnweb.pomodoro` addon through the YASBElestia version. The timer has since been adapted for SimplyBar, including persistent state and SimplyBar's own notification handling.

### YASB Reborn

- Source: [YASB Reborn](https://github.com/amnweb/yasb).
- Role: the host application that runs SimplyBar.
- SimplyBar does not include or redistribute YASB Reborn's application binaries or source code.

## Fonts

The optional font installer downloads fonts at runtime. Font files are not bundled with SimplyBar.

### Google Sans

- Source: [Google Fonts — Google Sans](https://github.com/google/fonts/tree/main/ofl/googlesans).
- License: SIL Open Font License 1.1.
- Copyright: Google Sans Project Authors.
- Use: interface text.

### Material Symbols Rounded

- Source: [Google Material Design Icons](https://github.com/google/material-design-icons).
- License: Apache License 2.0.
- Copyright: Google LLC.
- Use: interface icons.

## Public-holiday data

Some public-holiday entries may include data from OpenWorkdays and the upstream `python-holidays` dataset.

- License: Creative Commons Attribution 4.0 International (CC BY 4.0).
- License text: [https://creativecommons.org/licenses/by/4.0/](https://creativecommons.org/licenses/by/4.0/)
