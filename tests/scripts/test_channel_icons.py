"""Run with python3 -m unittest discover -s tests/scripts (pinned Pillow)."""

import runpy
import unittest
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
IMAGES = ROOT / "src" / "images"
BACKGROUND = (0, 0, 0)
TILE = (28, 28, 28)
WHITE = (255, 255, 255)
ICON_SIZES = {"icon_focus_fhd": (540, 405), "icon_focus_hd": (290, 218)}
SPLASH_SIZES = {"splash_fhd": (1920, 1080), "splash_hd": (1280, 720)}
CANVASES = {**ICON_SIZES, **SPLASH_SIZES}
# Where the splash tile sits, so a restyle can't move or resize it
SPLASH_TILES = {"splash_fhd": (838, 418, 1082, 662), "splash_hd": (559, 279, 721, 441)}


def load(name: str) -> Image.Image:
    with Image.open(IMAGES / f"{name}.png") as image:
        image.load()
        return image


def tile_bounds(image: Image.Image) -> tuple[int, int, int, int]:
    bounds = ImageChops.difference(image, Image.new("RGB", image.size, BACKGROUND)).getbbox()
    assert bounds is not None
    return bounds


class ChannelIconTests(unittest.TestCase):
    def test_sizes_and_safe_area(self) -> None:
        for name, size in ICON_SIZES.items():
            with self.subTest(name=name):
                icon = load(name)
                self.assertEqual(icon.size, size)
                self.assertEqual(icon.mode, "RGB")
                left, top, right, bottom = tile_bounds(icon)
                width, height = size
                self.assertGreaterEqual(min(left, width - right), round(width * 0.10))
                self.assertGreaterEqual(min(top, height - bottom), round(height * 0.10))
                self.assertLessEqual(abs(left - (width - right)), 2)
                self.assertLessEqual(abs(top - (height - bottom)), 2)

    def test_splash_size_and_position(self) -> None:
        for name, size in SPLASH_SIZES.items():
            with self.subTest(name=name):
                splash = load(name)
                self.assertEqual(splash.size, size)
                self.assertEqual(splash.mode, "RGB")
                self.assertEqual(tile_bounds(splash), SPLASH_TILES[name])

    def test_logo_size_and_transparent_corners(self) -> None:
        logo = load("logo")
        self.assertEqual((logo.size, logo.mode), ((256, 256), "RGBA"))
        self.assertEqual(logo.getchannel("A").getbbox(), (25, 25, 231, 231))

    def test_no_colour(self) -> None:
        for name in (*CANVASES, "logo"):
            with self.subTest(name=name):
                red, green, blue = load(name).convert("RGB").split()
                self.assertIsNone(ImageChops.difference(red, green).getbbox())
                self.assertIsNone(ImageChops.difference(green, blue).getbbox())

    def test_black_background(self) -> None:
        for name, (width, height) in CANVASES.items():
            with self.subTest(name=name):
                image = load(name)
                side = round(height * 0.10)
                for box in ((0, 0, width, side), (0, height - side, width, height),
                            (0, 0, side, height), (width - side, 0, width, height)):
                    self.assertEqual(image.crop(box).getcolors(), [((box[2] - box[0]) * (box[3] - box[1]), BACKGROUND)])

    def test_flat_tile(self) -> None:
        # Below and above the name there is only tile: one colour, so no gradient, gloss, border or shadow
        for name in (*CANVASES, "logo"):
            with self.subTest(name=name):
                image = load(name)
                left, top, right, bottom = (
                    image.getchannel("A").getbbox() if name == "logo" else tile_bounds(image)
                )
                image = image.convert("RGB")
                side = bottom - top
                inset = round(side * 0.25)
                for y0, y1 in ((top, top + inset), (bottom - inset, bottom)):
                    band = image.crop((left + inset, y0, right - inset, y1))
                    self.assertEqual(band.getcolors(), [(band.width * band.height, TILE)])
                # Everything else is black, tile or white, apart from the smoothed edges
                flat = sum(count for count, colour in image.getcolors(1 << 24) if colour in (BACKGROUND, TILE, WHITE))
                self.assertGreaterEqual(flat / (image.width * image.height), 0.98)

    def test_name_once(self) -> None:
        # The mark and the name share one band of rows; a second name would add another
        for name in (*CANVASES, "logo"):
            with self.subTest(name=name):
                bright = load(name).convert("L").point(lambda v: 255 if v > 128 else 0)
                rows = [bright.crop((0, y, bright.width, y + 1)).getbbox() is not None for y in range(bright.height)]
                self.assertEqual(sum(on and not before for before, on in zip([False, *rows], rows)), 1)

    def test_committed_images_match_generator(self) -> None:
        images = runpy.run_path(str(ROOT / "scripts" / "make-channel-icons.py"))["render_all"]()
        self.assertEqual(set(images), {*CANVASES, "logo"})
        for name, image in images.items():
            with self.subTest(name=name):
                committed = load(name)
                self.assertEqual(committed.mode, image.mode)
                self.assertEqual(committed.tobytes(), image.tobytes())
