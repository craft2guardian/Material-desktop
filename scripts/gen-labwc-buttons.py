#!/usr/bin/env python3
"""Generate Material 3 title-bar buttons (SVG) for the labwc theme.

Reads colours from ~/.config/material-desktop/colors.json (written by
matugen) when it exists, otherwise uses the M3 baseline dark scheme.

Usage:
    gen-labwc-buttons.py [--colors FILE] [--out DIR]

Default output: ~/.local/share/themes/Material-desktop/labwc
"""
import argparse
import json
import os
from pathlib import Path

DEFAULTS = {
    "m3onSurface": "#E6E0E9",
    "m3onSurfaceVariant": "#CAC4D0",
    "m3outline": "#938F99",
    "m3surfaceContainerHighest": "#36343B",
    "m3error": "#F2B8B5",
    "m3onError": "#601410",
}

SIZE = 24  # viewBox; labwc scales the image to the button size

# Glyphs drawn with 1.5px strokes, centred in a 24x24 box.
GLYPHS = {
    "close": '<path d="M8.5 8.5l7 7M15.5 8.5l-7 7"/>',
    "iconify": '<path d="M8 12h8"/>',
    "max": '<rect x="8" y="8" width="8" height="8" rx="2"/>',
    "max_toggled": (
        '<rect x="7.5" y="9.5" width="7" height="7" rx="1.5"/>'
        '<path d="M10 7.5h4.5a2 2 0 0 1 2 2V14"/>'
    ),
}


def svg(glyph: str, fg: str, bg: str | None) -> str:
    circle = f'<circle cx="12" cy="12" r="11" fill="{bg}"/>' if bg else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" '
        f'viewBox="0 0 {SIZE} {SIZE}">{circle}'
        f'<g fill="none" stroke="{fg}" stroke-width="1.5" stroke-linecap="round" '
        f'stroke-linejoin="round">{glyph}</g></svg>\n'
    )


def main() -> None:
    home = Path.home()
    ap = argparse.ArgumentParser()
    ap.add_argument("--colors", default=home / ".config/material-desktop/colors.json")
    ap.add_argument("--out", default=home / ".local/share/themes/Material-desktop/labwc")
    args = ap.parse_args()

    c = dict(DEFAULTS)
    colors_file = Path(args.colors)
    if colors_file.is_file():
        c.update(json.loads(colors_file.read_text()))

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    for name, glyph in GLYPHS.items():
        is_close = name == "close"
        variants = {
            "active": svg(glyph, c["m3onSurface"], None),
            "inactive": svg(glyph, c["m3outline"], None),
            # Hover: a filled circle behind the glyph (red for close).
            "hover-active": svg(
                glyph,
                c["m3onError"] if is_close else c["m3onSurface"],
                c["m3error"] if is_close else c["m3surfaceContainerHighest"],
            ),
            "hover-inactive": svg(
                glyph,
                c["m3onError"] if is_close else c["m3onSurfaceVariant"],
                c["m3error"] if is_close else c["m3surfaceContainerHighest"],
            ),
        }
        for suffix, content in variants.items():
            # labwc names: close-active.svg, close_hover-active.svg, ...
            fname = (
                f"{name}_hover-{suffix.split('-')[1]}.svg"
                if suffix.startswith("hover")
                else f"{name}-{suffix}.svg"
            )
            (out / fname).write_text(content)

    print(f"Wrote {len(GLYPHS) * 4} buttons to {out}")


if __name__ == "__main__":
    main()
