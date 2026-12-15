#!/usr/bin/env bash
# Material Desktop installer.
# Installs missing system packages (asks first), links the shell into
# Quickshell's config folder and copies the labwc theme and matugen
# templates. Never overwrites an existing labwc or
# matugen config; it tells you what to merge instead.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"

say() { printf '  %s\n' "$*"; }

# Options:
#   --no-deps   don't install system packages
#   --yes       install missing packages without asking
INSTALL_DEPS=1
ASSUME_YES=0
for arg in "$@"; do
    case "$arg" in
        --no-deps) INSTALL_DEPS=0 ;;
        --yes|-y) ASSUME_YES=1 ;;
    esac
done

echo "Installing Material Desktop from $REPO"

# 0. System packages (only the missing ones, and only after asking)
#
#  polkit: lets the shell's password prompt grant admin rights (updates)
#  wlr-randr, brightnessctl, gammastep: Display settings and Night light
#  NetworkManager, bluez, upower, pipewire/wireplumber: quick settings
#  libnotify: notify-send;  pciutils: graphics card name in About
#  xdg-desktop-portal-*: file pickers and screen sharing for apps
FEDORA_PKGS="labwc polkit wlr-randr brightnessctl gammastep NetworkManager bluez upower pipewire wireplumber libnotify python3 git pciutils swaylock xdg-desktop-portal-wlr xdg-desktop-portal-gtk"
ARCH_PKGS="labwc polkit wlr-randr brightnessctl gammastep networkmanager bluez bluez-utils upower pipewire wireplumber libnotify python git pciutils swaylock xdg-desktop-portal-wlr xdg-desktop-portal-gtk pacman-contrib"

install_deps() {
    local missing=() pm=""
    if command -v dnf >/dev/null; then
        pm=dnf
        for p in $FEDORA_PKGS; do rpm -q "$p" >/dev/null 2>&1 || missing+=("$p"); done
    elif command -v pacman >/dev/null; then
        pm=pacman
        for p in $ARCH_PKGS; do pacman -Qi "$p" >/dev/null 2>&1 || missing+=("$p"); done
    else
        say "Unknown package manager; install the dependencies in README.md yourself."
        return
    fi

    if [ ${#missing[@]} -eq 0 ]; then
        say "System packages: all installed"
    else
        echo "  Missing system packages: ${missing[*]}"
        local answer=y
        if [ "$ASSUME_YES" -eq 0 ]; then
            if [ -t 0 ]; then
                read -r -p "  Install them now with sudo? [Y/n] " answer
            else
                answer=n
                say "Not a terminal, so skipping. Run ./install.sh in a terminal to install them."
            fi
        fi
        case "${answer:-y}" in
            [Yy]*|"")
                if [ "$pm" = dnf ]; then
                    sudo dnf install -y --skip-unavailable "${missing[@]}" || sudo dnf install -y "${missing[@]}"
                else
                    sudo pacman -S --needed --noconfirm "${missing[@]}"
                fi
                ;;
            *) say "Skipped. Some features won't work until these are installed." ;;
        esac
    fi

    # Not in the main repos: point the way instead of guessing.
    if ! command -v qs >/dev/null; then
        if [ "$pm" = dnf ]; then
            say "Quickshell is missing: sudo dnf copr enable avengemedia/quickshell && sudo dnf install quickshell"
        else
            say "Quickshell is missing: install 'quickshell' from the AUR"
        fi
    fi
    if ! command -v matugen >/dev/null; then
        say "matugen is missing (colours from your wallpaper): cargo install matugen, or 'matugen-bin' from the AUR"
    fi
}

if [ "$INSTALL_DEPS" -eq 1 ]; then
    install_deps
fi

# 0b. Login screen entry, so "Material Desktop" can be picked in SDDM,
#     GDM and other display managers. Needs sudo (system folders); only
#     done when missing or changed. To remove:
#     sudo rm /usr/share/wayland-sessions/material-desktop.desktop /usr/local/bin/material-desktop-session
SESSION_FILE=/usr/share/wayland-sessions/material-desktop.desktop
SESSION_BIN=/usr/local/bin/material-desktop-session
if ! cmp -s "$REPO/session/material-desktop.desktop" "$SESSION_FILE" \
    || ! cmp -s "$REPO/session/material-desktop-session" "$SESSION_BIN"; then
    answer=n
    if [ "$ASSUME_YES" -eq 1 ]; then
        answer=y
    elif [ -t 0 ]; then
        read -r -p "  Add \"Material Desktop\" to the login screen's session list? (uses sudo) [Y/n] " answer
        answer="${answer:-y}"
    fi
    case "$answer" in
        [Yy]*)
            if sudo install -Dm755 "$REPO/session/material-desktop-session" "$SESSION_BIN" \
                && sudo install -Dm644 "$REPO/session/material-desktop.desktop" "$SESSION_FILE"; then
                say "Added \"Material Desktop\" to the login screen (pick it from the session menu)"
            else
                say "Couldn't add the login screen entry"
            fi
            ;;
        *)
            say "Login screen entry not installed. Run ./install.sh in a terminal to add it."
            ;;
    esac
else
    say "Login screen entry: up to date"
fi

# 1. Shell -> ~/.config/quickshell/material-desktop (symlink, so a
#    git pull updates it)
mkdir -p "$CONFIG/quickshell"
target="$CONFIG/quickshell/material-desktop"
if [ -e "$target" ] && [ ! -L "$target" ]; then
    mv "$target" "$target.bak.$(date +%s)"
    say "Backed up existing $target"
fi
ln -sfn "$REPO/shell" "$target"
say "Shell linked to $target"

# 2. labwc theme -> ~/.local/share/themes/Material-desktop
mkdir -p "$DATA/themes"
cp -r "$REPO/labwc/theme/Material-desktop" "$DATA/themes/"
say "Window theme copied to $DATA/themes/Material-desktop"

# 3. Scripts and matugen templates -> ~/.config/material-desktop
mkdir -p "$CONFIG/material-desktop/scripts" "$CONFIG/material-desktop/matugen"
cp "$REPO/scripts/gen-labwc-buttons.py" "$REPO/scripts/set-colours.sh" "$REPO/scripts/labwc-settings.py" "$REPO/scripts/autostart.py" "$CONFIG/material-desktop/scripts/"
cp "$REPO/matugen/templates/"* "$CONFIG/material-desktop/matugen/"
say "Scripts and colour templates copied to $CONFIG/material-desktop"

# 4. labwc config
#    rc.xml: new installs get the starter config. Existing ones get any
#    Material Desktop shortcuts they're missing (your own bindings are
#    never replaced; a backup is kept as rc.xml.before-material-desktop).
#    autostart: missing Material Desktop lines are added to yours.
mkdir -p "$CONFIG/labwc"
if [ -e "$CONFIG/labwc/rc.xml" ]; then
    if result="$(XDG_CONFIG_HOME="$CONFIG" python3 "$REPO/scripts/labwc-settings.py" merge "$REPO/labwc/config/rc.xml")"; then
        python3 - "$result" <<'PY'
import json, sys
r = json.loads(sys.argv[1])
names = {
    "Super_L": "Super", "W-space": "Super+Space", "C-space": "Ctrl+Space",
    "W-Left": "Super+Left", "W-Right": "Super+Right", "W-Up": "Super+Up", "W-Down": "Super+Down",
    "W-s": "Super+S",
}
nice = lambda keys: ", ".join(names.get(k, k.replace("XF86", "")) for k in keys)
if r["added"]:
    print(f"  Added to your labwc config: {nice(r['added'])}")
if r["removed"]:
    print(f"  Removed old Material Desktop shortcuts: {nice(r['removed'])}")
if r["kept"]:
    print(f"  Kept your own bindings for: {nice(r['kept'])} (Material Desktop's version of these isn't active)")
if not (r["added"] or r["removed"] or r["kept"]):
    print("  Your labwc config already has everything")
PY
    else
        say "Couldn't update $CONFIG/labwc/rc.xml; compare it with $REPO/labwc/config/rc.xml"
    fi
else
    cp "$REPO/labwc/config/rc.xml" "$CONFIG/labwc/rc.xml"
    say "Installed $CONFIG/labwc/rc.xml"
fi

if [ -e "$CONFIG/labwc/autostart" ]; then
    # Add each command line from the starter autostart that's missing.
    added_lines=0
    while IFS= read -r line; do
        case "$line" in ""|\#*) continue ;; esac
        cmd="${line%% *}"
        if ! grep -q -- "$cmd" "$CONFIG/labwc/autostart"; then
            printf '\n# Added by Material Desktop\n%s\n' "$line" >> "$CONFIG/labwc/autostart"
            added_lines=$((added_lines + 1))
        fi
    done < "$REPO/labwc/config/autostart"
    if [ "$added_lines" -gt 0 ]; then
        say "Added $added_lines line(s) to $CONFIG/labwc/autostart"
    fi
else
    cp "$REPO/labwc/config/autostart" "$CONFIG/labwc/autostart"
    say "Installed $CONFIG/labwc/autostart"
fi

# 4b. Other notification daemons (mako, dunst, swaync, …)
#     Only one program can receive notifications. Others are usually
#     started on demand by D-Bus, so stopping them isn't enough: add a
#     user-level override that turns that off, then stop them. Nothing is
#     uninstalled; delete the override file to undo.
DBUS_USER="$DATA/dbus-1/services"
for svc in /usr/share/dbus-1/services/*.service; do
    [ -e "$svc" ] || continue
    grep -q '^Name=org.freedesktop.Notifications' "$svc" || continue
    exe="$(sed -n 's/^Exec=//p' "$svc" | head -n1)"
    name="$(basename "${exe%% *}")"
    case "$name" in quickshell|qs) continue ;; esac
    override="$DBUS_USER/$(basename "$svc")"
    if [ ! -e "$override" ]; then
        mkdir -p "$DBUS_USER"
        cat > "$override" <<DBUS
# Added by Material Desktop: stops D-Bus starting $name, because Material
# Desktop shows notifications itself. Delete this file to undo.
[D-BUS Service]
Name=org.freedesktop.Notifications
Exec=/bin/false
DBUS
        say "Turned off automatic start of $name (Material Desktop handles notifications)"
    fi
    if pkill -x "$name" 2>/dev/null; then
        say "Stopped $name"
    fi
    systemctl --user disable --now "$name.service" >/dev/null 2>&1 || true
done

# 5. matugen config (only if missing)
mkdir -p "$CONFIG/matugen"
if [ -e "$CONFIG/matugen/config.toml" ]; then
    say "Kept your $CONFIG/matugen/config.toml — merge the [templates.*] sections from $REPO/matugen/config.toml"
else
    cp "$REPO/matugen/config.toml" "$CONFIG/matugen/config.toml"
    say "Installed $CONFIG/matugen/config.toml"
fi

# 6. A launcher entry for the Settings app
mkdir -p "$DATA/applications"
cat > "$DATA/applications/material-desktop-settings.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Settings
GenericName=Material Desktop settings
Comment=Wi-Fi, Bluetooth, sound, wallpaper, taskbar and updates
Icon=preferences-system
Exec=qs -c material-desktop ipc call settings open
Categories=Settings;
Keywords=preferences;control;wifi;bluetooth;wallpaper;
DESKTOP
say "Added Settings to the launcher"

# 7. First run: colours from the default wallpaper
if [ ! -e "$CONFIG/material-desktop/colors.json" ]; then
    if command -v matugen >/dev/null 2>&1; then
        sh "$CONFIG/material-desktop/scripts/set-colours.sh" "$REPO/shell/assets/wallpaper.png" >/dev/null 2>&1 \
            && say "Made colours from the default wallpaper" \
            || say "matugen couldn't make colours; the built-in defaults will be used"
    else
        say "matugen not installed; using the built-in colours"
    fi
fi

echo
echo "Done. Log out and pick the labwc session, or run 'labwc' from a TTY."
echo "Change wallpaper (and colours):  qs -c material-desktop ipc call wallpaper set /path/to/image.jpg"
