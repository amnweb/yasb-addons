# Todo

Tasks on your bar with due dates, priority and reminders, shared by every bar

```
yasbc addons install amnweb.todo
```

Tasks on your bar. The label shows how many are open; click it to add, edit, tick off or remove tasks. A task can have a due date and a low or high priority. Long tasks fold and open with an arrow, and done tasks move to a Completed tab.

Once a day it shows one Windows notification for tasks due today or tomorrow. Turn this off with reminders: false.

Every bar shows the same list, and a change on one bar shows on all. Tasks are saved as JSON in `%LOCALAPPDATA%\YASB\data\amnweb.todo\todo.json`, or in the file the file option names. The widget reads and writes only that file and sends nothing over the network.

<!-- changes -->
## Changes

### Version 3 (2026-12-08)

Data is now saved in the widget's own data folder, so it is kept when the addon updates.

### Version 2 (2026-11-30)

Fixed: deleting a task no longer breaks the check boxes.

### Version 1 (2026-11-30)

Initial release
