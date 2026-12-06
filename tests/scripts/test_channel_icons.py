"""Run with python3 -m unittest discover -s tests/scripts (pinned Pillow)."""

import runpy
import unittest
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]
IMAGES = ROOT / "src" / "images"
BACKGROUND = (11, 13, 20)


class ChannelIconTests(unittest.TestCase):
    def test_sizes_and_safe_area(self) -> None:
        for resolution, size in (("fhd", (540, 405)), ("hd", (290, 218))):
            with self.subTest(resolution=resolution):
                with Image.open(IMAGES / f"icon_focus_{resolution}.png") as icon:
                    self.assertEqual(icon.size, size)
                    self.assertEqual(icon.mode, "RGB")
                    bounds = ImageChops.difference(icon, Image.new("RGB", size, BACKGROUND)).getbbox()
                self.assertIsNotNone(bounds)
                assert bounds is not None
                left, top, right, bottom = bounds
                width, height = size
                self.assertGreaterEqual(min(left, width - right), round(width * 0.10))
                self.assertGreaterEqual(min(top, height - bottom), round(height * 0.10))
                self.assertLessEqual(abs(left - (width - right)), 2)
                self.assertLessEqual(abs(top - (height - bottom)), 2)

    def test_committed_icons_match_generator(self) -> None:
        generator = runpy.run_path(str(ROOT / "scripts" / "make-channel-icons.py"))
        artwork = generator["load_artwork"]()
        for resolution, size in generator["SIZES"].items():
            with self.subTest(resolution=resolution):
                with Image.open(IMAGES / f"icon_focus_{resolution}.png") as icon:
                    self.assertIsNone(ImageChops.difference(icon, generator["render_icon"](size, artwork)).getbbox())
