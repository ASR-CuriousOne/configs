import unittest

from dskit.color import contrast, hex_to_oklch, hue_dist, circular_mean, oklch_to_hex


class ContrastTest(unittest.TestCase):
    def test_extremes(self):
        self.assertAlmostEqual(contrast("#000000", "#ffffff"), 21.0, places=2)
        self.assertAlmostEqual(contrast("#777777", "#777777"), 1.0)

    def test_symmetric(self):
        self.assertEqual(contrast("#54acaf", "#05080e"), contrast("#05080e", "#54acaf"))


class OklchTest(unittest.TestCase):
    def test_round_trip(self):
        for hex_colour in ("#54acaf", "#e8944f", "#05080e", "#ffffff", "#d9573f"):
            self.assertEqual(oklch_to_hex(*hex_to_oklch(hex_colour)), hex_colour)

    def test_out_of_gamut_is_clamped(self):
        out = oklch_to_hex(0.7, 0.5, 150)          # far too much chroma for sRGB
        self.assertRegex(out, r"^#[0-9a-f]{6}$")


class HueTest(unittest.TestCase):
    def test_wraps(self):
        self.assertEqual(hue_dist(350, 10), 20)
        self.assertEqual(hue_dist(10, 350), 20)

    def test_circular_mean_wraps(self):
        self.assertAlmostEqual(hue_dist(circular_mean([(350, 1), (10, 1)]), 0), 0, places=6)


if __name__ == "__main__":
    unittest.main()
