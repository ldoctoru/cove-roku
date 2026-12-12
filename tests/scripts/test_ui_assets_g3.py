"""Glass3D v2 asset pixels (review17 mockup CSS). Run with python3 -m unittest discover -s tests/scripts (pinned Pillow).

Coordinates are inside the art: px() skips a 9-patch's 1 px border.
"""

import subprocess
import sys
import unittest
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
UI = ROOT / "src" / "images" / "ui"
ACCENT = (82, 181, 75)

# 9-patch: (stretch x, stretch y) as (start, end) inside the art
NINE = {
    "g3_pill_accent_66.9.png": ((33, 231), (32, 34)),
    "g3_card_r22.9.png": ((31, 33), (31, 33)),
    "g3_edge_r14.9.png": ((14, 42), (14, 70)),
    "g3_focus_pill_66.9.png": ((73, 139), (72, 74)),
    "g3_focus_card_r14.9.png": ((54, 90), (54, 90)),
    "g3_fog_pill_66.9.png": ((33, 99), (32, 34)),   # legacy, not in the focused pill composition
    "g3_pill_focus_66.9.png": ((33, 99), (32, 34)),
    "g3_badge_r8.9.png": ((11, 13), (11, 13)),
    "g3_chip_r6.9.png": ((9, 11), (9, 11)),
}


def load(name):
    with Image.open(UI / name) as im:
        im.load()
        return im.copy()


def px(img, name, x, y):
    off = 1 if name.endswith(".9.png") else 0
    return img.getpixel((x + off, y + off))


def greenish(p):
    r, g, b, a = p
    return a > 0 and g > r + 50 and g > b + 50


class NinePatchTests(unittest.TestCase):
    def test_markers(self) -> None:
        for name, (sx, sy) in NINE.items():
            with self.subTest(name=name):
                img = load(name)
                self.assertEqual(img.mode, "RGBA")
                w, h = img.size
                black = (0, 0, 0, 255)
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


class PillTests(unittest.TestCase):
    name = "g3_pill_accent_66.9.png"

    def p(self, x, y):
        return px(self.img, self.name, x, y)

    def setUp(self) -> None:
        self.img = load(self.name)

    def test_green_rim_80(self) -> None:
        rim = self.p(132, 0)
        self.assertTrue(greenish(rim), rim)
        self.assertGreaterEqual(rim[3], 190, rim)

    def test_fades_left_to_right(self) -> None:
        left, right = self.p(40, 33), self.p(224, 33)
        self.assertTrue(greenish(left), left)
        self.assertGreater(left[3], right[3] + 60, (left, right))

    def test_white_line_top_green_line_bottom(self) -> None:
        mid, top, bottom = self.p(132, 33), self.p(132, 2), self.p(132, 63)
        self.assertGreater(top[0], mid[0] + 60, (top, mid))
        self.assertTrue(greenish(bottom), bottom)
        self.assertGreater(bottom[3], mid[3] + 50, (bottom, mid))

    def test_corners_clear(self) -> None:
        self.assertEqual(self.p(0, 0)[3], 0)
        self.assertEqual(self.p(263, 65)[3], 0)


class GlassTests(unittest.TestCase):
    def test_circle_66_outline_22(self) -> None:
        n = "g3_circle_66.png"
        img = load(n)
        rim, mid = img.getpixel((33, 0)), img.getpixel((33, 33))
        self.assertTrue(rim[0] > 240 and rim[1] > 240 and rim[2] > 240, rim)
        self.assertTrue(45 <= rim[3] <= 100, rim)
        self.assertTrue(8 <= mid[3] <= 35, mid)
        self.assertEqual(img.getpixel((0, 0))[3], 0)

    def test_card_fill_r22(self) -> None:
        n = "g3_card_r22.9.png"
        img = load(n)
        mid, edge = px(img, n, 32, 32), px(img, n, 32, 0)
        self.assertTrue(14 <= mid[3] <= 22 and mid[0] > 240, mid)
        self.assertTrue(40 <= edge[3] <= 62, edge)
        self.assertEqual(px(img, n, 0, 0)[3], 0)

    def test_light_edge_r14(self) -> None:
        n = "g3_edge_r14.9.png"
        img = load(n)
        left, right = px(img, n, 0, 42), px(img, n, 55, 42)
        self.assertGreater(left[3], right[3] + 30, (left, right))
        self.assertGreater(right[3], 60, right)
        sheen, low, mid = px(img, n, 28, 10), px(img, n, 28, 70), px(img, n, 28, 42)
        self.assertLess(mid[3], 8, mid)
        self.assertLess(low[3], 6, low)
        self.assertGreater(sheen[3], mid[3] + 10, (sheen, mid))
        self.assertEqual(px(img, n, 0, 0)[3], 0)

    def test_fog_gets_lighter_downwards_inside_the_rim(self) -> None:
        # (g3_fog_pill_66 is legacy: kept and checked, but not part of the focused pill, see FocusedPillTests)
        for n, (cx, h) in (("g3_fog_pill_66.9.png", (66, 66)), ("g3_fog_circle_66.png", (33, 66))):
            with self.subTest(name=n):
                img = load(n)
                top, bottom = px(img, n, cx, 8), px(img, n, cx, h - 8)
                self.assertGreater(bottom[3], top[3] + 12, (top, bottom))
                self.assertTrue(top[0] > 240, top)
                self.assertLess(px(img, n, cx, 0)[3], 10, "the rim row stays clear")

    def test_focused_pill_asset_is_neutral_with_the_resting_rim(self) -> None:
        n, rest = "g3_pill_focus_66.9.png", "g3_pill_accent_66.9.png"
        img, base = load(n), load(rest)
        top, mid, bottom = px(img, n, 66, 8), px(img, n, 66, 33), px(img, n, 66, 58)
        for p in (top, mid):
            self.assertTrue(min(p[:3]) > 240, "white fill, no accent: %s" % (p,))
        self.assertTrue(0.16 * 255 - 4 <= top[3] < mid[3] < bottom[3] <= 0.28 * 255 + 8, (top, mid, bottom))
        self.assertEqual(px(img, n, 40, 33), px(img, n, 92, 33), "no sideways fade")
        # same 1.5 px accent rim, white top line and accent bottom line as the resting pill
        # (the rim row is anti-aliased over its own fill, so it is not byte-equal to the resting pill's)
        rim, base_rim = px(img, n, 66, 0), px(base, rest, 132, 0)
        self.assertTrue(greenish(rim) and rim[3] >= 190, rim)
        self.assertTrue(all(abs(a - b) <= 10 for a, b in zip(rim, base_rim)), (rim, base_rim))
        self.assertTrue(greenish(px(img, n, 66, 63)), px(img, n, 66, 63))
        self.assertGreater(px(img, n, 66, 2)[3], mid[3] + 40, "white top line")
        self.assertEqual(px(img, n, 0, 0)[3], 0)


class FocusTests(unittest.TestCase):
    def check_ring(self, n, ring_xy, glow_xy, inside_xy):
        img = load(n)
        ring, glow, inside = px(img, n, *ring_xy), px(img, n, *glow_xy), px(img, n, *inside_xy)
        self.assertTrue(ring[0] > 230 and ring[1] > 230 and ring[3] > 200, ring)
        self.assertTrue(greenish(glow) and glow[3] > 15, glow)
        self.assertEqual(inside[3], 0, inside)

    def test_circle(self) -> None:
        self.check_ring("g3_focus_circle_66.png", (73, 34), (73, 24), (73, 73))

    def test_card(self) -> None:
        self.check_ring("g3_focus_card_r14.9.png", (110, 72), (120, 72), (72, 72))

    def test_pill(self) -> None:
        self.check_ring("g3_focus_pill_66.9.png", (106, 34), (106, 24), (106, 73))


class SmallPartsTests(unittest.TestCase):
    def test_badge_dark_with_light_edge(self) -> None:
        n = "g3_badge_r8.9.png"
        img = load(n)
        mid, edge = px(img, n, 12, 12), px(img, n, 12, 0)
        self.assertTrue(max(mid[:3]) < 10 and 140 <= mid[3] <= 165, mid)
        self.assertGreater(edge[0], 60, edge)

    def test_chip_outline_only(self) -> None:
        n = "g3_chip_r6.9.png"
        img = load(n)
        self.assertEqual(px(img, n, 10, 10)[3], 0)
        edge = px(img, n, 10, 0)
        self.assertTrue(edge[0] > 240 and 70 <= edge[3] <= 105, edge)

    def test_check_36(self) -> None:
        img = load("g3_check_36.png")
        disc, tick = img.getpixel((18, 4)), img.getpixel((16, 24))
        self.assertTrue(all(abs(c - e) < 12 for c, e in zip(disc[:3], ACCENT)) and disc[3] == 255, disc)
        self.assertTrue(max(tick[:3]) < 60 and tick[3] == 255, tick)
        self.assertEqual(img.getpixel((0, 0))[3], 0)


class RingTests(unittest.TestCase):
    def frame(self, pct):
        return load("g3_ring_44_%03d.png" % pct)

    def test_empty_full_half(self) -> None:
        empty, full, half = self.frame(0), self.frame(100), self.frame(50)
        self.assertFalse(any(greenish(p) for p in empty.get_flattened_data()),"0 % has no accent")
        track = empty.getpixel((22, 2))
        self.assertTrue(track[0] > 200 and 40 <= track[3] <= 90, track)
        self.assertTrue(greenish(full.getpixel((22, 2))) and full.getpixel((22, 2))[3] > 240)
        self.assertTrue(greenish(half.getpixel((40, 22))), "50 %: right side lit")
        self.assertFalse(greenish(half.getpixel((4, 22))), "50 %: left side still track")

    def test_dark_middle_and_play_glyph(self) -> None:
        img = self.frame(50)
        self.assertGreater(img.getpixel((22, 13))[3], 150, "dark middle disc")
        glyph = img.getpixel((23, 22))
        self.assertTrue(glyph[0] > 200 and glyph[3] > 200, glyph)


PAGE = (11, 13, 12)   # Theme.glass3d().page, the mockup's dark background
OUTSET = 40          # Theme.glass3d().focusOutset


def art(img):
    """A 9-patch's art without its 1 px border."""
    return img.crop((1, 1, img.width - 1, img.height - 1))


def stretch_x(name, width):
    """A sideways-only 9-patch drawn `width` wide, as the Poster node does: the marked columns stretch."""
    (s0, s1), _ = NINE[name]
    a = art(load(name))
    mid = a.crop((s0, 0, s1, a.height)).resize((width - (a.width - (s1 - s0)), a.height), Image.BILINEAR)
    out = Image.new("RGBA", (width, a.height), (0, 0, 0, 0))
    out.paste(a.crop((0, 0, s0, a.height)), (0, 0))
    out.paste(mid, (s0, 0))
    out.paste(a.crop((s1, 0, a.width, a.height)), (width - (a.width - s1), 0))
    return out


def focused_pill(width):
    """The prescribed focused accent pill (Theme.glass3d contract): on the dark page, pillFocus at the pill's rect
    instead of pillAccent, the focusPill ring + glow above it at the rect grown by focusOutset. No fog layer.
    Returns the composite and the pill's top-left inside it."""
    h = 66
    page = Image.new("RGBA", (width + 2 * OUTSET, h + 2 * OUTSET), PAGE + (255,))
    page.alpha_composite(stretch_x("g3_pill_focus_66.9.png", width), (OUTSET, OUTSET))
    page.alpha_composite(stretch_x("g3_focus_pill_66.9.png", width + 2 * OUTSET), (0, 0))
    return page, (OUTSET, OUTSET)


class FocusedPillTests(unittest.TestCase):
    """Regression (review17 round 2): the focused accent pill showed the green left-to-right resting fill under the
    fog. `.pill.foc` replaces the background with white 16 % -> 28 % top to bottom; rim and outline stay."""

    width = 300

    def setUp(self) -> None:
        self.img, (self.ox, self.oy) = focused_pill(self.width)

    def at(self, x, y):
        return self.img.getpixel((self.ox + x, self.oy + y))[:3]

    def test_interior_is_the_same_neutral_grey_left_and_right(self) -> None:
        y = 33
        left, right = self.at(48, y), self.at(self.width - 48, y)
        self.assertTrue(all(abs(a - b) <= 2 for a, b in zip(left, right)), "no left-to-right fade: %s vs %s" % (left, right))
        for p in (left, right):
            self.assertLessEqual(max(p) - min(p), 3, "neutral white over the page, not green: %s" % (p,))
        # white 22 % (halfway between 16 % and 28 %) over the page: about 11 + 0.22 * 244 = 65
        self.assertTrue(all(55 <= c <= 75 for c in left), left)

    def test_lighter_downwards(self) -> None:
        x = self.width // 2
        top, bottom = self.at(x, 6), self.at(x, 58)
        self.assertGreater(bottom[1], top[1] + 20, (top, bottom))
        self.assertLessEqual(max(top) - min(top), 3, top)

    def test_keeps_the_accent_rim_and_the_white_outline(self) -> None:
        rim = self.img.getpixel((self.ox + self.width // 2, self.oy))
        self.assertTrue(greenish(rim), rim)
        ring = self.at(self.width // 2, -6)
        self.assertTrue(all(c > 220 for c in ring), ring)


class GeneratorTests(unittest.TestCase):
    def test_committed_images_match_generator(self) -> None:
        run = subprocess.run([sys.executable, "-B", str(ROOT / "scripts" / "make-ui-assets.py"), "--check"],
                             capture_output=True, text=True)
        self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
