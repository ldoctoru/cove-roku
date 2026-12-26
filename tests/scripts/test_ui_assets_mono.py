"""Monochrome tvOS-style asset pixels (review19 tokens). Run with python3 -m unittest discover -s tests/scripts (pinned Pillow).

Coordinates are inside the art: px() skips a 9-patch's 1 px border. Alpha targets are round(percent * 255).
"""

import unittest
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
UI = ROOT / "src" / "images" / "ui"
WHITE = (255, 255, 255)

# 9-patch: (stretch x, stretch y) as (start, end) inside the art
NINE = {
    "mono_outline_r12.9.png": ((12, 28), (12, 28)),
    "mono_shadow_r12.9.png": ((79, 81), (79, 81)),
    "mono_capsule_rest_52.9.png": ((26, 78), (25, 27)),
    "mono_capsule_sel_52.9.png": ((26, 78), (25, 27)),
    "mono_capsule_focus_52.9.png": ((26, 78), (25, 27)),
    "mono_capsule_rest_56.9.png": ((28, 84), (27, 29)),
    "mono_capsule_sel_56.9.png": ((28, 84), (27, 29)),
    "mono_capsule_focus_56.9.png": ((28, 84), (27, 29)),
    "mono_capsule_rest_76.9.png": ((38, 114), (37, 39)),
    "mono_capsule_sel_76.9.png": ((38, 114), (37, 39)),
    "mono_capsule_focus_76.9.png": ((38, 114), (37, 39)),
    "mono_progress_track_6.9.png": ((3, 21), (2, 4)),
    "mono_progress_fill_6.9.png": ((3, 21), (2, 4)),
    "mono_badge_r6.9.png": ((6, 18), (6, 18)),
}


def load(name):
    with Image.open(UI / name) as im:
        im.load()
        return im.copy()


def px(img, name, x, y):
    off = 1 if name.endswith(".9.png") else 0
    return img.getpixel((x + off, y + off))


def white(p, tol=4):
    return min(p[:3]) >= 255 - tol


def near(a, b, tol):
    return abs(a - b) <= tol


class NinePatchTests(unittest.TestCase):
    def test_markers_and_clear_borders(self) -> None:
        black = (0, 0, 0, 255)
        for name, (sx, sy) in NINE.items():
            with self.subTest(name=name):
                img = load(name)
                self.assertEqual(img.mode, "RGBA")
                w, h = img.size
                top = [x - 1 for x in range(1, w - 1) if img.getpixel((x, 0)) == black]
                left = [y - 1 for y in range(1, h - 1) if img.getpixel((0, y)) == black]
                self.assertEqual(top, list(range(*sx)), "stretch x")
                self.assertEqual(left, list(range(*sy)), "stretch y")
                for x in range(w):
                    self.assertIn(img.getpixel((x, 0)), (black, (0, 0, 0, 0)))
                    self.assertEqual(img.getpixel((x, h - 1))[3], 0, "bottom border clear")
                for y in range(h):
                    self.assertIn(img.getpixel((0, y)), (black, (0, 0, 0, 0)))
                    self.assertEqual(img.getpixel((w - 1, y))[3], 0, "right border clear")


class CardTests(unittest.TestCase):
    def test_outline_4px_white_70_inside_the_edge(self) -> None:
        n = "mono_outline_r12.9.png"
        img = load(n)
        # (the 4x -> 1x LANCZOS resize rings by a few % next to the band's hard inner edge)
        for x, y in ((20, 0), (20, 1), (20, 2), (20, 3), (0, 20), (39, 20), (20, 39)):
            p = px(img, n, x, y)
            self.assertTrue(white(p) and near(p[3], 179, 14), (x, y, p))
        self.assertLess(px(img, n, 20, 4)[3], 16, "nearly clear just inside the 4 px")
        self.assertEqual(px(img, n, 20, 5)[3], 0, "clear inside the band")
        self.assertEqual(px(img, n, 20, 20)[3], 0, "clear middle")
        self.assertEqual(px(img, n, 0, 0)[3], 0, "r12 corner clear")

    def test_shadow_black_50_offset_down_and_soft(self) -> None:
        n = "mono_shadow_r12.9.png"
        img = load(n)
        mid = px(img, n, 80, 90)
        self.assertTrue(max(mid[:3]) == 0 and near(mid[3], 128, 2), mid)
        above, below = px(img, n, 80, 30), px(img, n, 80, 130)
        self.assertGreater(below[3], above[3] + 20, "10 px lower: more shadow under the card than above")
        self.assertGreater(above[3], 0, "the blur reaches above the card")
        self.assertEqual(px(img, n, 0, 0)[3], 0, "fades out by the canvas edge")
        self.assertEqual(px(img, n, 159, 159)[3], 0)


class CapsuleTests(unittest.TestCase):
    def check(self, n, h, fill, border):
        img = load(n)
        cx, cy = h, h // 2
        mid, edge = px(img, n, cx, cy), px(img, n, cx, 0)
        self.assertTrue(white(mid) and near(mid[3], fill, 2), (n, mid))
        self.assertTrue(white(edge) and near(edge[3], border, 3), (n, edge))
        self.assertEqual(px(img, n, 0, 0)[3], 0, "round end")
        self.assertEqual(px(img, n, 2 * h - 1, h - 1)[3], 0, "round end")

    # The rim is the border over the fill (CSS paints the background under the border):
    # 7 % + 9 % -> 1 - 0.93 x 0.91 = 15.4 % (39); 14 % + 10 % -> 1 - 0.86 x 0.90 = 22.6 % (58)
    def test_rest_7_with_9_border(self) -> None:
        for h in (52, 56, 76):
            self.check("mono_capsule_rest_%d.9.png" % h, h, 18, 39)

    def test_selected_14_with_10_border(self) -> None:
        for h in (52, 56, 76):
            self.check("mono_capsule_sel_%d.9.png" % h, h, 36, 58)

    def test_focus_pure_white(self) -> None:
        for h in (52, 56, 76):
            self.check("mono_capsule_focus_%d.9.png" % h, h, 255, 255)


class ProgressTests(unittest.TestCase):
    def test_track_black_55_with_a_darker_keyline(self) -> None:
        n = "mono_progress_track_6.9.png"
        img = load(n)
        mid, key = px(img, n, 12, 3), px(img, n, 12, 0)
        self.assertTrue(max(mid[:3]) == 0 and near(mid[3], 140, 2), mid)
        self.assertTrue(max(key[:3]) == 0 and key[3] > mid[3] + 20, (key, mid))
        self.assertLess(px(img, n, 0, 0)[3], 60, "capsule end")

    def test_fill_white(self) -> None:
        n = "mono_progress_fill_6.9.png"
        img = load(n)
        mid = px(img, n, 12, 3)
        self.assertEqual(mid, (255, 255, 255, 255))
        self.assertLess(px(img, n, 0, 0)[3], 60, "capsule end")


class StatusTests(unittest.TestCase):
    def test_no_green_art_in_package(self) -> None:
        for path in (ROOT / "src").rglob("*.png"):
            # These controls deliberately use the Navy teal palette.
            # Their exact colours are verified below. Watch status stays neutral.
            if path.parent == UI and path.name in {
                "navy_progress_fill_6.9.png", "navy_capsule_sel_52.9.png", "navy_capsule_sel_56.9.png",
                "navy_capsule_sel_76.9.png"
            }:
                continue
            with self.subTest(path=path), Image.open(path) as image:
                pixels = image.convert("RGBA").get_flattened_data()
                self.assertFalse(any(a and g > max(r, b) + 15 for r, g, b, a in pixels))

    def test_badge_white_chip(self) -> None:
        n = "mono_badge_r6.9.png"
        img = load(n)
        mid = px(img, n, 12, 12)
        self.assertEqual(mid, WHITE + (255,))
        self.assertEqual(px(img, n, 0, 0)[3] < 128, True, "r6 corner")

    def test_check_white_disc_black_tick(self) -> None:
        img = load("mono_check_30.png")
        disc, tick = img.getpixel((15, 3)), img.getpixel((13, 20))
        self.assertTrue(all(near(c, e, 10) for c, e in zip(disc[:3], WHITE)) and disc[3] == 255, disc)
        self.assertTrue(max(tick[:3]) < 60 and tick[3] == 255, tick)
        self.assertEqual(img.getpixel((0, 0))[3], 0)

    def test_see_all_flat_disc_white_arrow(self) -> None:
        img = load("mono_see_all_66.png")
        self.assertEqual(img.size, (66, 66))
        self.assertEqual(img.getpixel((0, 0))[3], 0, "round")
        # one flat fill: the same white 10 % above, below and left of the arrow
        for at in ((33, 8), (33, 57), (8, 33)):
            self.assertEqual(img.getpixel(at), WHITE + (26,), at)
        for at in ((28, 33), (44, 33)):
            self.assertTrue(white(img.getpixel(at), 0) and img.getpixel(at)[3] >= 250, at)

    def test_count_and_resume(self) -> None:
        self.assertEqual(load("badge_capsule.9.png").getpixel((18, 18)), WHITE + (255,))
        ring = load("mono_ring_44_050.png")
        self.assertTrue(white(ring.getpixel((41, 22))))
        self.assertGreater(ring.getpixel((41, 22))[3], 240)
        self.assertLess(ring.getpixel((2, 22))[3], 80)

    def test_error_triangle(self) -> None:
        img = load("mono_error_56.png")
        self.assertEqual(img.size, (56, 48))
        self.assertTrue(white(img.getpixel((10, 42))), "filled near its base")
        self.assertEqual(img.getpixel((2, 4))[3], 0, "clear beside its tip")
        self.assertLess(img.getpixel((28, 24))[3], 20, "the mark is cut out")
        self.assertGreater(img.getpixel((28, 34))[3], 235, "between the bar and the dot")
        self.assertLess(img.getpixel((28, 39))[3], 20, "the dot is cut out")

    def test_spinner_is_a_flat_arc_on_a_faint_ring(self) -> None:
        img = load("mono_spinner_128.png")
        self.assertEqual(img.size, (128, 128))
        self.assertGreater(img.getpixel((108, 19))[3], 245, "the arc, top right")
        self.assertTrue(35 <= img.getpixel((19, 108))[3] <= 55, "the ring, bottom left")
        self.assertEqual(img.getpixel((64, 64))[3], 0, "clear inside")

    def test_status_art_is_grayscale(self) -> None:
        for n in [*NINE, "mono_check_30.png", "mono_see_all_66.png", "mono_error_56.png", "mono_spinner_128.png", "badge_capsule.9.png", "badge_watched.png",
                  *(p.name for p in UI.glob("mono_ring_*.png"))]:
            with self.subTest(name=n):
                img = load(n)
                raw = img.tobytes()
                for i in range(0, len(raw), 4):
                    p = tuple(raw[i:i + 4])
                    self.assertFalse(p[3] > 0 and len(set(p[:3])) > 1, "%s is monochrome: %s" % (n, p))


class NavyAssetTests(unittest.TestCase):
    def test_navy_surfaces_keep_the_same_dimensions(self):
        for state, rgb in (("rest", (35, 50, 69)), ("sel", (25, 60, 71))):
            for height in (52, 56, 76):
                name = f"navy_capsule_{state}_{height}.9.png"
                image = load(name)
                self.assertEqual(image.size, load(name.replace("navy_", "mono_")).size)
                self.assertEqual(px(image, name, height, height // 2), rgb + (255,))

    def test_progress_and_badge_are_distinct(self):
        name = "navy_progress_fill_6.9.png"
        self.assertEqual(px(load(name), name, 12, 3), (118, 235, 211, 255))
        name = "navy_badge_r6.9.png"
        actual = px(load(name), name, 12, 12)
        # Premultiplied-alpha resampling can round each channel down one level.
        self.assertTrue(all(near(a, b, 1) for a, b in zip(actual, (6, 17, 27, 230))))
        self.assertTrue(white(load("navy_check_30.png").getpixel((13, 19)), 12))


if __name__ == "__main__":
    unittest.main()
