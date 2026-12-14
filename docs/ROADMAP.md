# Roadmap

## 0.1: taskbar and launcher (this commit)
- [x] Taskbar: start button, search pill, pinned + running apps, clock
- [x] Launcher: search, pinned, all apps, power menu, IPC toggle
- [x] labwc Material 3 window theme with SVG buttons
- [x] matugen colours for the shell and labwc
- [x] Default wallpaper, drawn by the shell; `wallpaper set` IPC
- [x] Test on real hardware and fix what breaks

## 0.2: system status
- [x] Quick settings panel with animated open, Wi-Fi menu
- [ ] Quick settings: sound, battery, Bluetooth, Do not disturb, night light
- [ ] Quick settings: edit tiles, settings button
- [x] Real Wi-Fi icon in the taskbar
- [ ] Real volume and battery icons (PipeWire, UPower)
- [ ] Notification server and notification centre
- [ ] System tray (StatusNotifierItem)
- [ ] Window previews on taskbar hover

## 0.3: the rest of a desktop
- [ ] Lock screen (Quickshell session lock)
- [ ] Desktop: wallpaper picker, desktop clock widget, light/dark mode
- [ ] Settings app (pinned apps, taskbar style, wallpaper, colours)
- [ ] GTK 3/4 and Qt colours from matugen (adw-gtk3, qt6ct)
- [ ] On-screen volume / brightness indicators

## Later
- [ ] Multi-monitor: launcher on the focused screen
- [ ] Recent files in the launcher
- [ ] A custom compositor (Smithay or wlroots), if labwc becomes limiting
