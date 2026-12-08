# Notes

Quick notes on your bar, shared by every bar and saved as JSON in %LOCALAPPDATA%\YASB

```
yasbc addons install amnweb.notes
```

Quick notes on your bar. The label shows how many notes you have; click it to see them, + to write one, and a note to edit it. The first line is the note's title. Pin a note to keep it at the top. A hotkey can open the list, and another can open a new note.

Every bar shows the same notes, and a change on one bar shows on all. Notes are saved as JSON in `%LOCALAPPDATA%\YASB\data\amnweb.notes\notes.json`, or in the file the file option names. The widget reads and writes only that file and sends nothing over the network.

<!-- changes -->
## Changes

### Version 2 (2026-12-08)

Data is now saved in the widget's own data folder, so it is kept when the addon updates.

### Version 1 (2026-11-30)

Initial release
