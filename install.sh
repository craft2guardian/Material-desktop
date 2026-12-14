#!/usr/bin/env bash
# Material Desktop installer.
# Links the shell into Quickshell's config folder and copies the labwc
# theme and matugen templates. Never overwrites an existing labwc or
# matugen config; it tells you what to merge instead.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"

say() { printf '  %s\n' "$*"; }

echo "Installing Material Desktop from $REPO"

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
cp "$REPO/scripts/gen-labwc-buttons.py" "$CONFIG/material-desktop/scripts/"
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

echo
echo "Done. Log out and pick the labwc session, or run 'labwc' from a TTY."
echo "Then make a colour scheme from your wallpaper:  matugen image /path/to/wallpaper.jpg"
