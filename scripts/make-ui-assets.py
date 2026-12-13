#!/usr/bin/env python3
"""Generates the Glass theme UI images in src/images/ui.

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
HAND_MADE = {"icon_lock_28.png", "icon_profile_36.png", "icon_tab_profiles_44.png", "icon_critic_fresh_56.png", "icon_critic_rotten_56.png"}

OUT = DEFAULT_OUT     # where save() writes (main() points it at a temporary folder)
FONT = DEFAULT_FONT
WRITTEN = []
S = 4  # supersampling
BGS = {"black": (0, 0, 0), "charcoal": (28, 28, 28), "navy": (10, 18, 43), "plum": (31, 13, 38), "forest": (10, 31, 20)}
GLASS_FILL = (28, 28, 28, 179)
GLASS_STROKE = (255, 255, 255, 38)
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


def eye_slash(d, n):
    eye(d, n)
    d.line([(n * 0.14, n * 0.14), (n * 0.86, n * 0.86)], fill=(0, 0, 0, 0), width=int(n * 0.2))
    d.line([(n * 0.14, n * 0.14), (n * 0.86, n * 0.86)], fill=WHITE, width=int(n * 0.08))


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


def home_icon(d, n):
    w = int(n * 0.08)
    d.polygon([(n * 0.5, n * 0.1), (n * 0.92, n * 0.48), (n * 0.08, n * 0.48)], fill=WHITE)
    d.rectangle([n * 0.2, n * 0.44, n * 0.8, n * 0.9], fill=WHITE)
    d.rectangle([n * 0.42, n * 0.6, n * 0.58, n * 0.9], fill=(0, 0, 0, 0))


def search_icon(d, n):
    w = int(n * 0.1)
    d.ellipse([n * 0.12, n * 0.12, n * 0.66, n * 0.66], outline=WHITE, width=w)
    d.line([(n * 0.6, n * 0.6), (n * 0.88, n * 0.88)], fill=WHITE, width=int(n * 0.12))


def radiowaves(d, n):
    w = int(n * 0.08)
    d.ellipse([n * 0.41, n * 0.41, n * 0.59, n * 0.59], fill=WHITE)
    for r, a in ((0.24, 0), (0.4, 0)):
        box = [n * (0.5 - r), n * (0.5 - r), n * (0.5 + r), n * (0.5 + r)]
        d.arc(box, 140, 220, fill=WHITE, width=w)
        d.arc(box, -40, 40, fill=WHITE, width=w)


def clock_icon(d, n):
    w = int(n * 0.08)
    d.ellipse([n * 0.1, n * 0.1, n * 0.9, n * 0.9], outline=WHITE, width=w)
    d.line([(n * 0.5, n * 0.24), (n * 0.5, n * 0.52), (n * 0.68, n * 0.64)], fill=WHITE, width=w, joint="curve")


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


def gear_icon(d, n):
    import math
    pts = []
    for i in range(16):
        r = n * (0.44 if i % 2 == 0 else 0.34)
        a = i * math.pi / 8
        pts.append((n / 2 + r * math.cos(a), n / 2 + r * math.sin(a)))
    d.polygon(pts, fill=WHITE)
    d.ellipse([n * 0.36, n * 0.36, n * 0.64, n * 0.64], fill=(0, 0, 0, 0))


def house_outline(d, n):
    w = int(n * 0.07)
    d.line([(n * 0.1, n * 0.48), (n * 0.5, n * 0.12), (n * 0.9, n * 0.48)], fill=WHITE, width=w, joint="curve")
    d.line([(n * 0.22, n * 0.4), (n * 0.22, n * 0.88), (n * 0.78, n * 0.88), (n * 0.78, n * 0.4)], fill=WHITE, width=w, joint="curve")
    d.rectangle([n * 0.43, n * 0.62, n * 0.57, n * 0.88], fill=WHITE)


def palette_icon(d, n):
    w = int(n * 0.07)
    d.ellipse([n * 0.08, n * 0.12, n * 0.92, n * 0.88], outline=WHITE, width=w)
    d.ellipse([n * 0.56, n * 0.56, n * 0.78, n * 0.78], fill=(0, 0, 0, 0), outline=WHITE, width=w)
    for x, y in ((0.3, 0.36), (0.5, 0.26), (0.7, 0.36), (0.26, 0.58)):
        d.ellipse([n * (x - 0.06), n * (y - 0.06), n * (x + 0.06), n * (y + 0.06)], fill=WHITE)


def grid_icon(d, n):
    w = int(n * 0.07)
    for x, y in ((0.12, 0.12), (0.54, 0.12), (0.12, 0.54), (0.54, 0.54)):
        d.rounded_rectangle([n * x, n * y, n * (x + 0.34), n * (y + 0.34)], n * 0.06, outline=WHITE, width=w)


def playrect_icon(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.08, n * 0.16, n * 0.92, n * 0.84], n * 0.1, outline=WHITE, width=w)
    d.polygon([(n * 0.42, n * 0.34), (n * 0.42, n * 0.66), (n * 0.66, n * 0.5)], fill=WHITE)


def server_icon(d, n):
    w = int(n * 0.07)
    for y in (0.14, 0.42, 0.7):
        d.rounded_rectangle([n * 0.1, n * y, n * 0.9, n * (y + 0.2)], n * 0.05, outline=WHITE, width=w)
        d.ellipse([n * 0.7, n * (y + 0.07), n * 0.77, n * (y + 0.14)], fill=WHITE)


def remote_icon(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.3, n * 0.06, n * 0.7, n * 0.94], n * 0.14, outline=WHITE, width=w)
    d.ellipse([n * 0.41, n * 0.2, n * 0.59, n * 0.38], outline=WHITE, width=w)
    for y in (0.52, 0.66, 0.8):
        d.ellipse([n * 0.44, n * (y - 0.035), n * 0.56, n * (y + 0.035)], fill=WHITE)


def info_ring(d, n):
    w = int(n * 0.07)
    d.ellipse([n * 0.08, n * 0.08, n * 0.92, n * 0.92], outline=WHITE, width=w)
    d.ellipse([n * 0.45, n * 0.24, n * 0.55, n * 0.34], fill=WHITE)
    d.rounded_rectangle([n * 0.45, n * 0.42, n * 0.55, n * 0.74], n * 0.03, fill=WHITE)


def bubble_icon(d, n):
    w = int(n * 0.07)
    d.rounded_rectangle([n * 0.08, n * 0.12, n * 0.92, n * 0.7], n * 0.12, outline=WHITE, width=w)
    d.polygon([(n * 0.26, n * 0.66), (n * 0.44, n * 0.66), (n * 0.24, n * 0.88)], fill=WHITE)
    for y in (0.32, 0.48):
        d.line([(n * 0.24, n * y), (n * 0.76, n * y)], fill=WHITE, width=w)


# ---- v1.4 shared look pieces (corner masks, panels, scrims, rings). (v1.5 flat: the Glass3D clear glass, the
# layered accent Play pill, the fog focus and the glass rims are gone; controls are flat, see draw_flat_v15.)


def check_circle(filled):
    def draw(d, n):
        if filled:
            d.ellipse([n * 0.06, n * 0.06, n * 0.94, n * 0.94], fill=WHITE)
            d.line([(n * 0.28, n * 0.52), (n * 0.44, n * 0.68), (n * 0.72, n * 0.36)], fill=(0, 0, 0, 0), width=int(n * 0.11), joint="curve")
        else:
            d.ellipse([n * 0.06, n * 0.06, n * 0.94, n * 0.94], outline=WHITE, width=int(n * 0.08))
            d.line([(n * 0.28, n * 0.52), (n * 0.44, n * 0.68), (n * 0.72, n * 0.36)], fill=WHITE, width=int(n * 0.09), joint="curve")
    return draw


def heart_outline(d, n):
    heart(d, n)
    k = 0.13
    d.ellipse([n * (0.1 + k), n * (0.16 + k), n * (0.52 - k * 0.5), n * (0.58 - k * 0.5)], fill=(0, 0, 0, 0))
    d.ellipse([n * (0.48 + k * 0.5), n * (0.16 + k), n * (0.9 - k), n * (0.58 - k * 0.5)], fill=(0, 0, 0, 0))
    d.polygon([(n * 0.24, n * 0.47), (n * 0.76, n * 0.47), (n * 0.5, n * 0.75)], fill=(0, 0, 0, 0))
    d.rectangle([n * 0.3, n * 0.36, n * 0.7, n * 0.5], fill=(0, 0, 0, 0))


def draw_glass3d():
    # cards: r12 corner masks and the plain ring for r12 cards (v1.5 flat: no glass edge, sheen or glow)
    for name, rgb in BGS.items():
        save(nine(corner_mask(40, 12, rgb)), "mask_r12_%s.9.png" % name)
        save(nine(shape(60, 60, 27, rgb + (230,))), "panel_r27_%s.9.png" % name)
    save(nine(ring(60, 60, 18, 4, WHITE)), "focus_ring_r18.9.png")
    # thumbnails (Continue Watching, episodes): top black 55 % -> clear, bottom clear -> 70 % (ThumbnailScrim)
    save(strip(4, 256, ramp([(0, 140), (0.38, 0), (0.55, 0), (1, 179)])), "scrim_thumb.png")
    # Settings: r21 cards (white 8 % + 15 % edge) and the selected tab (white 10 % + 22 % edge, r15)
    save(nine(shape(48, 48, 21, (255, 255, 255, 20), (255, 255, 255, 38), 2)), "card_r21.9.png")
    save(nine(shape(48, 48, 15, (255, 255, 255, 26), (255, 255, 255, 56), 2)), "tab_sel_r15.9.png")
    save(nine(ring(24, 24, 6, 2, (255, 255, 255, 191))), "outline_box_r6.9.png")
    # library skeleton cards with the posters' r12 corners (white, tinted faint at runtime)
    save(nine(shape(48, 48, 12, WHITE)), "white_r12.9.png")
    icon("checkc", 28, check_circle(False))
    icon("checkcf", 28, check_circle(True))
    icon("hearto", 28, heart_outline)


# ---- v1.5 flat look (Apple TV / Emby): one white shape per control, tinted faint (opacity / blendColor) at rest
# and solid white with dark content when focused. Pills are half their height: one sideways-only 9-patch per
# height the app draws (a 9-patch can't shrink below its corners).
FLAT_PILLS = (44, 52, 60, 68, 69, 72)
FLAT_CIRCLES = (63, 90)   # the player's round controls (69 px uses white_circle_69)


def draw_flat_v15():
    for h in FLAT_PILLS:
        save(pl_hnine(shape(h + 4, h, h / 2, WHITE)), "flat_pill_%d.9.png" % h)
    for size in FLAT_CIRCLES:
        save(circle(size, WHITE), "flat_circle_%d.png" % size)


def draw_all():
    draw_glass3d()
    draw_flat_v15()
    save(nine(shape(48, 48, 24, (255, 255, 255, 56))), "sel_pill.9.png")
    save(nine(shape(48, 48, 24, WHITE)), "white_pill.9.png")
    save(nine(shape(36, 36, 12, WHITE)), "white_rr12.9.png")
    save(nine(shape(48, 48, 21, (38, 38, 38, 235))), "panel_r21.9.png")
    save(circle(69, WHITE), "white_circle_69.png")
    save(circle(10, WHITE), "dot_10.png")
    save(nine(ring(60, 60, 26, 4, WHITE)), "focus_ring_r26.9.png")
    save(nine(ring(40, 40, 18, 2, (255, 255, 255, 31))), "card_border_r18.9.png")
    save(circle(36, (0, 0, 0, 179), (255, 255, 255, 217), 2), "badge_circle.png")
    save(nine(shape(36, 36, 18, (0, 0, 0, 179), (255, 255, 255, 217), 2)), "badge_capsule.9.png")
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
    save(strip(512, 4, ramp([(0, 191), (0.6, 0), (1, 0)]), vertical=False), "scrim_left.png")
    save(strip(512, 4, ramp([(0, 0), (1, 166)]), vertical=False), "scrim_right.png")
    save(strip(4, 128, ramp([(0, 0), (1, 204)])), "scrim_card.png")
    save(strip(4, 256, ramp([(0, 166), (1, 0)])), "scrim_top.png")
    for size in (48, 28):
        for name, fn in (("play", play), ("plus", plus), ("check", check), ("info", info), ("heart", heart),
                         ("pause", pause), ("restart", restart), ("captions", captions)):
            icon(name, size, fn)
    for name, fn in (("back30", skip30(False)), ("fwd30", skip30(True)), ("prev", prev_track), ("next", next_track),
                     ("episodes", episodes), ("subtitles", subtitles), ("audio", waveform), ("quality", quality),
                     ("chapters", chapters_icon), ("chapprev", chapter_prev), ("chapnext", chapter_next)):
        icon(name, 36, fn)
    # the other jump lengths (Settings → Playback → Jump buttons); 30 is above
    for secs in (10, 15, 60):
        icon("back%d" % secs, 36, skip30(False, secs))
        icon("fwd%d" % secs, 36, skip30(True, secs))
    save(circle(105, GLASS_FILL, (255, 255, 255, 31), 2), "glass_circle_105.png")
    save(circle(105, WHITE), "white_circle_105.png")
    save(circle(56, WHITE), "white_circle_56.png")
    for name, fn in (("eye", eye), ("eyeslash", eye_slash), ("star", star), ("chevron", chevron_down)):
        icon(name, 28, fn)
    icon("film", 28, film_icon)   # details page: Trailer
    save(nine(ring(24, 24, 5, 2, (255, 255, 255, 191))), "outline_box_r4.9.png")
    for name, fn in (("home", home_icon), ("search", search_icon), ("nowplaying", radiowaves), ("clock", clock_icon),
                     ("film", film_icon), ("tv", tv_icon), ("folder", folder_icon), ("gear", gear_icon), ("heart", heart)):
        icon(name, 36, fn)
    for name, fn in (("general", palette_icon), ("home", house_outline), ("libraries", grid_icon), ("subtitles", bubble_icon),
                     ("playback", playrect_icon), ("servers", server_icon), ("remote", remote_icon), ("about", info_ring)):
        icon("tab_" + name, 44, fn)
    icon("server", 36, server_icon)
    # Settings: a section card (white 4 % with an 8 % edge, as on the Mac) and the switch
    save(nine(shape(48, 48, 18, (255, 255, 255, 12), (255, 255, 255, 26), 2)), "card_r18.9.png")
    save(nine(shape(44, 44, 22, WHITE)), "switch_track.9.png")
    # library (v1.1.1): skeleton / placeholder cards with the poster's r18 corners (white, tinted faint at
    # runtime, VD-2) and the 96 px glyphs of an empty page (VD-20)
    save(nine(shape(48, 48, 18, WHITE)), "white_r18.9.png")
    for name, fn in (("film", film_icon), ("tv", tv_icon), ("heart", heart), ("folder", folder_icon)):
        icon(name, 96, fn)
    save(circle(36, WHITE), "switch_knob.png")
    save(circle(70, WHITE), "white_circle_70.png")
    icon("play", 72, play)
    icon("pause", 72, pause)
    # player: big glass circle (pause), scrubber thumb, top/bottom shade, Up next card
    save(circle(24, WHITE), "dot_24.png")
    save(strip(4, 512, ramp([(0, 115), (0.33, 0), (0.66, 0), (1, 179)])), "scrim_osd.png")
    save(nine(shape(40, 40, 18, (0, 0, 0, 204))), "panel_dark_r18.9.png")
    # player loading: a faint track and the progress arc (white, tinted with the accent) every 4 %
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
    ap = argparse.ArgumentParser(description="Generate the Glass theme UI images (src/images/ui).")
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
        draw_live_v17()
        draw_library_v184()
        draw_glass3d_v2()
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
# (v1.4, every file starts with "pl_" or "icon_pl") The player's bottom block of Cove for macOS
# (Classic/ClassicPlayer.swift bottomBar) at 1.5x. (v1.5 flat: only the flat timeline, the scrim, the flat
# panels and the tool icons are left; the round buttons and pills come from draw_flat_v15.)
from PIL import ImageChops  # noqa: E402 (kept in this section so the shared header stays untouched)


def pl_masks(w, h, r, edge):
    """The shape at 4x, its inside (edge px in) and the rim between them, as L masks."""
    W, H = w * S, h * S
    outer = Image.new("L", (W, H), 0)
    ImageDraw.Draw(outer).rounded_rectangle([0, 0, W - 1, H - 1], r * S, fill=255)
    inner = Image.new("L", (W, H), 0)
    e = edge * S
    ImageDraw.Draw(inner).rounded_rectangle([e, e, W - 1 - e, H - 1 - e], max(r - edge, 0) * S, fill=255)
    rim = ImageChops.subtract(outer, inner)
    return outer, inner, rim


def pl_layer(rgb, alpha, mask):
    """rgb at alpha (an L image) inside mask."""
    img = Image.new("RGBA", alpha.size, rgb + (0,))
    img.putalpha(ImageChops.multiply(alpha, mask))
    return img


def pl_flat(w, h, r, alpha):
    W, H = w * S, h * S
    outer = pl_masks(w, h, r, 2)[0]
    return down(pl_layer((255, 255, 255), Image.new("L", (W, H), alpha), outer), w, h)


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
    # (v1.5 flat) the round buttons are flat discs (flat_circle_*, white_circle_69) and the tool bar a flat pill
    # (draw_flat_v15); the timeline is one flat white line (pl_fill_*: played white, the rest at 30 %), 12 px at
    # rest and 18 px while it has the focus; no glass, tint, fog, ring, sheen or glow
    for h in (12, 18):
        save(pl_hnine(pl_flat(h, h, h // 2, 255)), "pl_fill_%d.9.png" % h)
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
# (v1.5 round 2, the settings agent's section: every file starts with "set_" or "icon_st_") Settings in the Cove for
# Mac format, flat (components/settings): one white r12 shape for rows, tabs and the choice list (tinted with the
# Theme tokens at runtime: rowFill, controlFill, focusFill), the switch's pill track and knob (white, tinted), the
# right chevron of a choice / sub-list row and the up / down arrows of a row being moved.
def st_chevron(d, n):
    d.line([(n * 0.38, n * 0.2), (n * 0.66, n * 0.5), (n * 0.38, n * 0.8)], fill=WHITE, width=int(n * 0.12), joint="curve")


def st_updown(d, n):
    w = int(n * 0.11)
    d.line([(n * 0.26, n * 0.4), (n * 0.5, n * 0.16), (n * 0.74, n * 0.4)], fill=WHITE, width=w, joint="curve")
    d.line([(n * 0.26, n * 0.6), (n * 0.5, n * 0.84), (n * 0.74, n * 0.6)], fill=WHITE, width=w, joint="curve")


def draw_macset():
    save(nine(shape(48, 48, 12, WHITE)), "set_r12.9.png")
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


# ---- v1.7 LIVE: the New entry (sidebar / top bar, 36) and the new-episode toast (28): a bell
def bell_icon(d, n):
    w = int(n * 0.08)
    d.chord([n * 0.24, n * 0.16, n * 0.76, n * 0.68], 180, 360, fill=WHITE)
    d.rectangle([n * 0.24, n * 0.42, n * 0.76, n * 0.66], fill=WHITE)
    d.polygon([(n * 0.24, n * 0.64), (n * 0.76, n * 0.64), (n * 0.86, n * 0.76), (n * 0.14, n * 0.76)], fill=WHITE)
    d.ellipse([n * 0.42, n * 0.78, n * 0.58, n * 0.92], fill=WHITE)
    d.line([(n * 0.5, n * 0.08), (n * 0.5, n * 0.18)], fill=WHITE, width=w)


def draw_live_v17():
    icon("new", 36, bell_icon)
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


# ==================================================================================================== Glass3D v2
# (review17 PR1, every file starts with "g3_") The Glass3D v2 look, drawn from the mockup CSS
# (tools/team/review17/mockup/index.html, 1920 x 1080 px = Roku FHD px) where it is explicit, else from Cove for Mac
# (Classic/Glass3DTokens.swift, ClassicPill.swift). Roku has no backdrop blur, so the glass is the CSS fill alone
# (the mockup blurs what is behind it: the Roku version looks flatter). Accent pieces are pre-coloured 52B54B;
# white pieces are white. The sizes, stretch areas and content padding below are mirrored in Theme.glass3d().
# Slices: a 9-patch stretches only the area its black top / left border pixels mark. Where the art has a gradient
# along a side (pill fade, edge sheen) the mark spans the whole straight middle, so the gradient scales with the
# Poster; corners stay 1:1. "Sideways only" art is drawn at its own height.
G3_ACCENT = (82, 181, 75)
G3_PAGE = (11, 13, 12)   # the mockup's --bg, Theme.glass3d().page: the colour of the cards' rounded corners
G3_FOCUS_OUT = 40     # focus ring PNGs reach this far past the control (ring 4 px at 4 px off + 36 px glow)
G3_RING_STEP = 5      # resume ring frames every 5 %


def g3_canvas(w, h):
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def g3_rr(w, h, box, r):
    """An L mask (4x) of a rounded rectangle; box and r in 1x px (fractions allowed)."""
    m = Image.new("L", (w * S, h * S), 0)
    x0, y0, x1, y1 = (v * S for v in box)
    ImageDraw.Draw(m).rounded_rectangle([x0, y0, x1 - 1, y1 - 1], max(r, 0) * S, fill=255)
    return m


def g3_grad(w, h, f, vertical):
    """An L image (4x): alpha f(t) along x or y, t at each pixel centre from 0 to 1 (a CSS linear-gradient)."""
    n = (h if vertical else w) * S
    line = Image.new("L", (1, n) if vertical else (n, 1))
    line.putdata([int(round(f((i + 0.5) / n))) for i in range(n)])
    return line.resize((w * S, h * S), Image.NEAREST)


def g3_flat(w, h, a):
    return Image.new("L", (w * S, h * S), int(round(a)))


def g3_paint(img, rgb, alpha, mask):
    return Image.alpha_composite(img, pl_layer(rgb, alpha, mask))


def g3_inset(w, h, inner_box, r, dx, dy):
    """CSS `box-shadow: inset dx dy 0`: the padding box minus itself moved by (dx, dy)."""
    x0, y0, x1, y1 = inner_box
    return ImageChops.subtract(g3_rr(w, h, inner_box, r), g3_rr(w, h, (x0 + dx, y0 + dy, x1 + dx, y1 + dy), r))


def g3_box(w, h, r, fill, border_w, border, insets=()):
    """A CSS box: fill (alpha L image or None) over the border box, the inset shadows [(rgb, a, dx, dy)] inside
    the padding box, then the border (rgb, a) on top."""
    img = g3_canvas(w, h)
    outer = g3_rr(w, h, (0, 0, w, h), r)
    b = border_w
    inner_box = (b, b, w - b, h - b)
    inner = g3_rr(w, h, inner_box, r - b)
    if fill is not None:
        img = g3_paint(img, fill[0], fill[1], outer)
    for rgb, a, dx, dy in insets:
        img = g3_paint(img, rgb, g3_flat(w, h, a), g3_inset(w, h, inner_box, r - b, dx, dy))
    if border:
        img = g3_paint(img, border[0], g3_flat(w, h, border[1]), ImageChops.subtract(outer, inner))
    return down(img, w, h)


def g3_focus(w, h, r):
    """The focus look around a w x h control with radius r, on a canvas G3_FOCUS_OUT px larger on every side:
    `outline: 4px solid white 90 %; outline-offset: 4px` over `box-shadow: 0 0 36px accent 55 %` (outside only)."""
    m = G3_FOCUS_OUT
    W, H = w + 2 * m, h + 2 * m
    img = g3_canvas(W, H)
    shape = g3_rr(W, H, (m, m, m + w, m + h), r)
    glow = shape.filter(ImageFilter.GaussianBlur(18 * S))   # CSS blur 36 px = Gaussian sigma 18
    glow = ImageChops.multiply(glow, Image.new("L", glow.size, 140))   # 55 %
    img = g3_paint(img, G3_ACCENT, glow, ImageChops.invert(shape))
    ring = ImageChops.subtract(g3_rr(W, H, (m - 8, m - 8, m + w + 8, m + h + 8), r + 8),
                               g3_rr(W, H, (m - 4, m - 4, m + w + 4, m + h + 4), r + 4))
    img = g3_paint(img, (255, 255, 255), g3_flat(W, H, 0.9 * 255), ring)
    return down(img, W, H)


def g3_focus_grad(w, h):
    """The `.foc` background image: white 16 % -> 28 % top to bottom (an L image, 4x)."""
    return g3_grad(w, h, ramp([(0, 0.16 * 255), (1, 0.28 * 255)]), True)


def g3_fog(w, h, r):
    """Focus fog (`.circ.foc` background), inside the 1.5 px rim so the base asset's rim stays visible when the
    fog is drawn over it. Used over round glass buttons; the pill-shaped fog is legacy (see draw_glass3d_v2)."""
    img = g3_canvas(w, h)
    img = g3_paint(img, (255, 255, 255), g3_focus_grad(w, h), g3_rr(w, h, (1.5, 1.5, w - 1.5, h - 1.5), r - 1.5))
    return down(img, w, h)


def g3_accent_pill(w, h, fill):
    """`.pill` with the given background: fill (alpha L image) under a 1.5 px accent 80 % rim, a 1.5 px white 40 %
    line inside the top and a 2 px accent 60 % one inside the bottom."""
    return g3_box(w, h, h / 2, fill, 1.5, (G3_ACCENT, 0.8 * 255),
                  [(G3_ACCENT, 0.6 * 255, 0, -2), ((255, 255, 255), 0.4 * 255, 0, 1.5)])


def g3_edge(w, h, r, bg=None):
    """`.edge` light edge: white 14 % sheen fading out by 40 % of the height, a top-left lit 1.5 px edge (55 %),
    a bottom-right one (30 %) and a 1 px hairline all round (12 %); first CSS shadow on top. Everything is inside
    the r rounded rectangle. bg (round 2): plus corner_mask(w, r, bg, h), the page colour outside it (the `.art`
    overflow clip of the mockup, as one layer over whatever is under the card), added to the finished edge pixel
    by pixel (g3_add): the corner coverage is exactly corner_mask's and the edge exactly the plain edge's.
    (Compositing at 4x before the LANCZOS resize would let the opaque corner's ringing dim the edge near the arc.)"""
    img = g3_canvas(w, h)
    outer = g3_rr(w, h, (0, 0, w, h), r)
    img = g3_paint(img, (255, 255, 255), g3_grad(w, h, ramp([(0, 0.14 * 255), (0.4, 0), (1, 0)]), True), outer)
    hairline = ImageChops.subtract(outer, g3_rr(w, h, (1, 1, w - 1, h - 1), r - 1))
    img = g3_paint(img, (255, 255, 255), g3_flat(w, h, 0.12 * 255), hairline)
    img = g3_paint(img, (255, 255, 255), g3_flat(w, h, 0.3 * 255), g3_inset(w, h, (0, 0, w, h), r, -1.5, -1.5))
    img = g3_paint(img, (255, 255, 255), g3_flat(w, h, 0.55 * 255), g3_inset(w, h, (0, 0, w, h), r, 1.5, 1.5))
    edge = down(img, w, h)
    if bg is None:
        return edge
    return g3_add(corner_mask(w, r, bg, h), edge)


def g3_add(a, b):
    """Two same-size RGBA images covering disjoint parts of each pixel, added: alpha = sum (at most 255), colour
    = the premultiplied sum. (alpha_composite would count the overlap twice.)"""
    out = Image.new("RGBA", a.size, (0, 0, 0, 0))
    for y in range(a.height):
        for x in range(a.width):
            pa, pb = a.getpixel((x, y)), b.getpixel((x, y))
            al = min(255, pa[3] + pb[3])
            if al == 0:
                continue
            rgb = tuple(min(255, int(round((pa[i] * pa[3] + pb[i] * pb[3]) / al))) for i in range(3))
            out.putpixel((x, y), rgb + (al,))
    return out


def g3_fixture_bright(w=8, h=12):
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


def g3_ring(pct, size=44, hole=34):
    """`.ring` resume ring: accent from 12 o'clock clockwise over a white 25 % track (a hard-stop conic), a black
    65 % disc over the middle and the white play glyph (15 px, 1 px right of centre)."""
    img = g3_canvas(size, size)
    n = size * S
    full = Image.new("L", (n, n), 0)
    ImageDraw.Draw(full).ellipse([0, 0, n - 1, n - 1], fill=255)
    img = g3_paint(img, (255, 255, 255), g3_flat(size, size, 0.25 * 255), full)
    if pct > 0:
        lit = Image.new("L", (n, n), 0)
        ImageDraw.Draw(lit).pieslice([0, 0, n - 1, n - 1], -90, -90 + 360 * pct / 100, fill=255)
        img = g3_paint(img, G3_ACCENT, g3_flat(size, size, 255), lit)
    disc = Image.new("L", (n, n), 0)
    o = (size - hole) / 2 * S
    ImageDraw.Draw(disc).ellipse([o, o, n - 1 - o, n - 1 - o], fill=255)
    img = g3_paint(img, (0, 0, 0), g3_flat(size, size, 0.65 * 255), disc)
    c = size / 2
    ImageDraw.Draw(img).polygon([((c - 4) * S, (c - 5.5) * S), ((c - 4) * S, (c + 5.5) * S), ((c + 6) * S, c * S)], fill=WHITE)
    return down(img, size, size)


def g3_check(size=36):
    """`.check` watched badge: an accent disc with a black tick."""
    img = g3_canvas(size, size)
    d = ImageDraw.Draw(img)
    n = size * S
    d.ellipse([0, 0, n - 1, n - 1], fill=G3_ACCENT + (255,))
    d.line([(n * 0.28, n * 0.52), (n * 0.44, n * 0.68), (n * 0.72, n * 0.36)], fill=(0, 0, 0, 255), width=int(n * 0.11), joint="curve")
    return down(img, size, size)


def draw_glass3d_v2():
    white = (255, 255, 255)
    # Accent pill (`.pill`, 66 high; label 28 px, 34 px side padding): accent 55 % -> 12 % at 80 % -> 4 % from
    # left to right, a 1.5 px accent 80 % rim, a 1.5 px white 40 % line inside the top and a 2 px accent 60 % one
    # inside the bottom. Drawn 264 wide (about "▶ Resume 41:12"); sideways only, the whole middle stretches.
    w, h = 264, 66
    fade = g3_grad(w, h, ramp([(0, 0.55 * 255), (0.8, 0.12 * 255), (1, 0.04 * 255)]), False)
    save(nine(g3_accent_pill(w, h, (G3_ACCENT, fade)), stretch_x=(h // 2, w - h // 2), stretch_y=(h // 2 - 1, h // 2 + 1)),
         "g3_pill_accent_66.9.png")
    # Focused accent pill (`.pill.foc`): the background is REPLACED by white 16 % -> 28 % top to bottom (no green
    # fill, no sideways fade); the rim and both inner lines stay. Drawn instead of the resting pill (same rect),
    # with the focus ring above it and no fog. Nothing changes sideways, so a 132 wide sideways-only 9-patch.
    fw = 2 * h
    save(nine(g3_accent_pill(fw, h, (white, g3_focus_grad(fw, h))), stretch_x=(h // 2, fw - h // 2), stretch_y=(h // 2 - 1, h // 2 + 1)),
         "g3_pill_focus_66.9.png")
    # Clear glass round button (`.glass.circ`, 66; glyph 30 px): white 12 % -> 3 % top to bottom, a white 1.5 px
    # 22 % outline (the card's "22 %"; Mac Stroke.strong) and a 1.5 px white 25 % top line. No drop shadow.
    c = 66
    save(g3_box(c, c, c / 2, (white, g3_grad(c, c, ramp([(0, 0.12 * 255), (1, 0.03 * 255)]), True)), 1.5,
                (white, 0.22 * 255), [(white, 0.25 * 255, 0, 1.5)]), "g3_circle_66.png")
    # Glass card fill (`.card`, r22): white 7 % with a 1.5 px white 14 % rim. Stretches both ways; content
    # padding 8 px top / bottom, rows 32 px from the sides.
    save(nine(g3_box(64, 64, 22, (white, g3_flat(64, 64, 0.07 * 255)), 1.5, (white, 0.14 * 255))), "g3_card_r22.9.png")
    # Light edge r14 over posters / stills (`.edge`): drawn at poster shape, the whole middle stretches both ways;
    # lay it at the card's own size over the art. The 14 px corner caps stay 1:1, so the sheen's fade-out is only
    # approximately 40 % of the height once stretched (fade ends at 14 + 19.6 x (H - 28) / 56 px: 36 % on a 330 high
    # poster, 37 % on a 225 high still).
    # (round 2) The same 9-patch also rounds the card: the corner_mask outside r14 in the G3 page colour
    # (G3_PAGE), so one Poster above the art, the placeholder and the progress bar clips all four corners (Roku
    # has no clipping). Background assumption: the card sits on the plain G3 page (Theme.glass3d().page); over
    # anything else (a backdrop, a glass panel) the corners show as page-coloured specks. Stretching never touches
    # the corners (1:1 caps), and the straight sides are fully covered, so no page colour reaches the middle.
    save(nine(g3_edge(56, 84, 14, G3_PAGE), stretch_x=(14, 42), stretch_y=(14, 70)), "g3_edge_r14.9.png")
    # The debug gallery's bright card art (square corners, so the rounded corners show over it); minimal
    save(g3_fixture_bright(), "g3_fixture_bright.png")
    # Focus rings with the glow: place at (x - 40, y - 40), size (w + 80, h + 80) of the control (before the 1.06
    # zoom, scaled with it). Pill: sideways only (drawn 146 high); card: both ways; circle: fixed.
    m = G3_FOCUS_OUT
    save(nine(g3_focus(132, 66, 33), stretch_x=(m + 33, m + 132 - 33), stretch_y=(72, 74)), "g3_focus_pill_66.9.png")
    save(g3_focus(66, 66, 33), "g3_focus_circle_66.png")
    save(nine(g3_focus(64, 64, 14), stretch_x=(m + 14, m + 64 - 14), stretch_y=(m + 14, m + 64 - 14)), "g3_focus_card_r14.9.png")
    # Focus fog over a focused round button, at the control's own size. g3_fog_pill_66 is LEGACY (round 1, kept
    # unchanged and additive): it is NOT part of the focused accent pill, which draws g3_pill_focus_66 above instead.
    save(nine(g3_fog(132, 66, 33), stretch_x=(33, 99), stretch_y=(32, 34)), "g3_fog_pill_66.9.png")
    save(g3_fog(66, 66, 33), "g3_fog_circle_66.png")
    # Resume ring frames (`.ring`, 44, 12 px in from the card's bottom-right), one per 5 %: g3_ring_44_000..100
    for pct in range(0, 101, G3_RING_STEP):
        save(g3_ring(pct), "g3_ring_44_%03d.png" % pct)
    # Badge chip on posters (`.badge`: "4K", "NEW"): black 60 % with a 1 px white 30 % rim, r8; text 24 px (the
    # mockup's 19 bumped to the floor), so 36 high with 9 px side padding. Meta chip (`.chip`: "PG-13"): a 1.5 px
    # white 35 % outline only, r6, 36 high with 9 px side padding. Both stretch both ways.
    save(nine(g3_box(24, 24, 8, ((0, 0, 0), g3_flat(24, 24, 0.6 * 255)), 1, (white, 0.3 * 255))), "g3_badge_r8.9.png")
    save(nine(g3_box(20, 20, 6, None, 1.5, (white, 0.35 * 255))), "g3_chip_r6.9.png")
    # Watched check (`.check`, 36, 12 px in from the card's top-right)
    save(g3_check(36), "g3_check_36.png")


# ==================================================================================================== review19 mono
# (review19 PR1, every file starts with "mono_") The monochrome tvOS-style look: the review19 build plan section 2
# tokens and the mockup's tokens page (1920 x 1080 px = Roku FHD px). White pieces are white at the token's alpha
# (round(percent x 255)); the one accent (G3_ACCENT, 52B54B) is only in the badge chip and the watched check (the
# resume ring reuses the g3_ring_44 frames). Sizes, stretch areas and placement are mirrored in Theme.mono().
MONO_SHADOW_OUT = 40   # the card shadow PNG reaches this far past the card (20 px blur + 10 px drop, with margin)


def mono_alpha(pct):
    return int(round(pct * 255 / 100))


def mono_capsule(h, fill_pct, border_pct):
    """A capsule h high and 2h wide: white fill_pct % under a 1 px white border_pct % rim (sideways only)."""
    w = 2 * h
    white = (255, 255, 255)
    border = (white, mono_alpha(border_pct)) if border_pct else None
    return nine(g3_box(w, h, h / 2, (white, g3_flat(w, h, mono_alpha(fill_pct))), 1, border),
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


def mono_check(size=30):
    """The watched check: an accent disc with a black tick."""
    img = g3_canvas(size, size)
    d = ImageDraw.Draw(img)
    n = size * S
    d.ellipse([0, 0, n - 1, n - 1], fill=G3_ACCENT + (255,))
    d.line([(n * 0.28, n * 0.52), (n * 0.44, n * 0.68), (n * 0.72, n * 0.36)], fill=(0, 0, 0, 255), width=int(n * 0.11), joint="curve")
    return down(img, size, size)


def draw_mono():
    white = (255, 255, 255)
    # Card focus outline: 4 px white 70 % inside the card's edge, r12; at the card's rect, scaled with the lift
    # (the r12 corners stay 1:1, the straight middle stretches both ways)
    save(nine(g3_box(40, 40, 12, None, 4, (white, mono_alpha(70))), stretch_x=(12, 28), stretch_y=(12, 28)), "mono_outline_r12.9.png")
    # Card shadow: place at (x - 40, y - 40), size (w + 80, h + 80); the 2 px middle of an 80 px card stretches
    c = 80 + 2 * MONO_SHADOW_OUT
    save(nine(mono_shadow(), stretch_x=(c // 2 - 1, c // 2 + 1), stretch_y=(c // 2 - 1, c // 2 + 1)), "mono_shadow_r12.9.png")
    # Capsules: tabs and small pills (56) and hero pills (76). Resting chrome white 7 % + 9 % border, selected
    # 14 % + 10 % border, focused pure white (black content)
    for h in (56, 76):
        save(mono_capsule(h, 7, 9), "mono_capsule_rest_%d.9.png" % h)
        save(mono_capsule(h, 14, 10), "mono_capsule_sel_%d.9.png" % h)
        save(mono_capsule(h, 100, 0), "mono_capsule_focus_%d.9.png" % h)
    # Progress: an inset capsule 6 px high, black 55 % with a 1 px black 35 % keyline over it (so its edge is
    # darker), and the EDEDED fill; sideways only
    w, h = 24, 6
    track = g3_box(w, h, h / 2, ((0, 0, 0), g3_flat(w, h, mono_alpha(55))), 1, ((0, 0, 0), mono_alpha(35)))
    save(nine(track, stretch_x=(3, 21), stretch_y=(2, 4)), "mono_progress_track_6.9.png")
    fill = g3_box(w, h, h / 2, ((237, 237, 237), g3_flat(w, h, 255)), 0, None)
    save(nine(fill, stretch_x=(3, 21), stretch_y=(2, 4)), "mono_progress_fill_6.9.png")
    # Accent badge chip ("NEW", "4K"): solid accent, r6, black text; stretches both ways
    save(nine(g3_box(24, 24, 6, (G3_ACCENT, g3_flat(24, 24, 255)), 0, None), stretch_x=(6, 18), stretch_y=(6, 18)),
         "mono_badge_r6.9.png")
    # Watched check, 30 px, 10 px in from the card's top-left
    save(mono_check(30), "mono_check_30.png")


if __name__ == "__main__":
    sys.exit(main())
