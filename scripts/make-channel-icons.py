#!/usr/bin/env python3
"""Draw the channel icons, the splash screens and the app's logo with Pillow from scripts/requirements.txt.

All five share one lockup: a flat rounded tile with the play mark and the name in Inter, in neutral greys only.
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
IMAGES = ROOT / "src" / "images"
FONT = ROOT / "src" / "fonts" / "Inter-Bold.ttf"
NAME = "Cove"

BACKGROUND = (0, 0, 0)  # Theme's page colour and the manifest's splash_color
TILE = (28, 28, 28)  # Theme's flat panel colour
INK = (255, 255, 255)

# Canvas and tile side in px. The icon tiles stay inside the 10 % safe area Roku may crop or cover.
ICONS = {"icon_focus_fhd": ((540, 405), 320), "icon_focus_hd": ((290, 218), 172)}
SPLASHES = {"splash_fhd": ((1920, 1080), 244), "splash_hd": ((1280, 720), 162)}
LOGO_SIZE, LOGO_TILE = 256, 206

# The lockup, as fractions of the tile's side
TILE_RADIUS = 0.22
MARK = (0.107, 0.408, 0.277, 0.592)  # left, top, right, bottom of the play triangle
MARK_RADIUS = 0.021
NAME_LEFT, NAME_RIGHT = 0.335, 0.890

SCALE = 16  # supersampling; reduced with a box filter, which cannot ring into the flat areas


def tile_mask(side: int) -> Image.Image:
    big = side * SCALE
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, big - 1, big - 1), round(big * TILE_RADIUS), fill=255)
    return mask.reduce(SCALE)


def draw_mark(draw: ImageDraw.ImageDraw, big: int) -> None:
    left, top, right, bottom = (edge * big for edge in MARK)
    r = MARK_RADIUS * big
    corners = [(left + r, top + r), (right - r, (top + bottom) / 2), (left + r, bottom - r)]
    draw.polygon(corners, fill=255)
    for (ax, ay), (bx, by) in zip(corners, corners[1:] + corners[:1]):
        length = math.hypot(bx - ax, by - ay)
        nx, ny = (by - ay) / length * r, (ax - bx) / length * r
        draw.polygon([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)], fill=255)
        draw.ellipse((ax - r, ay - r, ax + r, ay + r), fill=255)


def draw_name(draw: ImageDraw.ImageDraw, big: int) -> None:
    def load(size: int) -> ImageFont.FreeTypeFont:
        return ImageFont.truetype(str(FONT), size, layout_engine=ImageFont.Layout.BASIC)

    left, _, right, _ = draw.textbbox((0, 0), NAME, font=load(1000))
    font = load(round((NAME_RIGHT - NAME_LEFT) * big * 1000 / (right - left)))
    left = draw.textbbox((0, 0), NAME, font=font)[0]
    # Centre the capital's height on the mark, measured on "H" because the round letters overshoot it
    _, cap_top, _, baseline = draw.textbbox((0, 0), "H", font=font)
    middle = (MARK[1] + MARK[3]) / 2 * big
    draw.text((round(NAME_LEFT * big - left), round(middle - (cap_top + baseline) / 2)), NAME, font=font, fill=255)


def ink_mask(side: int) -> Image.Image:
    big = side * SCALE
    mask = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(mask)
    draw_mark(draw, big)
    draw_name(draw, big)
    return mask.reduce(SCALE)


def render_tile(side: int) -> Image.Image:
    tile = Image.new("RGB", (side, side), TILE)
    tile.paste(INK, (0, 0), ink_mask(side))
    return tile


def render_canvas(size: tuple[int, int], side: int) -> Image.Image:
    canvas = Image.new("RGB", size, BACKGROUND)
    canvas.paste(render_tile(side), ((size[0] - side) // 2, (size[1] - side) // 2), tile_mask(side))
    return canvas


def render_logo() -> Image.Image:
    """The app shows the logo on pages of several colours, so outside the tile it is transparent."""
    offset = (LOGO_SIZE - LOGO_TILE) // 2
    logo = Image.new("RGB", (LOGO_SIZE, LOGO_SIZE), TILE)
    logo.paste(render_tile(LOGO_TILE), (offset, offset))
    alpha = Image.new("L", logo.size, 0)
    alpha.paste(tile_mask(LOGO_TILE), (offset, offset))
    logo.putalpha(alpha)
    return logo


def render_all() -> dict[str, Image.Image]:
    images = {name: render_canvas(size, side) for name, (size, side) in {**ICONS, **SPLASHES}.items()}
    images["logo"] = render_logo()
    return images


if __name__ == "__main__":
    for name, image in render_all().items():
        image.save(IMAGES / f"{name}.png", optimize=True)
