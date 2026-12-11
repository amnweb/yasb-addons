# Changes

## Version 3, 2026-12-11

- A Collapse all button in the panel's heading closes every section. It shows while one is open.
- The focus ring around a setting's control shows whole. An open section cut it off along its right and bottom edges.
- Tab scrolls the panel to the control it moves to.
- A number with many steps, such as a port, is a box to type in instead of a slider, and a slider has a mark at each
  step only when it has 20 steps or fewer. A slider drew two marks for every step, which made a panel with a port in it
  very slow to open.
- On a slider, Shift with an arrow and Page Up and Page Down move ten steps, and Home and End go to the ends. In a
  number box, Up and Down move a step, and Shift with them or the page keys ten.

## Version 2, 2026-12-10

- The panel opens beside the bar when the bar is on the left or right edge of the screen. It used to open on top of it.
- A setting you've changed but not applied stays in the normal text color, in bold, with a small mark in the accent
  color beside it. The accent color alone was too faint to read as text in some themes.
- Screen readers now read each switch, dropdown and slider by the name of its setting.
- Color swatches, such as a theme's accent colors, work from the keyboard: Tab to one, with a ring to show it, and
  Enter or Space chooses it.
- DEVELOPERS.md has advice on which settings to offer in the panel, and a section on the yasb-prefs skill, which
  teaches AI coding agents how to add Prefs support to an addon.

## Version 1, 2026-12-09

First release.
