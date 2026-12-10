# Contributing

Thank you for your interest in contributing to **SimplyBar**!

## Reporting Bugs

Before opening an issue, please check `yasbc log` for any QML warnings or runtime errors and include:

- Your Windows version (e.g., Windows 11 24H2)
- YASB Reborn version (`yasbc --version`)
- Steps to reproduce the issue
- Relevant log output from `yasbc log` (make sure no personal paths or tokens are included)

## Suggesting Features

Open an issue describing the feature, how it fits the existing design, and whether it relies on built-in YASB APIs.

## Development Setup

1. Clone the repository to `%USERPROFILE%\.config\yasb`.
2. Install the optional fonts via `fonts\manage-fonts.bat` (downloads from the official Google source repositories).
3. YASB watches `%USERPROFILE%\.config\yasb` and hot-reloads QML files on save.
4. Keep user state in `%LOCALAPPDATA%\YASB\` rather than inside the repository directory.
5. Never commit personal paths, usernames, credentials, or `.log` / `.ini` runtime files.

## Pull Request Guidelines

- Preserve existing functionality, animations, and theme tokens.
- Avoid introducing heavy background polling or duplicate timers.
- Test your changes across **Wallpaper Accent**, **Dark**, and **Light** modes.
