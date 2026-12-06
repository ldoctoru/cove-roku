#!/usr/bin/env python3
"""Regenerate the Roku channel icons with Pillow from scripts/requirements.txt."""

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

SCRIPTS = Path(__file__).resolve().parent
IMAGES = SCRIPTS.parent / "src" / "images"
FONT = SCRIPTS / "fonts" / "DejaVuSans-Bold.ttf"
BACKGROUND = (11, 13, 20)
SIZES = {"fhd": (540, 405), "hd": (290, 218)}


def render_icon(size: tuple[int, int], artwork: Image.Image, *, wordmark: bool = True) -> Image.Image:
    width, height = size
    icon = Image.new("RGB", size, BACKGROUND)
    tile_size = round(height * (0.60 if wordmark else 0.79))
    tile = artwork.resize((tile_size, tile_size), Image.Resampling.LANCZOS)
    if not wordmark:
        icon.paste(tile, ((width - tile_size) // 2, (height - tile_size) // 2))
        return icon

    font = ImageFont.truetype(str(FONT), round(height * 0.17), layout_engine=ImageFont.Layout.BASIC)
    draw = ImageDraw.Draw(icon)
    left, top, right, bottom = draw.textbbox((0, 0), "Cove", font=font)
    gap = round(height * 0.06)
    # Allow for the slightly inset top edge of the glossy tile.
    tile_y = (height - tile_size - gap - (bottom - top) - 2) // 2
    icon.paste(tile, ((width - tile_size) // 2, tile_y))
    draw.text(
        ((width - (right - left)) // 2 - left, tile_y + tile_size + gap - top),
        "Cove", font=font, fill="white",
    )
    return icon


def load_artwork() -> Image.Image:
    with Image.open(IMAGES / "logo.png") as logo:
        logo_rgb = logo.convert("RGB")
    # Keep the existing glossy mark and its shadow, with background around the resampling edges.
    bounds = ImageChops.difference(logo_rgb, Image.new("RGB", logo_rgb.size, BACKGROUND)).getbbox()
    if bounds is None:
        raise ValueError("logo.png contains no artwork")
    left, top, right, bottom = bounds
    return logo_rgb.crop((left - 3, top - 3, right + 3, bottom + 3))


if __name__ == "__main__":
    artwork = load_artwork()
    for resolution, size in SIZES.items():
        render_icon(size, artwork).save(IMAGES / f"icon_focus_{resolution}.png", optimize=True)
