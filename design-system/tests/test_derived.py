"""Derived colour roles: "slot ±deg" turns a palette colour's hue."""
import unittest

from dskit import DSError
from dskit.color import hex_to_oklch
from dskit.tokens import DERIVED_MIN_L, _resolve, load_tokens


class DerivedRoles(unittest.TestCase):
    raw = {"accent": "#54acaf", "dark": "#1a465a"}

    def test_rotation_turns_hue_keeps_chroma(self):
        out = _resolve("color", {"a": "accent +0", "b": "accent +40"}, self.raw)
        La, Ca, ha = hex_to_oklch(out["a"])
        Lb, Cb, hb = hex_to_oklch(out["b"])
        self.assertAlmostEqual((hb - ha) % 360, 40, delta=3)
        self.assertAlmostEqual(Ca, Cb, delta=0.02)

    def test_dark_colours_are_lifted(self):
        out = _resolve("color", {"a": "dark -20"}, self.raw)
        self.assertGreaterEqual(hex_to_oklch(out["a"])[0], DERIVED_MIN_L - 0.02)

    def test_bad_values_are_rejected(self):
        for bad in ("nope +10", "accent + 10", "accent 10deg"):
            with self.assertRaises(DSError, msg=bad):
                _resolve("color", {"a": bad}, self.raw)

    def test_icon_hues_differ_per_palette(self):
        # the point of deriving them: every wallpaper gets its own icon colours
        a = load_tokens(palette="fuji")["color.icon_cpu"]
        b = load_tokens(palette="spiderman2099")["color.icon_cpu"]
        self.assertNotEqual(a, b)


if __name__ == "__main__":
    unittest.main()
