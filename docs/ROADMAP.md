# Roadmap

The checklist for a complete Material Desktop. Ticked items are built;
"untested" means the code is in but hasn't been tried on real hardware.

Many features live as pages in the **Settings app** (milestone 4), so
it's planned as one app rather than separate tools.

## 1. Foundation ✅
- [x] labwc compositor with a Material 3 window theme (round title-bar buttons)
- [x] Quickshell shell: taskbar with pinned and running apps, clock
- [x] Launcher (start menu): search, pinned apps, all apps, power menu
- [x] Default wallpaper, drawn by the shell
- [x] Colours from the wallpaper (matugen) for the shell and window theme
- [x] Animated popups (launcher, quick settings)

## 2. Quick settings and system status
- [x] Quick settings panel: opens from the taskbar, animated, 2×2 tiles
- [x] Wi-Fi: on/off, scan, connect with password, disconnect, forget; live taskbar icon *(untested)*
- [ ] Your Canva design applied to the panel
- [x] Sound: volume slider, mute, output and input device picker (PipeWire) *(untested)*
- [x] Brightness slider (brightnessctl), brightness keys *(untested)*
- [ ] On-screen volume and brightness indicators, plus media keys
- [x] Battery: taskbar icon and percentage, charging state, time left, health, power modes (UPower) *(untested)*
- [x] Bluetooth: on/off, scan, pair, connect, disconnect, forget, device battery (BlueZ) *(untested)*
- [ ] Bluetooth: pairing devices that need a PIN (needs a BlueZ agent)
- [x] Do not disturb tile *(untested)*
- [x] Night light tile and warmth (gammastep) *(untested)*
- [ ] Night light schedule (sunset to sunrise)
- [ ] Edit tiles (reorder, add, remove) and the settings button
- [ ] System tray for background apps (StatusNotifierItem)

## 3. Notifications and lock screen
- [x] Notification server: Material pop-ups with actions, images and replies *(untested)*
- [x] Notification centre: history, grouped by app, clear all; calendar *(untested)*
- [x] Do not disturb mode, remembered between sessions *(untested)*
- [ ] Lock screen: clock, password, notification count, media controls
- [ ] Lock screen animations: blur in, unlock morph, wrong-password shake
- [ ] Lock on idle and before sleep

## 4. Settings app
A normal window built in Quickshell, with a page per area.
- [x] App frame: sidebar, search, Material 3 layout (Android desktop style) *(untested)*
- [x] **Wallpaper**: picker with thumbnails from ~/Pictures *(untested)*
- [ ] **Wallpaper**: other folders, file picker, fill modes, slideshow
- [ ] **Colours and theme**: from the wallpaper or a chosen colour, presets, light/dark/auto; applied to the shell, window theme, and GTK and Qt apps
- [x] **Desktop layout**: taskbar style, pinned apps (add, reorder, remove) *(untested)*
- [ ] **Desktop layout**: taskbar position, launcher options
- [x] **Network, Bluetooth, Sound, Power** pages
- [x] **Display** page: brightness, Night light, resolution, refresh rate, scale, rotation, position, keep-or-revert *(untested)*
- [ ] **Display**: drag screens to arrange them, mirroring
- [x] **System information**: device, OS, kernel, CPU, memory, GPU, disk, uptime *(untested)*
- [ ] **System information**: live usage graphs
- [ ] **Storage**: disks and partitions, usage by folder, clean caches and trash (UDisks2)
- [x] **Mouse & touchpad**: speed, acceleration, natural scrolling, buttons, tap, scroll/click methods, focus follows mouse *(untested)*
- [x] **Keyboard**: layouts with switch shortcut, repeat delay/speed, Num Lock, shortcut list *(untested)*
- [x] **Accessibility**: text size (shell + GTK), pointer size, magnifier, reduce motion, notification time *(untested)*
- [ ] **Accessibility**: screen reader, high contrast, sticky keys, on-screen keyboard
- [ ] **App permissions**: camera, microphone, location, files and network per app, for Flatpak apps (portals / `flatpak override`)
- [x] Password prompts (polkit agent), with a wrong-password shake *(untested)*
- [x] **System update**: check, list and install dnf/pacman and Flatpak updates with progress, restart prompt, background checks *(untested)*
- [x] **Update Material Desktop**: version, check GitHub, what's new, update and restart *(untested)*
- [x] Settings saved to `~/.config/material-desktop/settings.json`
- [x] **Startup apps**: XDG autostart at login, managed in Settings *(untested)*

## 5. Windows and virtual desktops
- [x] Snap with keys: Super+arrows *(labwc)*
- [ ] Snap side by side by dragging to screen edges, with a Material preview
- [ ] Snap layouts: hover the maximise button to pick halves, thirds or quarters
- [ ] Alt+Tab switcher in Material style, with window previews
- [ ] Taskbar: window previews on hover, grouped windows, right-click menu (close, pin)
- [ ] Overview: all windows and virtual desktops at once
- [ ] Virtual desktops: switcher on the taskbar, move windows between desktops, shortcuts
- [x] Multi-monitor: per-monitor settings remembered and reapplied on hotplug *(untested)*
- [ ] Multi-monitor: popups on the active screen

## 6. Desktop
- [x] Global search window: apps, settings, files, calculator, commands, web *(untested)*
- [ ] Search: recent files, more web engines, plugins
- [ ] Recent files in the launcher
- [ ] Widgets: clock, weather, calendar, media player, system monitor, notes
- [ ] Customisable desktop: add, move and resize widgets; saved layouts
- [ ] Drag and drop: files onto the desktop and taskbar apps, drag apps to pin them, rearrange pinned apps
- [ ] Desktop icons and right-click menu (optional)

## Later
- [x] install.sh installs missing system packages (asks first)
- [ ] Packages (Fedora COPR, Arch AUR)
- [ ] Login screen theme (greetd)
- [ ] Accessibility: full keyboard navigation everywhere
- [ ] A custom compositor (Smithay or wlroots), if labwc becomes limiting
