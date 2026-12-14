#!/usr/bin/env python3
"""Draw the default Material Desktop wallpaper (original artwork).

Soft Material 3 "expressive" shapes on a dark ground.
Usage: make-default-wallpaper.py OUT.png [WIDTH HEIGHT]
Needs: pip install cairocffi
"""
import math
import sys

import cairocffi as cairo


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def scallop(ctx, cx, cy, r, lobes, depth, rot=0.0, steps=720):
    """M3 'cookie' shape: a circle with soft rounded lobes."""
    for i in range(steps + 1):
        t = 2 * math.pi * i / steps
        rr = r * (1 + depth * math.cos(lobes * (t + rot)))
        x, y = cx + rr * math.cos(t), cy + rr * math.sin(t)
        (ctx.move_to if i == 0 else ctx.line_to)(x, y)
    ctx.close_path()


def rounded_rect(ctx, cx, cy, w, h, r, angle):
    ctx.save()
    ctx.translate(cx, cy)
    ctx.rotate(angle)
    x, y = -w / 2, -h / 2
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()
    ctx.restore()


def fill(ctx, color, alpha=1.0):
    ctx.set_source_rgba(*hex_rgb(color), alpha)
    ctx.fill()


def main():
    out = sys.argv[1]
    W = int(sys.argv[2]) if len(sys.argv) > 2 else 3840
    H = int(sys.argv[3]) if len(sys.argv) > 3 else 2160
    s = W / 3840  # design at 3840x2160, scale to output

    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    ctx = cairo.Context(surf)
    ctx.scale(s, s * (H / W) / (2160 / 3840))

    # Ground: a very gentle vertical tone shift.
    g = cairo.LinearGradient(0, 0, 0, 2160)
    g.add_color_stop_rgb(0, *hex_rgb("#1E1A26"))
    g.add_color_stop_rgb(1, *hex_rgb("#141218"))
    ctx.set_source(g)
    ctx.paint()

    # Large primary disc, top left, bleeding off the edge.
    ctx.arc(520, 330, 1020, 0, 2 * math.pi)
    fill(ctx, "#4F378B", 0.85)

    # Lighter inner disc for depth.
    ctx.arc(380, 180, 560, 0, 2 * math.pi)
    fill(ctx, "#6750A4", 0.55)

    # Tertiary cookie, right side.
    scallop(ctx, 3330, 1080, 760, 9, 0.07, rot=0.15)
    fill(ctx, "#633B48", 0.95)

    # Secondary rounded square, bottom centre-left, tilted.
    rounded_rect(ctx, 1500, 2080, 980, 980, 300, math.radians(17))
    fill(ctx, "#4A4458", 0.9)

    # Small accents.
    scallop(ctx, 2560, 430, 150, 6, 0.10, rot=0.3)
    fill(ctx, "#EFB8C8", 0.95)

    rounded_rect(ctx, 2790, 1880, 520, 190, 95, math.radians(-28))
    fill(ctx, "#D0BCFF", 0.9)

    ctx.arc(1960, 600, 46, 0, 2 * math.pi)
    fill(ctx, "#E8DEF8", 0.9)

    surf.write_to_png(out)
    print(f"Wrote {out} ({W}x{H})")


if __name__ == "__main__":
    main()
