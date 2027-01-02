# LiquidYASB

A glass top bar for YASB 3.0, inspired by Apple's Liquid Glass. The glass takes its light from your wallpaper, every widget opens a matching panel, and everything can be changed from the bar itself.

## What is in it

- **Glass** – Capsules and panels that bend your wallpaper and follow the pointer with light. Over a window the glass turns clear. On bright backgrounds it gets only as dark as the text needs.
- **Control Center** – A grid you arrange yourself: Wi-Fi, Bluetooth, sound, brightness, player, power mode, battery, gauges, voice recording and more, each in several sizes.
- **Now playing** – A record on the bar that turns while music plays. Its panel has the cover, the position and the last covers.
- **Clock and calendar** – Events with reminders, yearly days, week numbers and the public holidays of your country.
- **Timers** – Focus rounds, timers and alarms.
- **Weather and notes** – Now, the next hours and the week. Notes with check lists.
- **Volume, brightness, notifications, CPU, memory, wallpapers, tray and power menu.**
- **Settings on the bar** – Right-click the bar. Move widgets by dragging, hide them, and set size, darkness, colour and motion. High contrast and reduced motion are there too.
- **Languages** – English, Turkish, German, French and Spanish.

On the first start it asks for one of three arrangements: plain, music, or with gauges. Several widgets are hidden at first and can be turned on under Settings, Widgets.

## Requirements

YASB 3.0 (not 2.x) and Windows PowerShell 5.1, which Windows brings along. Windows 11 is recommended. The bar is made for the top or bottom edge of the screen.

## Installation

Install it from YASB Add-ons under Config. It replaces your YASB configuration after YASB has backed it up. Nothing else has to be set up, and no account or key is needed.

**Updating from version 1:** the update brings a new `config.yaml`. If you keep your own, add `Weather`, `Notes`, `Media` and `Focus` to its widgets to see the new ones, and `always_on_top: true` if you use Auto Hide.

## Good to know

- Settings, Appearance, Glass edges: panels have a lit edge. Bending the wallpaper at that edge is off at first, as it needs some more memory.
- Controls for things your PC does not have, such as Bluetooth, a battery or a microphone, stay hidden or say so.
- Brightness works on displays that let Windows or DDC/CI change it.
- Alarms and timers do not ring while YASB is closed or the PC is asleep or off.
- While a game or video fills the screen the bar sleeps, and comes back afterwards.
- The glass is made from your wallpaper picture. Over a window it shows Windows' own live view of it; nothing is recorded.
- The Claude and ChatGPT controls are optional. They show numbers that Claude Code and Codex keep on your PC.
- Notes, events and settings stay in YASB's data folder on your PC. The weather comes from YASB's own weather service.

The pictures on the store page show the real bar with made-up songs, notes and events on a drawn background, which is not included.

Built on [YASB](https://github.com/amnweb/yasb). Icons: Google Material Symbols. Font: Inter. Holidays: python-holidays. See THIRD-PARTY.md and the LICENSES folder.
