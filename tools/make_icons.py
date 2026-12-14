#!/usr/bin/env python3
"""Generate the game textures without any image library.

Outputs:
  assets/textures/particle.png   16x16 radial sprite used by the eat particles
  assets/textures/icon.png       128x128 window icon

Usage:  python tools/make_icons.py
"""
import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT, "assets", "textures")


# ---------------------------------------------------------------- png writer
def write_png(path, width, height, pixels):
    """pixels: list of rows, each a list of (r, g, b, a) ints."""
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for r, g, b, a in row:
            raw += bytes((r & 255, g & 255, b & 255, a & 255))

    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)
    print("wrote %-46s %6d bytes" % (os.path.relpath(path, ROOT), os.path.getsize(path)))


# ---------------------------------------------------------------- geometry
def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    l2 = dx * dx + dy * dy
    if l2 <= 1e-9:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / l2))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def arc_points(cx, cy, r, a0, a1, steps=28):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / steps),
             cy + r * math.sin(a0 + (a1 - a0) * i / steps)) for i in range(steps + 1)]


def snake_polyline():
    """The path used by icon.svg, sampled into points (image coords, y down)."""
    pts = [(28, 98), (74, 98)]
    pts += arc_points(74, 81, 17, math.pi / 2, -math.pi / 2)   # bulge to the right
    pts += [(52, 64)]
    pts += arc_points(52, 47, 17, math.pi / 2, 3 * math.pi / 2)  # bulge to the left
    pts += [(96, 30)]
    return pts


def stroke_mask(size, polyline, half_width):
    mask = [[0.0] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            d = min(seg_dist(x + 0.5, y + 0.5, a[0], a[1], b[0], b[1])
                    for a, b in zip(polyline, polyline[1:]))
            if d <= half_width + 1.0:
                mask[y][x] = max(0.0, min(1.0, (half_width + 0.6 - d) / 1.6))
    return mask


def blend(canvas, mask, color):
    for y in range(len(canvas)):
        for x in range(len(canvas[y])):
            a = mask[y][x]
            if a <= 0.0:
                continue
            r, g, b = canvas[y][x][:3]
            ca = canvas[y][x][3] / 255.0
            na = a + ca * (1 - a)
            canvas[y][x] = (
                int((color[0] * a + r * ca * (1 - a)) / na),
                int((color[1] * a + g * ca * (1 - a)) / na),
                int((color[2] * a + b * ca * (1 - a)) / na),
                int(na * 255),
            )


def disc_mask(size, cx, cy, r):
    mask = [[0.0] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
            if d <= r + 1.0:
                mask[y][x] = max(0.0, min(1.0, (r + 0.5 - d) / 1.2))
    return mask


def rounded_rect_mask(size, inset, radius):
    mask = [[0.0] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            px, py = x + 0.5, y + 0.5
            cx = min(max(px, inset + radius), size - inset - radius)
            cy = min(max(py, inset + radius), size - inset - radius)
            d = math.hypot(px - cx, py - cy)
            if d <= radius + 1.0:
                mask[y][x] = max(0.0, min(1.0, (radius + 0.5 - d) / 1.5))
    return mask


# ---------------------------------------------------------------- assets
def build_particle():
    size = 16
    px = []
    for y in range(size):
        row = []
        for x in range(size):
            d = math.hypot(x + 0.5 - size / 2, y + 0.5 - size / 2) / (size / 2)
            a = max(0.0, 1.0 - d) ** 1.6
            row.append((255, 255, 255, int(a * 255)))
        px.append(row)
    write_png(os.path.join(TEX_DIR, "particle.png"), size, size, px)


def build_icon():
    size = 128
    canvas = [[(0, 0, 0, 0)] * size for _ in range(size)]
    blend(canvas, rounded_rect_mask(size, 0, 26), (15, 23, 32))
    blend(canvas, stroke_mask(size, snake_polyline(), 6.5), (61, 220, 132))
    blend(canvas, disc_mask(size, 96, 30, 11), (92, 240, 164))
    blend(canvas, disc_mask(size, 100, 26, 3), (15, 23, 32))
    blend(canvas, disc_mask(size, 47, 55, 6), (255, 95, 95))
    write_png(os.path.join(TEX_DIR, "icon.png"), size, size, canvas)
    # NOTE: the .ico is NOT produced here. Godot's ImageLoaderICO only accepts
    # BMP(DIB) payloads; PNG payload entries are rejected as "Invalid icon file".
    # tools/make_ico.gd (run inside Godot) writes 16/32/48/64/128/256 BMP entries:
    #   godot --headless --path . -s res://tools/make_ico.gd


def main():
    os.makedirs(TEX_DIR, exist_ok=True)
    build_particle()
    build_icon()


if __name__ == "__main__":
    main()
