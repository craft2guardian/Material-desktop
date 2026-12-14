#!/bin/sh
# Update Material Desktop and restart the shell.
# Run by Settings > About & updates; fine to run by hand too.
#
# The shell is stopped *before* pulling, so Quickshell doesn't reload
# half-updated files. It's started again even if the update fails.
# Output goes to ~/.local/state/material-desktop/update.log

repo="$(cd "$(dirname "$0")/.." && pwd)"
logdir="${XDG_STATE_HOME:-$HOME/.local/state}/material-desktop"
mkdir -p "$logdir"
log="$logdir/update.log"

{
    echo "== $(date)"
    qs kill -c material-desktop
    if cd "$repo" && git pull --ff-only origin main && ./install.sh --no-deps; then
        echo "Updated to $(git log -1 --format='%h %s')"
        status=0
    else
        echo "Update failed; restarting the previous version."
        status=1
    fi
    qs -c material-desktop -d
    exit $status
} >>"$log" 2>&1
