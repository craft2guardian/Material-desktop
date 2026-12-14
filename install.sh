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
cp "$REPO/scripts/gen-labwc-buttons.py" "$REPO/scripts/set-colours.sh" "$REPO/scripts/labwc-settings.py" "$CONFIG/material-desktop/scripts/"
cp "$REPO/matugen/templates/"* "$CONFIG/material-desktop/matugen/"
say "Scripts and colour templates copied to $CONFIG/material-desktop"

# 4. labwc config (only if missing)
mkdir -p "$CONFIG/labwc"
for f in rc.xml autostart; do
    if [ -e "$CONFIG/labwc/$f" ]; then
        say "Kept your $CONFIG/labwc/$f — compare with $REPO/labwc/config/$f"
    else
        cp "$REPO/labwc/config/$f" "$CONFIG/labwc/$f"
        say "Installed $CONFIG/labwc/$f"
    fi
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
