# SimplyBar font installer

The installer downloads the font files on demand from their official Google-hosted source repositories. The font binaries are not bundled with SimplyBar.

| Font | Upstream file | Local install filename | License |
|---|---|---|---|
| Google Sans | [Google Fonts / ofl/googlesans](https://github.com/google/fonts/tree/main/ofl/googlesans) | `GoogleSans.ttf` | SIL Open Font License 1.1 ([license](https://github.com/google/fonts/blob/main/ofl/googlesans/OFL.txt)) |
| Material Symbols Rounded | [Google Material Design Icons / variablefont](https://github.com/google/material-design-icons/tree/master/variablefont) | `MaterialSymbolsRounded.ttf` | Apache License 2.0 ([license](https://github.com/google/material-design-icons/blob/master/LICENSE)) |

## Install

Open the **Appearance & Dependencies** page in the Welcome Wizard and select **Install fonts**, or run `manage-fonts.bat` and choose Install. Fonts are installed for the current Windows user; administrator privileges are not required. The wizard streams per-font status, download progress, and logs while the installer runs.

## Uninstall

Run `manage-fonts.bat` and choose Uninstall. The installer tracks only registrations it created. It removes a font file only when SimplyBar downloaded that file; pre-existing font files are left in place.
