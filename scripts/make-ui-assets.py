#!/usr/bin/env python3
"""Generates the Cove UI images in src/images/ui.

    python3 -m venv .venv && .venv/bin/pip install -r scripts/requirements.txt
    .venv/bin/python scripts/make-ui-assets.py            # regenerate src/images/ui
    .venv/bin/python scripts/make-ui-assets.py --check    # only compare (exit 1 when src/images/ui differs)

Options: --font PATH (default: the vendored scripts/fonts/DejaVuSans-Bold.ttf), --out DIR (default src/images/ui).

The images are drawn into a temporary folder first, then synced into the output folder: changed and new files
are written, files the script no longer makes are deleted (except HAND_MADE below), unchanged files are left
alone. The output is byte-for-byte reproducible only with the pinned Pillow (scripts/requirements.txt) and the
vendored font; CI checks that (the "UI assets" job).

Roku has no blur, clipping or gradients, so they are faked with small PNGs:
- *.9.png are 9-patches: content plus a 1px border whose black top/left pixels mark the stretchable middle.
- Corner and circle masks are painted in the page background colour (one file per background choice).
- Gradient strips are tiny and get stretched by the Poster node.
Shapes are drawn at 4x and scaled down for smooth edges. Colours follow Cove for macOS (Sources/Views.swift).
"""
import argparse
import filecmp
import os
import shutil
import sys
import tempfile

try:
    import PIL
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
except ImportError:
    sys.exit("make-ui-assets: Pillow is missing: pip install -r scripts/requirements.txt")

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_OUT = os.path.normpath(os.path.join(HERE, "..", "src", "images", "ui"))
DEFAULT_FONT = os.path.join(HERE, "fonts", "DejaVuSans-Bold.ttf")
# Drawn by hand, not by this script: kept by the sync (and by --check) instead of being deleted as stale
HAND_MADE = {"icon_lock_28.png"}

OUT = DEFAULT_OUT     # where save() writes (main() points it at a temporary folder)
FONT = DEFAULT_FONT
WRITTEN = []
S = 4  # supersampling
BGS = {"deepnavy": (8, 18, 31), "black": (0, 0, 0), "charcoal": (28, 28, 28), "navy": (10, 18, 43), "plum": (31, 13, 38), "forest": (48, 48, 48)}
WHITE = (255, 255, 255, 255)


def save(img, name):
    if name in WRITTEN:
        sys.exit("make-ui-assets: %s is drawn twice" % name)
    WRITTEN.append(name)
    img.save(os.path.join(OUT, name), optimize=True)


def font(size):
    return ImageFont.truetype(FONT, size)


def down(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def shape(w, h, radius, fill, stroke=None, stroke_w=0):
    big = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    r = radius * S
    if stroke and stroke_w:
        d.rounded_rectangle([0, 0, w * S - 1, h * S - 1], r, fill=stroke)
        inset = stroke_w * S
        d.rounded_rectangle([inset, inset, w * S - 1 - inset, h * S - 1 - inset], max(r - inset, 0), fill=fill)
    else:
        d.rounded_rectangle([0, 0, w * S - 1, h * S - 1], r, fill=fill)
    return down(big, w, h)


def ring(w, h, radius, width, color):
    big = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    d.rounded_rectangle([0, 0, w * S - 1, h * S - 1], radius * S, outline=color, width=width * S)
    return down(big, w, h)


def arc(size, width, pct, color=WHITE):
    """A clockwise arc from 12 o'clock covering pct % of a circle, with round ends."""
    import math
    big = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    if pct <= 0:
        return down(big, size, size)
    d = ImageDraw.Draw(big)
    w = width * S
    box = [0, 0, size * S - 1, size * S - 1]  # (PIL draws the width inwards from the box)
    end = -90 + 360 * pct / 100
    d.arc(box, -90, end, fill=color, width=w)
    if pct < 100:
        r = (size * S - w) / 2
        c = size * S / 2
        for a in (-90, end):
            x = c + r * math.cos(math.radians(a))
            y = c + r * math.sin(math.radians(a))
            d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=color)
    return down(big, size, size)


def nine(content, stretch_x=None, stretch_y=None):
    """Wraps content in the 1px 9-patch border; stretch_* = (start, end) inside content, default its middle 2px."""
    w, h = content.size
    sx = stretch_x or (w // 2 - 1, w // 2 + 1)
    sy = stretch_y or (h // 2 - 1, h // 2 + 1)
    img = Image.new("RGBA", (w + 2, h + 2), (0, 0, 0, 0))
    img.paste(content, (1, 1))
    for x in range(sx[0], sx[1]):
        img.putpixel((x + 1, 0), (0, 0, 0, 255))
    for y in range(sy[0], sy[1]):
        img.putpixel((0, y + 1), (0, 0, 0, 255))
    return img


def circle(size, fill, stroke=None, stroke_w=0):
    return shape(size, size, size // 2, fill, stroke, stroke_w)


def ring_circle(size, width, color=WHITE):
    """A ring: a filled circle with the middle cut out (\"Who's watching?\" focus ring)."""
    big = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    d.ellipse([0, 0, size * S - 1, size * S - 1], fill=color)
    i = width * S
    d.ellipse([i, i, size * S - 1 - i, size * S - 1 - i], fill=(0, 0, 0, 0))
    return down(big, size, size)


def strip(w, h, alpha_at, rgb=(0, 0, 0), vertical=True):
    img = Image.new("RGBA", (w, h))
    n = h if vertical else w
    for i in range(n):
        a = int(round(alpha_at(i / (n - 1))))
        for j in range(w if vertical else h):
            img.putpixel((j, i) if vertical else (i, j), rgb + (a,))
    return img


def ramp(stops):
    def f(t):
        for (t0, a0), (t1, a1) in zip(stops, stops[1:]):
            if t <= t1:
                return a0 + (a1 - a0) * ((t - t0) / (t1 - t0) if t1 > t0 else 1)
        return stops[-1][1]
    return f


def corner_mask_big(w, h, radius, bg):
    """The corner mask at 4x: bg (opaque) outside a w x h rounded rectangle, clear inside."""
    big = Image.new("RGBA", (w * S, h * S), bg + (255,))
    d = ImageDraw.Draw(big)
    d.rounded_rectangle([0, 0, w * S - 1, h * S - 1], radius * S, fill=(0, 0, 0, 0))
    return big


def corner_mask(size, radius, bg, h=None):
    """bg outside the rounded rectangle (size x size, or size x h): its alpha is the outside coverage."""
    h = size if h is None else h
    return down(corner_mask_big(size, h, radius, bg), size, h)


def circle_mask(size, bg):
    big = Image.new("RGBA", (size * S, size * S), bg + (255,))
    ImageDraw.Draw(big).ellipse([0, 0, size * S - 1, size * S - 1], fill=(0, 0, 0, 0))
    return down(big, size, size)


def shadow(size, inset, radius, blur, alpha):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([inset, inset, size - 1 - inset, size - 1 - inset], radius, fill=alpha)
    m = m.filter(ImageFilter.GaussianBlur(blur))
    img.putalpha(m)
    return img


# ---- icons: white glyphs on transparent, tinted at runtime with blendColor
def icon(name, size, draw):
    big = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    draw(ImageDraw.Draw(big), size * S)
    save(down(big, size, size), "icon_%s_%d.png" % (name, size))


def play(d, n):
    d.polygon([(n * 0.28, n * 0.18), (n * 0.28, n * 0.82), (n * 0.84, n * 0.5)], fill=WHITE)


def plus(d, n):
    t = n * 0.09
    d.rounded_rectangle([n / 2 - t, n * 0.2, n / 2 + t, n * 0.8], t, fill=WHITE)
    d.rounded_rectangle([n * 0.2, n / 2 - t, n * 0.8, n / 2 + t], t, fill=WHITE)


def check(d, n):
    d.line([(n * 0.2, n * 0.52), (n * 0.42, n * 0.74), (n * 0.82, n * 0.28)], fill=WHITE, width=int(n * 0.13), joint="curve")


def info(d, n):
    d.ellipse([n * 0.42, n * 0.12, n * 0.58, n * 0.28], fill=WHITE)
    d.rounded_rectangle([n * 0.42, n * 0.36, n * 0.58, n * 0.88], n * 0.05, fill=WHITE)


def heart(d, n):
    d.ellipse([n * 0.1, n * 0.16, n * 0.52, n * 0.58], fill=WHITE)
    d.ellipse([n * 0.48, n * 0.16, n * 0.9, n * 0.58], fill=WHITE)
    d.polygon([(n * 0.13, n * 0.44), (n * 0.87, n * 0.44), (n * 0.5, n * 0.88)], fill=WHITE)


def pause(d, n):
    d.rounded_rectangle([n * 0.24, n * 0.18, n * 0.42, n * 0.82], n * 0.04, fill=WHITE)
    d.rounded_rectangle([n * 0.58, n * 0.18, n * 0.76, n * 0.82], n * 0.04, fill=WHITE)


def restart(d, n):
    w = int(n * 0.11)
    d.arc([n * 0.18, n * 0.18, n * 0.82, n * 0.82], 200, 520 - 40, fill=WHITE, width=w)
    # arrow head at the arc's start (about 10 o'clock), pointing up-left
    d.polygon([(n * 0.08, n * 0.30), (n * 0.38, n * 0.24), (n * 0.20, n * 0.52)], fill=WHITE)


def captions(d, n):
    d.rounded_rectangle([n * 0.08, n * 0.2, n * 0.92, n * 0.8], n * 0.12, outline=WHITE, width=int(n * 0.08))
    f = font(int(n * 0.36))
    bb = d.textbbox((0, 0), "CC", font=f)
    d.text(((n - (bb[2] - bb[0])) / 2 - bb[0], (n - (bb[3] - bb[1])) / 2 - bb[1]), "CC", font=f, fill=WHITE)


def skip30(forward, secs=30):
    label = str(secs)

    def draw(d, n):
        w = int(n * 0.08)
        box = [n * 0.1, n * 0.1, n * 0.9, n * 0.9]
        if forward:
            d.arc(box, -60, 250, fill=WHITE, width=w)
            d.polygon([(n * 0.62, n * 0.02), (n * 0.86, n * 0.16), (n * 0.6, n * 0.3)], fill=WHITE)
        else:
            d.arc(box, -70, 240, fill=WHITE, width=w)
            d.polygon([(n * 0.38, n * 0.02), (n * 0.14, n * 0.16), (n * 0.4, n * 0.3)], fill=WHITE)
        f = font(int(n * 0.34))
        bb = d.textbbox((0, 0), label, font=f)
        d.text(((n - (bb[2] - bb[0])) / 2 - bb[0], (n - (bb[3] - bb[1])) / 2 - bb[1] + n * 0.03), label, font=f, fill=WHITE)
    return draw


def prev_track(d, n):
    d.rectangle([n * 0.2, n * 0.22, n * 0.3, n * 0.78], fill=WHITE)
    d.polygon([(n * 0.8, n * 0.22), (n * 0.8, n * 0.78), (n * 0.32, n * 0.5)], fill=WHITE)


def next_track(d, n):
    d.polygon([(n * 0.2, n * 0.22), (n * 0.2, n * 0.78), (n * 0.68, n * 0.5)], fill=WHITE)
    d.rectangle([n * 0.7, n * 0.22, n * 0.8, n * 0.78], fill=WHITE)


def chapter_prev(d, n):
    # backward.end.alt: a bar and two triangles pointing left (previous chapter; prev_track is the episode)
    d.rectangle([n * 0.12, n * 0.26, n * 0.2, n * 0.74], fill=WHITE)
    d.polygon([(n * 0.54, n * 0.26), (n * 0.54, n * 0.74), (n * 0.22, n * 0.5)], fill=WHITE)
    d.polygon([(n * 0.88, n * 0.26), (n * 0.88, n * 0.74), (n * 0.56, n * 0.5)], fill=WHITE)


def chapter_next(d, n):
    d.polygon([(n * 0.12, n * 0.26), (n * 0.12, n * 0.74), (n * 0.44, n * 0.5)], fill=WHITE)
    d.polygon([(n * 0.46, n * 0.26), (n * 0.46, n * 0.74), (n * 0.78, n * 0.5)], fill=WHITE)
    d.rectangle([n * 0.8, n * 0.26, n * 0.88, n * 0.74], fill=WHITE)


def episodes(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.14, n * 0.36, n * 0.86, n * 0.86], n * 0.08, outline=WHITE, width=w)
    d.line([(n * 0.24, n * 0.25), (n * 0.76, n * 0.25)], fill=WHITE, width=w)
    d.line([(n * 0.34, n * 0.14), (n * 0.66, n * 0.14)], fill=WHITE, width=w)


def subtitles(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.1, n * 0.16, n * 0.9, n * 0.72], n * 0.12, outline=WHITE, width=w)
    d.polygon([(n * 0.3, n * 0.68), (n * 0.48, n * 0.68), (n * 0.28, n * 0.88)], fill=WHITE)
    d.line([(n * 0.26, n * 0.38), (n * 0.56, n * 0.38)], fill=WHITE, width=w)
    d.line([(n * 0.62, n * 0.38), (n * 0.74, n * 0.38)], fill=WHITE, width=w)
    d.line([(n * 0.26, n * 0.52), (n * 0.40, n * 0.52)], fill=WHITE, width=w)
    d.line([(n * 0.46, n * 0.52), (n * 0.74, n * 0.52)], fill=WHITE, width=w)


def speaker(d, n):
    d.polygon([(n * x, n * y) for x, y in (
        (.08, .36), (.25, .36), (.47, .16), (.47, .84), (.25, .64), (.08, .64)
    )], fill=WHITE)
    for radius in (.19, .36):
        d.arc([(n * (.52 - radius), n * (.5 - radius)),
               (n * (.52 + radius), n * (.5 + radius))], -55, 55, fill=WHITE, width=int(n * .075))


def waveform(d, n):
    w = n * 0.07
    hs = [0.2, 0.42, 0.66, 0.42, 0.56, 0.3]
    for i, h in enumerate(hs):
        x = n * (0.16 + i * 0.136)
        d.rounded_rectangle([x - w / 2, n * (0.5 - h / 2), x + w / 2, n * (0.5 + h / 2)], w / 2, fill=WHITE)


def quality(d, n):
    d.rounded_rectangle([n * 0.06, n * 0.2, n * 0.94, n * 0.8], n * 0.12, outline=WHITE, width=int(n * 0.07))
    f = font(int(n * 0.36))
    bb = d.textbbox((0, 0), "HD", font=f)
    d.text(((n - (bb[2] - bb[0])) / 2 - bb[0], (n - (bb[3] - bb[1])) / 2 - bb[1]), "HD", font=f, fill=WHITE)


def chapters_icon(d, n):
    # list.bullet.rectangle: a rounded box with three bullet + line rows
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.06, n * 0.14, n * 0.94, n * 0.86], n * 0.12, outline=WHITE, width=w)
    for y in (0.34, 0.5, 0.66):
        d.ellipse([n * 0.2, n * (y - 0.045), n * 0.29, n * (y + 0.045)], fill=WHITE)
        d.line([(n * 0.36, n * y), (n * 0.8, n * y)], fill=WHITE, width=w)


def eye(d, n):
    import math
    def lens(scale):
        pts = []
        for i in range(41):
            x = -1 + i / 20
            y = 0.62 * math.cos(x * math.pi / 2)
            pts.append((n / 2 + x * n * 0.44 * scale, n / 2 - y * n * 0.44 * scale))
        for i in range(41):
            x = 1 - i / 20
            y = 0.62 * math.cos(x * math.pi / 2)
            pts.append((n / 2 + x * n * 0.44 * scale, n / 2 + y * n * 0.44 * scale))
        return pts
    d.polygon(lens(1.0), fill=WHITE)
    d.polygon(lens(0.78), fill=(0, 0, 0, 0))
    d.ellipse([n * 0.37, n * 0.37, n * 0.63, n * 0.63], fill=WHITE)


def star(d, n):
    import math
    pts = []
    for i in range(10):
        r = n * (0.46 if i % 2 == 0 else 0.19)
        a = math.pi / 2 + i * math.pi / 5
        pts.append((n / 2 + r * math.cos(a), n * 0.53 - r * math.sin(a)))
    d.polygon(pts, fill=WHITE)


def chevron_down(d, n):
    d.line([(n * 0.22, n * 0.38), (n * 0.5, n * 0.66), (n * 0.78, n * 0.38)], fill=WHITE, width=int(n * 0.12), joint="curve")


def search_icon(d, n):
    w = int(n * 0.1)
    d.ellipse([n * 0.12, n * 0.12, n * 0.66, n * 0.66], outline=WHITE, width=w)
    d.line([(n * 0.6, n * 0.6), (n * 0.88, n * 0.88)], fill=WHITE, width=int(n * 0.12))


def film_icon(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.12, n * 0.16, n * 0.88, n * 0.84], n * 0.06, outline=WHITE, width=w)
    d.line([(n * 0.32, n * 0.16), (n * 0.32, n * 0.84)], fill=WHITE, width=w)
    d.line([(n * 0.68, n * 0.16), (n * 0.68, n * 0.84)], fill=WHITE, width=w)
    for y in (0.38, 0.62):
        d.line([(n * 0.12, n * y), (n * 0.32, n * y)], fill=WHITE, width=w)
        d.line([(n * 0.68, n * y), (n * 0.88, n * y)], fill=WHITE, width=w)


def tv_icon(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.08, n * 0.18, n * 0.92, n * 0.74], n * 0.06, outline=WHITE, width=w)
    d.line([(n * 0.32, n * 0.86), (n * 0.68, n * 0.86)], fill=WHITE, width=w)


def folder_icon(d, n):
    w = int(n * 0.07)
    d.polygon([(n * 0.1, n * 0.22), (n * 0.4, n * 0.22), (n * 0.48, n * 0.32), (n * 0.9, n * 0.32), (n * 0.9, n * 0.82), (n * 0.1, n * 0.82)], outline=WHITE)
    d.line([(n * 0.1, n * 0.22), (n * 0.4, n * 0.22), (n * 0.48, n * 0.32), (n * 0.9, n * 0.32), (n * 0.9, n * 0.82), (n * 0.1, n * 0.82), (n * 0.1, n * 0.22)], fill=WHITE, width=w, joint="curve")


def info_ring(d, n):
    w = int(n * 0.07)
    d.ellipse([n * 0.08, n * 0.08, n * 0.92, n * 0.92], outline=WHITE, width=w)
    d.ellipse([n * 0.45, n * 0.24, n * 0.55, n * 0.34], fill=WHITE)
    d.rounded_rectangle([n * 0.45, n * 0.42, n * 0.55, n * 0.74], n * 0.03, fill=WHITE)


# ---- v1.4 shared look pieces (corner masks, panels, scrims, rings). (v1.5 flat: the Glass3D clear glass, the
# layered accent Play pill, the fog focus and the glass rims are gone; controls are flat, see draw_flat_v15.)


def check_circle(d, n):
    d.ellipse([n * 0.06, n * 0.06, n * 0.94, n * 0.94], fill=WHITE)
    d.line([(n * 0.28, n * 0.52), (n * 0.44, n * 0.68), (n * 0.72, n * 0.36)], fill=(0, 0, 0, 0), width=int(n * 0.11), joint="curve")


def heart_outline(d, n):
    heart(d, n)
    k = 0.13
    d.ellipse([n * (0.1 + k), n * (0.16 + k), n * (0.52 - k * 0.5), n * (0.58 - k * 0.5)], fill=(0, 0, 0, 0))
    d.ellipse([n * (0.48 + k * 0.5), n * (0.16 + k), n * (0.9 - k), n * (0.58 - k * 0.5)], fill=(0, 0, 0, 0))
    d.polygon([(n * 0.24, n * 0.47), (n * 0.76, n * 0.47), (n * 0.5, n * 0.75)], fill=(0, 0, 0, 0))
    d.rectangle([n * 0.3, n * 0.36, n * 0.7, n * 0.5], fill=(0, 0, 0, 0))


def draw_shared_cards():
    # cards: r12 corner masks and the plain ring for r12 cards (v1.5 flat: no glass edge, sheen or glow)
    for name, rgb in BGS.items():
        save(nine(corner_mask(40, 12, rgb)), "mask_r12_%s.9.png" % name)
        save(nine(shape(60, 60, 27, rgb + (230,))), "panel_r27_%s.9.png" % name)
    save(nine(ring(60, 60, 18, 4, WHITE)), "focus_ring_r18.9.png")
    # thumbnails (Continue Watching, episodes): top black 55 % -> clear, bottom clear -> 70 % (ThumbnailScrim)
    save(strip(4, 256, ramp([(0, 140), (0.38, 0), (0.55, 0), (1, 179)])), "scrim_thumb.png")
    save(nine(ring(24, 24, 6, 2, (255, 255, 255, 191))), "outline_box_r6.9.png")
    # library skeleton cards with the posters' r12 corners (white, tinted faint at runtime)
    save(nine(shape(48, 48, 12, WHITE)), "white_r12.9.png")
    icon("checkcf", 28, check_circle)
    icon("hearto", 28, heart_outline)


# ---- v1.5 flat look (Apple TV / Emby): one white shape per control, tinted faint (opacity / blendColor) at rest
# and solid white with dark content when focused. Pills are half their height: one sideways-only 9-patch per
# height the app draws (a 9-patch can't shrink below its corners).
FLAT_PILLS = (52, 60, 68, 72)


def draw_flat_v15():
    for h in FLAT_PILLS:
        save(pl_hnine(shape(h + 4, h, h / 2, WHITE)), "flat_pill_%d.9.png" % h)


def draw_all():
    draw_shared_cards()
    draw_flat_v15()
    save(nine(shape(48, 48, 24, WHITE)), "white_pill.9.png")
    save(nine(shape(36, 36, 12, WHITE)), "white_rr12.9.png")
    save(circle(69, WHITE), "white_circle_69.png")
    save(circle(10, WHITE), "dot_10.png")
    save(nine(ring(40, 40, 18, 2, (255, 255, 255, 31))), "card_border_r18.9.png")
    save(nine(shape(36, 36, 18, WHITE, (0, 0, 0, 64), 2)), "badge_capsule.9.png")
    # (v1.5 flat) the watched badge: a solid white disc with a thin 25 % black edge (so it reads on bright
    # posters) under a dark check; no accent, no shadow
    save(circle(36, WHITE, (0, 0, 0, 64), 2), "badge_watched.png")
    for name, rgb in BGS.items():
        save(nine(corner_mask(40, 18, rgb)), "mask_r18_%s.9.png" % name)
        save(circle_mask(144, rgb), "mask_circle_%s_144.png" % name)
        # hero/detail bottom fade: clear for the top half, bg at 60 % by 75 %, solid bg at the bottom
        save(strip(4, 512, ramp([(0, 0), (0.5, 0), (0.75, 153), (1, 255)]), rgb), "scrim_bottom_%s.png" % name)
        # a plain clear -> bg fade (under the rows when the backdrop follows the focused title)
        save(strip(4, 256, ramp([(0, 0), (1, 255)]), rgb), "fade_%s.png" % name)
    # (v1.4 H5) the Mac's left fade: black 75 % -> clear at 60 % of the width (drawn full width)
    save(strip(512, 4, ramp([(0, 255), (0.32, 215), (0.48, 170), (0.70, 0), (1, 0)]), vertical=False), "details_left.png")
    save(strip(512, 4, ramp([(0, 191), (0.6, 0), (1, 0)]), vertical=False), "scrim_left.png")
    save(strip(512, 4, ramp([(0, 0), (1, 166)]), vertical=False), "scrim_right.png")
    save(strip(4, 128, ramp([(0, 0), (1, 204)])), "scrim_card.png")
    save(strip(4, 256, ramp([(0, 166), (1, 0)])), "scrim_top.png")
    for name, fn in (("play", play), ("plus", plus), ("check", check), ("info", info)):
        for size in (48, 28):
            icon(name, size, fn)
    icon("speaker", 36, speaker)
    icon("pause", 48, pause)
    icon("heart", 28, heart)
    icon("restart", 28, restart)
    icon("captions", 28, captions)
    for name, fn in (("back30", skip30(False)), ("fwd30", skip30(True)), ("prev", prev_track), ("next", next_track),
                     ("episodes", episodes), ("subtitles", subtitles), ("audio", waveform), ("quality", quality),
                     ("chapters", chapters_icon), ("chapprev", chapter_prev), ("chapnext", chapter_next)):
        icon(name, 36, fn)
    # the other jump lengths (Settings → Playback → Jump buttons); 30 is above
    for secs in (10, 15, 60):
        icon("back%d" % secs, 36, skip30(False, secs))
        icon("fwd%d" % secs, 36, skip30(True, secs))
    save(circle(56, WHITE), "white_circle_56.png")
    for name, fn in (("eye", eye), ("star", star), ("chevron", chevron_down)):
        icon(name, 28, fn)
    icon("film", 28, film_icon)   # details page: Trailer
    for name, fn in (("search", search_icon), ("film", film_icon), ("tv", tv_icon), ("folder", folder_icon)):
        icon(name, 36, fn)
    save(nine(shape(44, 44, 22, WHITE)), "switch_track.9.png")
    # library (v1.1.1): skeleton / placeholder cards with the poster's r18 corners (white, tinted faint at
    # runtime, VD-2) and the 96 px glyphs of an empty page (VD-20)
    save(nine(shape(48, 48, 18, WHITE)), "white_r18.9.png")
    for name, fn in (("film", film_icon), ("tv", tv_icon), ("heart", heart), ("folder", folder_icon)):
        icon(name, 96, fn)
    save(circle(36, WHITE), "switch_knob.png")
    save(circle(70, WHITE), "white_circle_70.png")
    save(nine(shape(40, 40, 18, (0, 0, 0, 204))), "panel_dark_r18.9.png")
    # player loading: a faint track and the progress arc (white) every 4 %
    for pct in range(0, 101, 4):
        save(arc(132, 8, pct), "load_arc_%03d.png" % pct)
    save(arc(132, 8, 100, (255, 255, 255, 46)), "load_track.png")
    # "Who's watching?" profile picker: avatar circle and its focus ring
    save(circle(240, WHITE), "white_circle_240.png")
    # (v1.5 flat) the round focus ring (cast photos, Who's watching?): a plain 5 px stroke (~4 px at cast size)
    save(ring_circle(256, 5), "ring_circle_256.png")


def sync(src, dst):
    """Copies new and changed files from src to dst and deletes the stale ones; returns the counts."""
    os.makedirs(dst, exist_ok=True)
    made = set(os.listdir(src))
    added, changed, same, removed = [], [], [], []
    for name in sorted(made):
        target = os.path.join(dst, name)
        if not os.path.exists(target):
            added.append(name)
        elif filecmp.cmp(os.path.join(src, name), target, shallow=False):
            same.append(name)
            continue
        else:
            changed.append(name)
        shutil.copyfile(os.path.join(src, name), target)
    for name in sorted(os.listdir(dst)):
        if name not in made and name not in HAND_MADE and os.path.isfile(os.path.join(dst, name)):
            os.remove(os.path.join(dst, name))
            removed.append(name)
    return added, changed, same, removed


def compare(src, dst):
    """--check: what a sync would change, without writing anything."""
    made = set(os.listdir(src))
    have = set(os.listdir(dst)) if os.path.isdir(dst) else set()
    added = sorted(made - have)
    changed = sorted(n for n in made & have if not filecmp.cmp(os.path.join(src, n), os.path.join(dst, n), shallow=False))
    removed = sorted(n for n in have - made - HAND_MADE if os.path.isfile(os.path.join(dst, n)))
    return added, changed, removed


def pinned_pillow():
    try:
        with open(os.path.join(HERE, "requirements.txt")) as f:
            for line in f:
                if line.lower().startswith("pillow=="):
                    return line.split("==", 1)[1].split()[0].rstrip("\\")
    except OSError:
        pass
    return None


def main(argv=None):
    global OUT, FONT
    ap = argparse.ArgumentParser(description="Generate the Cove UI images (src/images/ui).")
    ap.add_argument("--font", default=DEFAULT_FONT, help="bold TrueType font for the CC / HD / 10-60 labels (default: %(default)s)")
    ap.add_argument("--out", default=DEFAULT_OUT, help="output folder (default: %(default)s)")
    ap.add_argument("--check", action="store_true", help="don't write: exit 1 if the output folder differs from what the script makes")
    args = ap.parse_args(argv)
    if not os.path.isfile(args.font):
        sys.exit("make-ui-assets: font not found: %s (pass --font /path/to/DejaVuSans-Bold.ttf)" % args.font)
    FONT = args.font
    pin = pinned_pillow()
    if pin and PIL.__version__ != pin:
        print("make-ui-assets: warning: Pillow %s, scripts/requirements.txt pins %s; the PNG bytes may differ"
              % (PIL.__version__, pin), file=sys.stderr)
    with tempfile.TemporaryDirectory(prefix="cove-ui-") as tmp:
        OUT = tmp
        del WRITTEN[:]
        draw_all()
        draw_player_v14()
        draw_settings_v15()
        draw_details_v15()
        # Keep the original critic artwork outside the package. Preserve shape and alpha.
        for name in ("icon_critic_fresh_56.png", "icon_critic_rotten_56.png"):
            with Image.open(os.path.join(HERE, "art", name)) as artwork:
                save(artwork.convert("LA").convert("RGBA"), name)
        draw_live_v17()
        draw_library_v184()
        draw_mono()
        out = os.path.normpath(args.out)
        if args.check:
            added, changed, removed = compare(tmp, out)
            for label, names in (("missing", added), ("different", changed), ("not generated (stale)", removed)):
                for n in names:
                    print("  %s: %s" % (label, n))
            if added or changed or removed:
                print("make-ui-assets --check: %s is out of date (%d missing, %d different, %d stale); run scripts/make-ui-assets.py"
                      % (out, len(added), len(changed), len(removed)))
                return 1
            print("make-ui-assets --check: %d generated files match %s (+%d hand-made kept)"
                  % (len(WRITTEN), out, len(HAND_MADE & set(os.listdir(out)))))
            return 0
        added, changed, same, removed = sync(tmp, out)
    for label, names in (("new", added), ("changed", changed), ("removed", removed)):
        for n in names:
            print("  %s: %s" % (label, n))
    print("make-ui-assets: generated %d files into %s: %d new, %d changed, %d unchanged, %d stale removed"
          % (len(WRITTEN), out, len(added), len(changed), len(same), len(removed)))
    return 0


# ==================================================================================================== v1.4 player
from PIL import ImageChops  # noqa: E402 (kept in this section so the shared header stays untouched)


def pl_layer(rgb, alpha, mask):
    """rgb at alpha (an L image) inside mask."""
    img = Image.new("RGBA", alpha.size, rgb + (0,))
    img.putalpha(ImageChops.multiply(alpha, mask))
    return img


def pl_hnine(img):
    """A 9-patch that stretches only sideways (the Poster is drawn at the image's own height)."""
    w, h = img.size
    return nine(img, stretch_y=(h // 2 - 1, h // 2 + 1))


def pl_speed(d, n):
    """A speedometer (the Mac's Quality & speed gauge)."""
    w = int(n * 0.08)
    d.arc([n * 0.08, n * 0.14, n * 0.92, n * 0.98], 180, 360, fill=WHITE, width=w)
    d.line([(n * 0.08 + w / 2, n * 0.56), (n * 0.08 + w / 2, n * 0.72)], fill=WHITE, width=w)
    d.line([(n * 0.92 - w / 2, n * 0.56), (n * 0.92 - w / 2, n * 0.72)], fill=WHITE, width=w)
    d.line([(n * 0.5, n * 0.58), (n * 0.7, n * 0.32)], fill=WHITE, width=w)
    d.ellipse([n * 0.42, n * 0.5, n * 0.58, n * 0.66], fill=WHITE)


def draw_player_v14():
    # the scrim under the bottom block (black, clear at the top)
    save(strip(4, 540, ramp([(0, 0), (0.3, 64), (0.65, 166), (1, 217)])), "pl_scrim.png")
    # panels (r18 x 1.5 = r27), v1.5 flat: the page colour at 85 % (no blur on Roku), no rim
    for name, rgb in BGS.items():
        save(nine(shape(60, 60, 27, rgb + (217,))), "pl_panel_%s.9.png" % name)
    # the tool bar's Speed and Info (Info: the playback info overlay)
    icon("plspeed", 36, pl_speed)
    icon("plinfo", 36, info_ring)


# ==================================================================================================== v1.5 settings
# (round 1's Apple TV-style page glyphs, tiles and glass rows are gone: Settings uses the Mac format below; main()
# still calls this entry point)
def draw_settings_v15():
    draw_macset()


# ==================================================================================================== v1.5 macset
def st_chevron(d, n):
    d.line([(n * 0.38, n * 0.2), (n * 0.66, n * 0.5), (n * 0.38, n * 0.8)], fill=WHITE, width=int(n * 0.12), joint="curve")


def st_updown(d, n):
    w = int(n * 0.11)
    d.line([(n * 0.26, n * 0.4), (n * 0.5, n * 0.16), (n * 0.74, n * 0.4)], fill=WHITE, width=w, joint="curve")
    d.line([(n * 0.26, n * 0.6), (n * 0.5, n * 0.84), (n * 0.74, n * 0.6)], fill=WHITE, width=w, joint="curve")


def draw_macset():
    save(nine(shape(36, 36, 18, WHITE)), "set_pill.9.png")
    save(circle(28, WHITE), "set_knob.png")
    icon("st_chevron", 28, st_chevron)
    icon("st_updown", 28, st_updown)
    draw_backdrop_previews()


def draw_backdrop_previews():
    """Draw the landscape used by the Backdrop style setting."""
    import math
    import random

    # Keep the seed and draw order fixed so the landscape matches the shipped previews.
    rng = random.Random(64)
    width, height = 400, 225
    img = Image.new("RGB", (width, height))
    sky = ((45, 154), (66, 64), (95, 13))
    for y in range(height):
        for x in range(width):
            glow = math.exp(-((x - 277) ** 2 + (y - 79) ** 2) / 7000)
            noise = rng.randrange(-3, 4)
            img.putpixel((x, y), tuple(int(base + glow * gain + noise) for base, gain in sky))

    draw = ImageDraw.Draw(img)
    draw.ellipse((253, 48, 288, 83), fill=(248, 192, 130))
    for color, ridge in (
        ((116, 117, 135), [(0, 139), (60, 113), (111, 121), (167, 73), (195, 106),
                           (226, 116), (264, 95), (318, 113), (369, 78), (399, 101)]),
        ((78, 91, 112), [(0, 147), (71, 145), (129, 111), (162, 130), (211, 128),
                         (250, 151), (300, 127), (343, 147), (399, 140)]),
        ((47, 62, 78), [(0, 164), (76, 158), (134, 168), (190, 148), (231, 153),
                        (271, 170), (351, 150), (399, 161)]),
    ):
        draw.polygon(ridge + [(width - 1, height - 1), (0, height - 1)], fill=color)

    for y in range(178, height):
        depth = y - 178
        draw.line([(0, y), (width - 1, y)], fill=(37 + depth // 5, 65 + depth // 6, 79 + depth // 8))
    ripple_colors = ((75, 96, 99), (58, 84, 100), (53, 78, 92), (98, 105, 110))
    for _ in range(85):
        y = rng.randrange(179, height)
        x = rng.randrange(width)
        color = rng.choice(ripple_colors)
        draw.line([(x, y), (x + rng.randrange(3, 22), y)], fill=color)

    tree_colors = ((22, 38, 52), (27, 44, 58), (31, 51, 65))
    for _ in range(68):
        x = rng.choice((rng.randrange(0, 102), rng.randrange(304, width)))
        y = rng.randrange(184, height) + min(x, width - 1 - x) // 9
        top = y - rng.randrange(5, 26)
        color = rng.choice(tree_colors)
        draw.line([(x, top), (x, y)], fill=color)
        for branch in range(top + 2, y - 2, 3):
            spread = (branch - top) // 3 + 1
            draw.polygon([(x, branch - 4), (x - spread, branch + 1), (x + spread, branch + 1)], fill=color)

    save(img, "backdrop_preview.png")


# ==================================================================================================== v1.5 details
# (v1.5 round 3, every file starts with "icon_dt_") The Emby-style details page (components/details): the ⋯ More
# button, and the More menu's right-hand glyphs not drawn elsewhere at 28 px (add to collection / playlist, refresh,
# go to collection / series, quality). White, tinted with blendColor at runtime (dark on a focused white row).
def dt_more(d, n):
    r = n * 0.085
    for x in (0.22, 0.5, 0.78):
        d.ellipse([n * x - r, n * 0.5 - r, n * x + r, n * 0.5 + r], fill=WHITE)


def dt_listadd(d, n):
    w = int(n * 0.09)
    for y, x2 in ((0.24, 0.84), (0.46, 0.84), (0.68, 0.5)):
        d.line([(n * 0.1, n * y), (n * x2, n * y)], fill=WHITE, width=w)
    d.line([(n * 0.74, n * 0.56), (n * 0.74, n * 0.92)], fill=WHITE, width=w)
    d.line([(n * 0.56, n * 0.74), (n * 0.92, n * 0.74)], fill=WHITE, width=w)


def dt_refresh(d, n):
    w = int(n * 0.1)
    import math
    d.arc([n * 0.16, n * 0.16, n * 0.84, n * 0.84], -40, 245, fill=WHITE, width=w)
    # the arrow head at the arc's end (about 11 o'clock), pointing clockwise (to the right)
    a = math.radians(248)
    ex, ey = 0.5 + 0.34 * math.cos(a), 0.5 + 0.34 * math.sin(a)
    dx, dy = -math.sin(a), math.cos(a)
    px, py = -dy, dx
    tip = (n * (ex + 0.2 * dx), n * (ey + 0.2 * dy))
    d.polygon([tip, (n * (ex + 0.15 * px), n * (ey + 0.15 * py)), (n * (ex - 0.15 * px), n * (ey - 0.15 * py))], fill=WHITE)


def draw_details_v15():
    icon("dt_more", 28, dt_more)
    icon("dt_listadd", 28, dt_listadd)
    icon("dt_refresh", 28, dt_refresh)
    icon("dt_folder", 28, folder_icon)
    icon("dt_tv", 28, tv_icon)
    icon("dt_quality", 28, quality)


# ---- v1.7 LIVE: the new-episode toast (28): a bell
def bell_icon(d, n):
    w = int(n * 0.08)
    d.chord([n * 0.24, n * 0.16, n * 0.76, n * 0.68], 180, 360, fill=WHITE)
    d.rectangle([n * 0.24, n * 0.42, n * 0.76, n * 0.66], fill=WHITE)
    d.polygon([(n * 0.24, n * 0.64), (n * 0.76, n * 0.64), (n * 0.86, n * 0.76), (n * 0.14, n * 0.76)], fill=WHITE)
    d.ellipse([n * 0.42, n * 0.78, n * 0.58, n * 0.92], fill=WHITE)
    d.line([(n * 0.5, n * 0.08), (n * 0.5, n * 0.18)], fill=WHITE, width=w)


def draw_live_v17():
    icon("new", 28, bell_icon)


# ---- v1.8.4 library filter bar: the Sort button's direction arrow (ascending up, descending down), drawn
# instead of a font glyph (the Roku system font may lack U+2191 / U+2193). White, tinted with blendColor.
def lib_arrow(up):
    def draw(d, n):
        w = int(n * 0.11)
        if up:
            d.line([(n * 0.5, n * 0.84), (n * 0.5, n * 0.24)], fill=WHITE, width=w)
            d.line([(n * 0.24, n * 0.44), (n * 0.5, n * 0.17), (n * 0.76, n * 0.44)], fill=WHITE, width=w, joint="curve")
        else:
            d.line([(n * 0.5, n * 0.16), (n * 0.5, n * 0.76)], fill=WHITE, width=w)
            d.line([(n * 0.24, n * 0.56), (n * 0.5, n * 0.83), (n * 0.76, n * 0.56)], fill=WHITE, width=w, joint="curve")
    return draw


def draw_library_v184():
    icon("lib_up", 28, lib_arrow(True))
    icon("lib_down", 28, lib_arrow(False))


MONO_WHITE = (255, 255, 255)
MONO_RING_STEP = 5      # resume ring frames every 5 %


def mono_canvas(w, h):
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def mono_rr(w, h, box, r):
    """An L mask (4x) of a rounded rectangle; box and r in 1x px (fractions allowed)."""
    m = Image.new("L", (w * S, h * S), 0)
    x0, y0, x1, y1 = (v * S for v in box)
    ImageDraw.Draw(m).rounded_rectangle([x0, y0, x1 - 1, y1 - 1], max(r, 0) * S, fill=255)
    return m


def mono_flat(w, h, a):
    return Image.new("L", (w * S, h * S), int(round(a)))


def mono_paint(img, rgb, alpha, mask):
    return Image.alpha_composite(img, pl_layer(rgb, alpha, mask))


def mono_box(w, h, r, fill, border_w, border):
    img = mono_canvas(w, h)
    outer = mono_rr(w, h, (0, 0, w, h), r)
    b = border_w
    inner_box = (b, b, w - b, h - b)
    inner = mono_rr(w, h, inner_box, r - b)
    if fill is not None:
        img = mono_paint(img, fill[0], fill[1], outer)
    if border:
        img = mono_paint(img, border[0], mono_flat(w, h, border[1]), ImageChops.subtract(outer, inner))
    return down(img, w, h)


def mono_fixture_bright(w=8, h=12):
    """A minimal bright, opaque, square-cornered poster-shaped image (warm white, slightly darker downwards): the
    debug gallery's art for checking the rounded corners. Not a design asset."""
    img = Image.new("RGB", (w, h))
    top, bottom = (250, 244, 228), (236, 226, 204)
    for y in range(h):
        t = y / (h - 1)
        c = tuple(int(round(a + (b - a) * t)) for a, b in zip(top, bottom))
        for x in range(w):
            img.putpixel((x, y), c)
    return img


def mono_ring(pct, size=44, hole=34):
    """`.ring` resume ring: white from 12 o'clock clockwise over a white 25 % track (a hard-stop conic), a black
    65 % disc over the middle and the white play glyph (15 px, 1 px right of centre)."""
    img = mono_canvas(size, size)
    n = size * S
    full = Image.new("L", (n, n), 0)
    ImageDraw.Draw(full).ellipse([0, 0, n - 1, n - 1], fill=255)
    img = mono_paint(img, (255, 255, 255), mono_flat(size, size, 0.25 * 255), full)
    if pct > 0:
        lit = Image.new("L", (n, n), 0)
        ImageDraw.Draw(lit).pieslice([0, 0, n - 1, n - 1], -90, -90 + 360 * pct / 100, fill=255)
        img = mono_paint(img, MONO_WHITE, mono_flat(size, size, 255), lit)
    disc = Image.new("L", (n, n), 0)
    o = (size - hole) / 2 * S
    ImageDraw.Draw(disc).ellipse([o, o, n - 1 - o, n - 1 - o], fill=255)
    img = mono_paint(img, (0, 0, 0), mono_flat(size, size, 0.65 * 255), disc)
    c = size / 2
    ImageDraw.Draw(img).polygon([((c - 4) * S, (c - 5.5) * S), ((c - 4) * S, (c + 5.5) * S), ((c + 6) * S, c * S)], fill=WHITE)
    return down(img, size, size)


# ==================================================================================================== review19 mono
MONO_SHADOW_OUT = 40   # the card shadow PNG reaches this far past the card (20 px blur + 10 px drop, with margin)


def mono_alpha(pct):
    return int(round(pct * 255 / 100))


def mono_capsule(h, fill_pct, border_pct):
    """A capsule h high and 2h wide: white fill_pct % under a 1 px white border_pct % rim (sideways only)."""
    w = 2 * h
    white = (255, 255, 255)
    border = (white, mono_alpha(border_pct)) if border_pct else None
    return nine(mono_box(w, h, h / 2, (white, mono_flat(w, h, mono_alpha(fill_pct))), 1, border),
                stretch_x=(h // 2, w - h // 2), stretch_y=(h // 2 - 1, h // 2 + 1))


def mono_shadow(card=80, r=12, out=MONO_SHADOW_OUT, blur=20, dy=10, pct=50):
    """The focused card's drop shadow (CSS `0 10px 20px black 50 %`): a card-sized r12 shape moved dy px down,
    blurred (CSS blur 20 px = Gaussian sigma 10), on a canvas out px larger on every side. Drawn at 1x."""
    size = card + 2 * out
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([out, out + dy, out + card - 1, out + dy + card - 1], r, fill=mono_alpha(pct))
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    img.putalpha(m.filter(ImageFilter.GaussianBlur(blur / 2)))
    return img


def mono_check(size=30, disc=MONO_WHITE + (255,), tick=(0, 0, 0, 255)):
    """The watched check: a white disc with a black tick."""
    img = mono_canvas(size, size)
    d = ImageDraw.Draw(img)
    n = size * S
    d.ellipse([0, 0, n - 1, n - 1], fill=disc)
    d.line([(n * 0.28, n * 0.52), (n * 0.44, n * 0.68), (n * 0.72, n * 0.36)], fill=tick, width=int(n * 0.11), joint="curve")
    return down(img, size, size)


def mono_see_all(size=66):
    """The See All tile's mark: a flat disc, white 10 % (a round button at rest), with a white arrow to the right."""
    mask = Image.new("L", (size * S, size * S), 0)
    n = size * S
    ImageDraw.Draw(mask).ellipse([0, 0, n - 1, n - 1], fill=mono_alpha(10))
    d = ImageDraw.Draw(mask)
    w = 4 * S
    tip, mid, head = 47 * S, n // 2, 10 * S
    d.line([(20 * S, mid), (tip, mid)], fill=255, width=w)
    d.line([(tip - head, mid - head), (tip, mid), (tip - head, mid + head)], fill=255, width=w, joint="curve")
    for x, y in ((20 * S, mid), (tip, mid), (tip - head, mid - head), (tip - head, mid + head)):
        d.ellipse([x - w // 2, y - w // 2, x + w // 2, y + w // 2], fill=255)
    img = Image.new("RGBA", (size, size), MONO_WHITE + (0,))
    img.putalpha(mask.resize((size, size), Image.LANCZOS))
    return img


def mono_error():
    """The mark over an error: a filled triangle with round corners, 56 x 48, the "!" cut out of it (tinted by the app)."""
    w, h = 56, 48
    mask = Image.new("L", (w * S, h * S), 0)
    d = ImageDraw.Draw(mask)
    r = 5 * S
    # the corners' centres: the shape grows by r around them and fills the box
    pts = [(28 * S, 6.5 * S), (w * S - 1 - r, h * S - 1 - r), (r, h * S - 1 - r)]
    d.polygon(pts, fill=255)
    for i in range(3):
        d.line([pts[i], pts[(i + 1) % 3]], fill=255, width=2 * r)
    for x, y in pts:
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    d.rounded_rectangle([25.5 * S, 15 * S, 30.5 * S, 31 * S], 2.5 * S, fill=0)
    d.ellipse([25 * S, 36 * S, 31 * S, 42 * S], fill=0)
    img = Image.new("RGBA", (w, h), MONO_WHITE + (0,))
    img.putalpha(mask.resize((w, h), Image.LANCZOS))
    return img


def mono_spinner(size=128, width=10):
    """The loading ring BusySpinner turns: a quarter arc on a faint ring, as the player's loading ring."""
    return Image.alpha_composite(arc(size, width, 100, (255, 255, 255, 46)), arc(size, width, 25))


def draw_mono():
    white = (255, 255, 255)
    save(mono_fixture_bright(), "mono_fixture_bright.png")
    save(nine(mono_box(20, 20, 6, None, 1.5, (white, 0.35 * 255))), "mono_chip_r6.9.png")
    for pct in range(0, 101, MONO_RING_STEP):
        save(mono_ring(pct), "mono_ring_44_%03d.png" % pct)
    # Card focus outline: 4 px white 70 % inside the card's edge, r12; at the card's rect, scaled with the lift
    # (the r12 corners stay 1:1, the straight middle stretches both ways)
    save(nine(mono_box(40, 40, 12, None, 4, (white, mono_alpha(70))), stretch_x=(12, 28), stretch_y=(12, 28)), "mono_outline_r12.9.png")
    # Card shadow: place at (x - 40, y - 40), size (w + 80, h + 80); the 2 px middle of an 80 px card stretches
    c = 80 + 2 * MONO_SHADOW_OUT
    save(nine(mono_shadow(), stretch_x=(c // 2 - 1, c // 2 + 1), stretch_y=(c // 2 - 1, c // 2 + 1)), "mono_shadow_r12.9.png")
    # Capsules: a library's buttons and panel rows (52), tabs and small pills (56) and hero pills (76). Resting chrome white 7 % + 9 % border, selected
    # 14 % + 10 % border, focused pure white (black content)
    for h in (52, 56, 76):
        save(mono_capsule(h, 7, 9), "mono_capsule_rest_%d.9.png" % h)
        save(mono_capsule(h, 14, 10), "mono_capsule_sel_%d.9.png" % h)
        save(mono_capsule(h, 100, 0), "mono_capsule_focus_%d.9.png" % h)
    # Progress: an inset capsule 6 px high, black 55 % with a 1 px black 35 % keyline over it (so its edge is
    # darker), and the white fill; sideways only
    w, h = 24, 6
    track = mono_box(w, h, h / 2, ((0, 0, 0), mono_flat(w, h, mono_alpha(55))), 1, ((0, 0, 0), mono_alpha(35)))
    save(nine(track, stretch_x=(3, 21), stretch_y=(2, 4)), "mono_progress_track_6.9.png")
    fill = mono_box(w, h, h / 2, (MONO_WHITE, mono_flat(w, h, 255)), 0, None)
    save(nine(fill, stretch_x=(3, 21), stretch_y=(2, 4)), "mono_progress_fill_6.9.png")
    # White badge chip ("NEW", "4K"): solid white, r6, black text; stretches both ways
    save(nine(mono_box(24, 24, 6, (MONO_WHITE, mono_flat(24, 24, 255)), 0, None), stretch_x=(6, 18), stretch_y=(6, 18)),
         "mono_badge_r6.9.png")
    # Watched check, 30 px, 10 px in from the card's top-left
    save(mono_check(30), "mono_check_30.png")
    save(mono_see_all(), "mono_see_all_66.png")
    save(mono_error(), "mono_error_56.png")
    save(mono_spinner(), "mono_spinner_128.png")
    ink = (6, 17, 27, 230)
    save(mono_check(30, ink, WHITE), "navy_check_30.png")
    save(nine(shape(24, 24, 6, ink), stretch_x=(6, 18), stretch_y=(6, 18)), "navy_badge_r6.9.png")
    save(nine(shape(24, 6, 3, (118, 235, 211, 255)), stretch_x=(3, 21), stretch_y=(2, 4)), "navy_progress_fill_6.9.png")
    save(nine(ring(40, 40, 12, 4, WHITE)), "navy_outline_r12.9.png")
    for h in (52, 56, 76):
        for state, rgb in (("rest", (35, 50, 69)), ("sel", (25, 60, 71))):
            save(nine(shape(2*h, h, h//2, rgb + (255,)), stretch_x=(h//2, 3*h//2),
                      stretch_y=(h//2-1, h//2+1)), f"navy_capsule_{state}_{h}.9.png")


if __name__ == "__main__":
    sys.exit(main())
