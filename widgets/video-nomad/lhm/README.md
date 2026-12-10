# Libre Hardware Monitor

Show any sensor from LibreHardwareMonitor on the bar and in the popup window

```
yasbc addons install video-nomad.lhm
```

## Libre Hardware Monitor

Show any sensor from LibreHardwareMonitor on the bar and in the popup window.
Uses onboarding to search and add sensors and stores them in the `DataFolder` store.
Popup supports up to 4 sensors (1 bar + 3 additional ones) with icon input field (for the bar).

Multiple widgets will store their own set of sensors provided that the wrapper is used or the entire widget is copied and renamed with manifest removed.

Requires Libre Hardware Monitor installed with `Options -> Remote Web Server -> Run` enabled.

<!-- changes -->
## Changes

### Version 1 (2026-12-09)

Initial release
