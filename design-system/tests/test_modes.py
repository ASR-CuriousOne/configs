"""Modes: a style layer over the palette (ds mode)."""
import json
import unittest

from dskit import modes
from dskit.targets import load_targets, produce
from dskit.tokens import load_tokens


class ModesTest(unittest.TestCase):
    def test_both_modes_exist(self):
        self.assertEqual(modes.DEFAULT, "zen")
        self.assertIn("zen", modes.names())
        self.assertIn("sport", modes.names())

    def test_mode_overrides_value_sections_only(self):
        zen, sport = load_tokens("fuji", "zen"), load_tokens("fuji", "sport")
        self.assertEqual(sport["shape.radius_md"], 0)                # square
        self.assertEqual((zen["shape.radius_sm"], zen["shape.radius_lg"]), (4, 6))
        self.assertEqual(zen["font.bar"], "Space Grotesk")
        self.assertEqual(sport["font.bar"], "Chakra Petch")
        self.assertLess(sport["motion.anim_scale"], zen["motion.anim_scale"])
        self.assertEqual(zen["color.accent"], sport["color.accent"])  # colours: palette's
        self.assertEqual(sport["mode.name"], "sport")

    def test_layout_follows_the_mode(self):
        hypr = next(t for t in load_targets() if t.name == "hyprland")
        for mode, layout in (("zen", "scrolling"), ("sport", "dwindle")):
            self.assertIn(f'= "{layout}"', produce(hypr, load_tokens("fuji", mode)))

    def test_only_zen_holds_notifications(self):
        bar = next(t for t in load_targets() if t.name == "quickshell-colors")
        held = {m: json.loads(produce(bar, load_tokens("fuji", m)))["notifyHold"] for m in ("zen", "sport")}
        self.assertEqual(held, {"zen": True, "sport": False})

    def test_bar_theme_file_is_mode_independent(self):
        # the bar restarts when Theme.qml changes: a mode switch must only
        # change theme.json, which it watches and fades
        bar = next(t for t in load_targets() if t.name == "quickshell")
        self.assertEqual(produce(bar, load_tokens("fuji", "zen")),
                         produce(bar, load_tokens("fuji", "sport")))


if __name__ == "__main__":
    unittest.main()
