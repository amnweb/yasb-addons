# How to share your addon

There are two ways. You need only one of them:

- **[Share it in yasb-addons](#share-it-in-yasb-addons).** You send us your addon. We check it, and everyone can find it
  with `yasbc addons search`.
- **[Share it from your own GitHub repository](#share-it-from-your-own-github-repository).** Your addon stays in your
  repository, and you give people the link.

In all examples your GitHub name is `john`. Replace it with yours.

---

# Share it in yasb-addons

## 1. Prepare the folder

### A widget

Your widget is called Weather. The folder:

```
Weather/
  Weather.qml
  manifest.json
```

The file `manifest.json`:

```json
{
  "id": "john.weather",
  "title": "Weather",
  "description": "The weather for your city",
  "version": 1,
  "released": "2026-11-23"
}
```

Other files your widget needs, such as icons, go into the same folder.

Two links are optional, in any `manifest.json`. `yasbc addons show` prints them:

- `homepage`: your addon's own page, such as its GitHub repository, where people can read more and report problems.
- `releaseNotesUrl`: the full notes of this version, such as its release on GitHub.

```json
  "homepage": "https://github.com/john/weather",
  "releaseNotesUrl": "https://github.com/john/weather/releases/tag/v2"
```

Both start with `https://`.

### A layout

The same as a widget, with your layout's file instead: `Island.qml` and `"id": "john.island"`.

### A theme

The same, but only two files: `Ocean.qml` and `manifest.json` with `"id": "john.ocean"`.

### A full config

Your whole YASB config folder, with `manifest.json` next to `config.yaml`:

```
yasb/
  config.yaml
  manifest.json
  layouts/
  themes/
  widgets/
```

The file `manifest.json`:

```json
{
  "id": "john.frame",
  "title": "Frame",
  "description": "A frame around the whole screen",
  "version": 1,
  "released": "2026-11-23"
}
```

## 2. Send it

1. Make a ZIP of the folder.
2. Open the form **[Submit an addon](../../issues/new?template=submit-addon.yaml)**.
3. Choose the type: Widget, Theme, Layout or Config.
4. Upload the ZIP and a cover, the picture on your addon's card: a screenshot of it in use or a logo. The cover is a
   square image, at least 800x800. We resize it to 800x800, and crop it if it is not square. Not needed for a theme, we
   generate one.
5. In **About**, write what your addon does, what it needs, and what people have to change, such as their city.
6. Submit the form.

You get an answer in a few minutes. We run your addon in YASB to see that it works and keeps its files in its data
folder. If something is wrong, it says what. Fix it and send the form again. If everything is fine, we look at your
addon and add it. Then people install it with:

```
yasbc addons install john.weather
```

## 3. Update it later

1. Change your files. Keep the same `id`.
2. In `manifest.json`, raise `version` above the last one, for example from `1` to `2`, and set `released` to today's
   date. If you have `releaseNotesUrl`, point it at this version's notes.
3. Make a new ZIP of the folder.
4. Open the form **[Update an addon](../../issues/new?template=update-addon.yaml)** with the GitHub account you sent the
   addon from. The `id` starts with your GitHub name, so only you can update your addon.
5. Upload the ZIP.
6. In **What changed**, write what is new or fixed in this version, in plain text. YASB shows it as what's new in this
   version.
7. If your README needs to change, for example to explain a new option, write the whole new text in **About**. Leave it
   empty to keep your README as it is.
8. A new cover and new images are optional. New images replace all the current ones. Leave the fields empty to keep
   what you have.
9. Submit the form.

You get an answer in a few minutes, as with your first version. Once we add it, people get it with
`yasbc addons update`.

To change your README without a new version, open a pull request that edits it, such as
`widgets/john/weather/README.md`.

---

# Share it from your own GitHub repository

You don't need a ZIP, a form or our approval here.

## 1. Prepare the repository

Make a new public repository on GitHub. Its files must be at the top, not in a subfolder.

### A widget

Your repository is `github.com/john/my-weather`:

```
Weather.qml
manifest.json
README.md
```

The file `manifest.json`:

```json
{
  "id": "john.weather",
  "type": "widget",
  "title": "Weather",
  "description": "The weather for your city",
  "version": 1,
  "released": "2026-11-23"
}
```

Here `manifest.json` has a `type`, because there is no form where you choose it.

### A layout

The same, with `"type": "layout"`.

### A theme

The same, with `"type": "theme"`.

### A full config

Your repository is `github.com/john/my-config`:

```
config.yaml
manifest.json
layouts/
themes/
widgets/
README.md
```

The file `manifest.json`:

```json
{
  "id": "john.frame",
  "type": "config",
  "title": "Frame",
  "description": "A frame around the whole screen",
  "version": 1,
  "released": "2026-11-23"
}
```

## 2. Share the link

Upload your files and give people this command:

```
yasbc addons install https://github.com/john/my-weather
```

YASB shows them a warning that nobody has checked your addon, and asks if they want to install it.

In your README, write what your addon does, what it needs, and what people have to change.

## 3. Update it later

1. Change your files.
2. In `manifest.json`, change `"version": 1` to `"version": 2`.
3. Push to GitHub.

People get it with `yasbc addons update`.

---

# Good to know

**The id** is your GitHub name, a dot and the addon's name, all in small letters. The addon's name has only letters and
numbers. The QML file has the same name: `john.weather` needs `Weather.qml`. Only a config needs no such file.

**Full configs:** the widgets, themes and layouts inside need no `manifest.json` of their own. An addon you bring along,
such as `widgets/john.weather`, can keep its own, but its `id` must be the name of its folder, exactly:
`"id": "john.weather"`. YASB installs an addon in a folder named after its id. When someone installs your config, it
replaces theirs. YASB saves theirs first.

**Paths:** a path such as `C:/Users/john/Pictures` works only on your PC. Write this instead:

- In QML: `Environment.value("USERPROFILE") + "/Pictures"`, with `import Yasb` at the top
- In `config.yaml`: `$env:USERPROFILE/Pictures`

**Saving data:** an addon called `john.weather` has two folders on the PC it's installed on:

- `C:\Users\you\.config\yasb\widgets\john.weather`: the files from your ZIP. An update deletes this folder and puts the
  new version in, so **don't save anything here**.
- `C:\Users\you\AppData\Local\YASB\data\john.weather`: its data folder. **Save every file here**, such as settings, a
  cache or notes. It stays when the addon updates.

Don't save anywhere else in `C:\Users\you\AppData\Local\YASB` either. That folder is YASB's and other addons'.

We test every addon we get. If it saves a file anywhere other than its data folder, we don't accept it.

Get a file's path in the data folder with `dataFolder.file()`:

```qml
import QtQuick
import Yasb
import Yasb.Common

Item {
    readonly property DataFolder dataFolder: DataFolder {}
    // C:\Users\you\AppData\Local\YASB\data\john.weather\state.json
    readonly property string stateFile: dataFolder.file("state.json")
}
```

Read and write it with `FileStore.read(stateFile)` and `FileStore.write(stateFile, text)`. If your addon runs a script
that saves a file, give the script this path, for example as an argument.

**Never share** your `.env` file, it can hold your passwords. `.exe` and `.dll` files are not allowed. Leave
`changes.txt` out of your ZIP, we write it from what you put in What changed.

**Your own repository** holds one addon. Two widgets need two repositories.

**License:** addons in yasb-addons are published under the [MIT License](LICENSE). In your own repository, you choose.
