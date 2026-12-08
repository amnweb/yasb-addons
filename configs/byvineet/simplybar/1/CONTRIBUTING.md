# Contributing

Thank you for your interest in contributing to **SimplyBar**!

## Reporting bugs

Before opening an issue, check `yasbc log` for QML warnings or runtime errors
and include:

- Your Windows version (e.g. Windows 11 24H2)
- YASB Reborn version (`yasbc --version`)
- Steps to reproduce the issue
- Relevant log output (make sure no personal paths or tokens are included)

## Suggesting features

Open an issue describing the feature, how it fits the existing design, and
whether it relies on built-in YASB APIs. Keep in mind SimplyBar tries to stay
simple: a small set of well-integrated widgets rather than every possible one.

## Development setup

1. Clone the repository to `%USERPROFILE%\.config\yasb` (or install it as an
   addon and edit in place).
2. Install the optional fonts with `fonts\manage-fonts.bat` so icons render
   while developing.
3. YASB watches the config folder and hot-reloads QML files on save; if a
   file has an error, YASB keeps the last working version and shows an alert.
4. Keep user state in the addon data folder
   (`%LOCALAPPDATA%\YASB\data\byvineet.simplybar`, via YASB's `DataFolder` /
   `ControlBus.dataFile()`), not in the shared `%LOCALAPPDATA%\YASB` root and
   not inside the repository directory.
5. Never commit personal paths, usernames, credentials, or runtime files
   (`.log`, `user-settings.json`, downloaded fonts or `matugen.exe` —
   `.gitignore` covers them).

## Pull request guidelines

- Preserve existing functionality, animations and theme tokens.
- Avoid heavy background polling or duplicate timers.
- Test your changes in **Wallpaper Accent**, **Dark** and **Light** modes,
   and with Matugen or the icon font missing.
- QML files must stay valid under the YASB Reborn version this config
   targets (3.0.0+).
