"""Derived colour roles: "slot ±deg" turns a palette colour's hue."""
import unittest

from dskit import DSError
from dskit.color import hex_to_oklch
from dskit.tokens import DERIVED_MIN_L, _alike, _resolve, load_tokens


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

    def test_family_members_are_kept_apart(self):
        # two signature colours 60° apart: "a +55" would land almost on "b +0"
        raw = {"a": "#54acaf", "b": "#5a8fd8"}
        from dskit.tokens import derive
        self.assertTrue(_alike(derive(raw["a"], 55), derive(raw["b"], 0)))   # the clash exists
        out = _resolve("color", {"icon_x": "b +0", "icon_y": "a +55"}, raw)
        self.assertFalse(_alike(out["icon_x"], out["icon_y"]))

    def test_other_families_and_base_colours_are_untouched(self):
        raw = {"a": "#54acaf"}
        out = _resolve("color", {"icon_x": "a +0", "focus_end": "a +2", "icon_y": "a +0"}, raw)
        self.assertEqual(out["icon_x"], out["icon_y"])        # ±0 never moves
        from dskit.tokens import derive
        self.assertEqual(out["focus_end"], derive(raw["a"], 2))  # another family: no nudge

    def test_no_icon_pairs_alike_in_any_palette(self):
        from pathlib import Path
        from dskit.paths import ROOT
        for pal in sorted(p.stem for p in (ROOT / "palettes").glob("*.toml")):
            t = load_tokens(palette=pal)
            icons = [v for k, v in t.items() if k.startswith("color.icon_")]
            for i, x in enumerate(icons):
                for y in icons[i + 1:]:
                    self.assertFalse(_alike(x, y), f"{pal}: {x} vs {y}")


if __name__ == "__main__":
    unittest.main()
