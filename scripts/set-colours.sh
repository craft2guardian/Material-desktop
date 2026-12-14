#!/bin/sh
# Make a Material 3 colour scheme from an image with matugen.
# Usage: set-colours.sh /path/to/image
#
# Newer matugen versions ask which colour to use when an image has
# several; --source-color-index 0 picks the first. Older versions don't
# know that flag, so fall back to the plain command.
set -u
img="$1"

if ! command -v matugen >/dev/null 2>&1; then
    echo "matugen not found; skipping colours" >&2
    exit 0
fi

matugen image "$img" -m dark --source-color-index 0 </dev/null 2>/dev/null \
    || matugen image "$img" -m dark </dev/null
