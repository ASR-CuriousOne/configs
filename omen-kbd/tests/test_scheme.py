import unittest

from omenkbd import KbdError, config, scheme
from omenkbd.color import mix, norm, separation
from omenkbd.config import Range

CFG = config.load()


class ColorTest(unittest.TestCase):
    def test_norm(self):
        self.assertEqual(norm("#54acaf"), "54ACAF")
        with self.assertRaises(KbdError):
            norm("54acag")

    def test_mix_endpoints(self):
        self.assertEqual(mix("FF0000", "0000FF", 0), "FF0000")
        self.assertEqual(mix("FF0000", "0000FF", 1), "0000FF")
        self.assertEqual(separation("123456", "123456"), 0)


class RangeTest(unittest.TestCase):
    rng = Range("t", ((100.0, "000000"), (200.0, "FFFFFF")))

    def test_blend_between_anchors(self):
        self.assertEqual(self.rng.at(100), "000000")
        self.assertEqual(self.rng.at(150), "808080")
        self.assertEqual(self.rng.at(999), "FFFFFF")         # clamped

    def test_place_folds_to_nearer_end(self):
        self.assertEqual(self.rng.place(150), 150)
        self.assertEqual(self.rng.place(90), 100)
        self.assertEqual(self.rng.place(230), 200)

    def test_place_wraps_past_360(self):
        wrap = Range("w", ((300.0, "000000"), (400.0, "FFFFFF")))
        self.assertEqual(wrap.place(20), 380)                  # 20° = 380 on this range


class SchemeTest(unittest.TestCase):
    # (accent, accent2, accent2 real?) -> (warm, cold, wasd) with led-colors.toml
    # as committed. Update these when led-colors.toml is retuned on purpose.
    EXPECTED = {
        "fuji":     (("54ACAF", "E8944F", True),  ("FF4023", "35DBC8", "E8DAC9")),
        "moon":     (("41B0BB", "7DBD88", False), ("FF255A", "35CDC8", "E8D9C9")),
    }

    def test_known_themes(self):
        for name, (args, expected) in self.EXPECTED.items():
            with self.subTest(name):
                s = scheme.compute(*args, CFG)
                self.assertEqual((s.warm, s.cold, s.wasd), expected)
                self.assertEqual(s.zones, [s.warm, s.cold, s.warm, s.wasd])

    def test_wasd_stands_apart(self):
        for accent in ("54ACAF", "41B0BB", "7F9FD7", "D9573F", "7CC9C4"):
            s = scheme.compute(accent, "E8944F", False, CFG)
            with self.subTest(accent):
                self.assertTrue(min(separation(s.wasd, s.warm), separation(s.wasd, s.cold))
                                >= CFG.tuning.min_separation or s.wasd == mix(
                                    mix(CFG.cool.at(s.cold_pos), CFG.cold_white, 0.5),
                                    CFG.neutral_white, 1.0))


if __name__ == "__main__":
    unittest.main()
