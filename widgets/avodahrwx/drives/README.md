# Drives: space and health

How full your drives are and how healthy each disk is, with temperature and wear from LibreHardwareMonitor when it runs. It needs no admin rights or sensor IDs

```
yasbc addons install avodahrwx.drives
```

Drives shows how full your drives are and how healthy each disk is. The bar shows how full C: is, or the drive you choose. The popup lists every physical disk with its health, and each of its volumes with a usage bar; click a volume to open it in Explorer. The icon takes the warning or critical color when a disk is too hot, wearing out or reported unhealthy by Windows, or when a volume is nearly full. The limits are settings, and NVMe drives use their own temperature limits.

For temperature, life, spare area, hours and data written, run LibreHardwareMonitor and turn on Options, Remote Web Server, Run. The widget finds every drive by itself. Without it, you still get space and Windows' health status.

<!-- changes -->
## Changes

### Version 1 (2026-12-03)

Initial release
