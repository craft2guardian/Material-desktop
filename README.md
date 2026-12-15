# Material Desktop

A Linux desktop environment with a Material 3 (Material You) design,
for Wayland.

It pairs a stacking compositor, [labwc](https://labwc.github.io), with a
shell written in [Quickshell](https://quickshell.org) (QML). Colours are
made from your wallpaper with [matugen](https://github.com/InioX/matugen)
and shared by the shell, window title bars and menus.

> **Status: pre-alpha.** The first version has a taskbar and launcher
> only, and hasn't been tested on real hardware yet. Expect rough edges.

## What's in it

- **Taskbar** (Windows 11-style): centred start button, search, pinned
  and running apps with Material 3 activity pills, status chip, clock.
  Full-width or floating.
- **Launcher**: search, pinned apps, all apps, keyboard navigation, and
  a user / power menu.
- **Search window** (search pill on the taskbar, or Ctrl+Space), separate
  from the start menu: apps, settings pages, files in your home folder,
  a calculator (Enter copies the answer), `> command` to run something,
  and web search, with a preview pane and actions (open, open folder,
  copy path, pin to taskbar).
- **Startup apps**: apps that start when you log in, using the standard
  autostart folders, so apps that add themselves (Nextcloud, Discord, …)
  work. Manage them in Settings › Startup apps: turn on or off, remove,
  add any installed app or a custom command. Entries meant only for
  GNOME or KDE, and ones that would clash with Material Desktop
  (other notification daemons, password prompts), are skipped.
- **Quick settings**: opens from the status chip (scroll on the chip to
  change volume). Tiles for Wi-Fi, Bluetooth and power mode, a volume
  slider and a battery chip, each with its own page:
  - Wi-Fi: scan, connect with a password, disconnect, forget
  - Bluetooth: pair, connect, disconnect, forget; device battery levels
  - Sound: output and microphone volume, mute, device picker
  - Battery: charge, time left, health, power mode
- **Notifications**: Material pop-ups above the taskbar with actions,
  images and inline replies; they hide after a few seconds (paused while
  hovered) and stay in the **notification centre**, which opens from the
  bell or the clock: history grouped by app, clear one, an app's or all,
  Do not disturb, and a month calendar.
- **Settings app**, in the style of Android desktop settings: search,
  grouped categories, and pages for Network, Bluetooth, Sound, Battery &
  power, Mouse & touchpad (speed, acceleration, natural scrolling,
  left-handed, tap to click, scroll and right-click methods, focus
  follows mouse), Keyboard (layouts and switch shortcut, repeat delay
  and speed, Num Lock, shortcut list), Accessibility (text size, pointer
  size, magnifier, reduce motion, notification time), Display
  (brightness, Night light, resolution, refresh rate,
  scale, rotation, multi-screen position, with an automatic revert if a
  change goes wrong), Notifications, Wallpaper & style (pick from your Pictures
  folder), Desktop & taskbar (taskbar style, pinned apps), and About &
  updates (system info, one-click Material Desktop updates), and
  System updates (dnf or pacman packages and Flatpak apps: check,
  install with progress, restart prompt, background checks). Open it from
  the launcher, the gear in quick settings, or
  `qs -c material-desktop ipc call settings open`.
- **Password prompt** (polkit agent): a Material "Authentication
  required" dialog for admin actions like installing updates or `pkexec`.
- **Animated popups**: the launcher and quick settings grow in from the
  taskbar with Material 3 easing; quick settings pages slide.
- **Window theme for labwc**: Material 3 title bars with round
  minimise / maximise / close buttons, plus menus and window switcher.
- **Wallpaper**: drawn by the shell, with a cross-fade when it changes.
  Ships with an original default wallpaper.
- **Dynamic colour**: changing the wallpaper makes a new Material 3
  colour scheme for the shell and window theme.

## How it fits together

```
Quickshell shell  (taskbar, launcher, panels)  ← shell/
        │  Wayland layer-shell + foreign-toplevel protocols
labwc compositor  (windows, title bars, input)  ← labwc/
        │
Wayland → GPU

matugen: wallpaper → colours → shell + labwc theme  ← matugen/
```

## Dependencies

| Package | Why |
|---|---|
| labwc | Wayland compositor |
| quickshell | Runs the shell |
| matugen | Colours from your wallpaper |
| Material Symbols Rounded font | Icons |
| Roboto Flex font | Text (falls back to your default font) |
| quickshell 0.3 or newer | Bluetooth (0.2+) and the password prompt (0.3+) |
| polkit | Admin password prompts (updates) |
| NetworkManager (nmcli) | Wi-Fi |
| PipeWire | Sound |
| BlueZ | Bluetooth |
| UPower, power-profiles-daemon (or tuned-ppd) | Battery and power mode |
| wlr-randr | Screen resolution, scale, rotation, position |
| brightnessctl | Laptop screen brightness |
| gammastep | Night light |
| python3 | Generates the title-bar buttons |
| swaylock | Lock screen (optional; set in `shell/Config.qml`) |

On Fedora: `sudo dnf install labwc wlr-randr brightnessctl gammastep`
(Quickshell from the `avengemedia/quickshell` COPR).
On Arch, labwc is in the official repos; quickshell, matugen and the
Material Symbols font are in the AUR.

## Install

```sh
git clone https://github.com/craft2guardian/material-desktop
cd material-desktop
./install.sh
```

The installer first lists any missing system packages (polkit,
wlr-randr, brightnessctl, gammastep, …) and installs them with `sudo`
if you agree (`--yes` to skip the question, `--no-deps` to skip the
step). Then it links the shell into `~/.config/quickshell/material-desktop`
and copies the theme and templates.

If you already have a labwc config, the installer adds Material
Desktop's keyboard shortcuts to it (launcher, search, snapping,
brightness and volume keys) without replacing any of your own
bindings; it tells you about any key it left alone because you already
use it. Missing lines are added to your labwc `autostart` too. Your
original `rc.xml` is backed up once as `rc.xml.before-material-desktop`. It won't overwrite an existing
labwc or matugen config; it tells you what to merge instead.

The installer also offers to add **Material Desktop** to your login
screen (SDDM, GDM, …). Log out, pick **Material Desktop** from the
session menu (in SDDM it's at the bottom left), and log in. If a login
fails, see `~/.local/state/material-desktop/session.log`.

Then log in to the **Material Desktop** session. The installer makes your first
colour scheme from the default wallpaper.

To change the wallpaper (the colours follow):

```sh
qs -c material-desktop ipc call wallpaper set ~/Pictures/wallpaper.jpg
qs -c material-desktop ipc call wallpaper reset   # back to the default
```

To run the shell by hand (e.g. while developing): `qs -c material-desktop`

## Keys

| Key | Action |
|---|---|
| Super (tap) or Super+Space | Open / close the launcher |
| Ctrl+Space | Open / close search |
| Esc | Close a popup |
| Brightness / volume keys | Change brightness / volume (starter config) |
| Super+Left / Right | Snap window to half the screen |
| Super+Up | Maximise / restore |
| Super+Down | Minimise |
| Alt+Tab | Switch windows (labwc default) |

## Configure

Use the **Settings** app. Settings are saved to
`~/.config/material-desktop/settings.json`, which you can also edit by
hand (changes apply live), e.g. the lock and power-menu commands.

Mouse, touchpad, keyboard and magnifier settings are written to your
labwc `rc.xml` and `environment` files by `scripts/labwc-settings.py`,
which keeps your own settings and comments. Your original `rc.xml` is
backed up once as `rc.xml.before-material-desktop`.

## Update

Settings › About & updates › **Check**, then **Update now**. Or run
`scripts/update.sh`. It stops the shell, pulls, reinstalls and restarts
it (log: `~/.local/state/material-desktop/update.log`). Don't `git pull`
while the shell is running: it reloads as files change and can catch the
update half-way.

## Layout

```
shell/            Quickshell (QML) shell
  shell.qml       entry point
  Taskbar.qml     taskbar
  Launcher.qml    launcher (start menu)
  SearchPanel.qml, SearchService.qml  search window and what it finds
  QuickSettings.qml  quick settings panel (WifiPage.qml: Wi-Fi menu)
  Popout.qml      shared animated popup window
  Network.qml     Wi-Fi state and actions (nmcli)
  AudioService.qml, BluetoothService.qml, BatteryService.qml
                  sound, Bluetooth and battery state and actions
  *Page.qml       quick settings detail pages
  NotificationService.qml  notification server, history, Do not disturb
  DisplayService.qml  screens (wlr-randr), brightness, Night light
  UpdateService.qml   system and Flatpak updates
  PolkitDialog.qml    password prompt (polkit agent)
  Expander.qml        smooth open/close for lists
  InputService.qml    mouse, touchpad, keyboard, cursor (via labwc-settings.py)
  NotificationPopups.qml, NotificationCenter.qml, NotificationCard.qml
  Wallpaper.qml   wallpaper layer
  WallpaperService.qml  current wallpaper + IPC to change it
  assets/         default wallpaper
  Theme.qml       Material 3 colour roles, type, shape, motion
  Config.qml      user settings (settings.json)
  SettingsWindow.qml  Settings app; Settings*Page.qml are its pages
labwc/
  theme/          Material-desktop window theme (themerc + SVG buttons)
  config/         starter rc.xml and autostart
matugen/          matugen config and colour templates
session/          login screen entry and session launcher
scripts/          update, labwc settings, startup apps, colours, title-bar buttons, default wallpaper
docs/             roadmap
```

## Roadmap

See [docs/ROADMAP.md](docs/ROADMAP.md).

## Licence

GPL-3.0-or-later. See [LICENSE](LICENSE).

The default wallpaper is original artwork made by
`scripts/make-default-wallpaper.py`, under the same licence.

## Known limitations

- **Only one polkit agent can run.** If another one (e.g. polkit-gnome
  or lxqt-policykit) starts in your session, remove it from your
  autostart so Material Desktop's password prompt is used.
- **Only one notification server can run.** The installer stops other
  notification daemons (mako, dunst, swaync, …) and turns off their
  automatic start with a file in `~/.local/share/dbus-1/services/`;
  delete that file to undo. If one is started another way (e.g. from
  your autostart), remove it from there.
- **Bluetooth devices that need a PIN or passkey** (some keyboards and
  phones) can't be paired from the shell yet, because Quickshell doesn't
  support authenticated pairing. Pair them once with `bluetoothctl` or
  Blueman; after that they connect from quick settings as normal.
