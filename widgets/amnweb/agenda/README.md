# Agenda

A clock and calendar: your own events with reminders, your Google or other calendars shown read-only from an iCal link, and the next event on the bar

```
yasbc addons install amnweb.agenda
```

# Agenda

Agenda is a clock for your bar. Click it and you get a calendar like the one in Windows 11, with your events next to it.

## On the bar

Normally you just see the time. Shortly before an event it also shows a dot and the event, for example
`● Standup in 12 min`. You choose how early that happens, from 5 minutes to 24 hours, or never, and whether you want
only the dot, the dot and the name, or the time as well. If two events are at the same time you'll see `+1`.

## Your own events

Press **+** or double-click a day. You can add a place or a meeting link, notes, a colour, a repeat and a reminder,
which arrives as a Windows notification. Double-click an event to change it, or right-click it to duplicate or delete.

## Other calendars

Click the line at the bottom of the calendar to add one. There are three ways:

- **From a link.** Paste the iCal link of your Google, Outlook or iCloud calendar. In Google it's in the calendar's
  settings, called *Secret address in iCal format*. Agenda checks it every 30 minutes.
- **From a file.** Pick an `.ics` file on your PC. Agenda keeps reading it, so you see when it changes. If you delete
  the file, the events stay as they were and you get a warning.
- **Import into your events.** Copies the events out of a file, once. After that they're yours: you can edit them and
  you don't need the file any more.

Calendars added by link or file are read-only. This is not a two-way sync: you can't change a Google event from Agenda,
and events you create in Agenda don't appear in Google. Their reminders are off until you turn them on in the **···**
menu next to the calendar.

## Meetings

An event with a Teams, Google Meet, Zoom or Webex link gets a **Join** button when it's next or already running.

## Your data

You can export your own events as an `.ics` file. Agenda only downloads the links you add, and keeps everything in
`%LOCALAPPDATA%\YASB\data\amnweb.agenda`. The links are saved as plain text, so don't share that folder.
File Explorer opens only when you ask for the data folder or an export.

<!-- changes -->
## Changes

### Version 1 (2026-12-10)

Initial release
