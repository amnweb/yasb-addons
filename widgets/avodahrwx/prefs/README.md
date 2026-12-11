# Prefs: a settings panel for your config

A button that opens one panel for your whole config's settings, offered by its theme, layout and widgets, and saved in a file updates never touch

```
yasbc addons install avodahrwx.prefs
```

Prefs is a widget for your [YASB](https://github.com/amnweb/yasb) 3 status bar. It adds a button to your status bar that opens a panel for the settings of your whole config: your theme's colors, your bar's border, your widgets' options. You change them in one place, without editing files or knowing which addon a setting belongs to.

**NOTE:** Addon widgets, themes, layouts, must be configured to use the Prefs widget. Prefs does not automatically gather settings; instead, each addon must tell Prefs what settings to make available. Prefs support is easy to add and makes those settings available for addon users from one central location. See [Prefs for developers](https://github.com/avodahrwx/yasb-addons-prefs/blob/main/DEVELOPERS.md).

To use it, add `avodahrwx.prefs` to the widgets of **every** bar in `config.yaml`, then run `yasbc reload`. Addons get their settings through Prefs, so on a bar without it they use their defaults.

Settings are saved outside of the yasb config directory so updates never overwrite your settings.

<!-- changes -->
## Changes

### Version 2 (2026-12-10)

- The panel opens beside the bar when the bar is on the left or right edge.
- Changes you haven't applied are easier to see in every theme.
- Screen readers read each setting by its name.
- Color swatches work from the keyboard.
- DEVELOPERS.md has advice on which settings to offer, and covers the yasb-prefs skill.

### Version 1 (2026-12-09)

Initial release
