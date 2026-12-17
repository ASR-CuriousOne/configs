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



class BarGlass(unittest.TestCase):
    def test_dark_backdrop_keeps_base(self):
        from dskit.tokens import bar_glass
        self.assertEqual(bar_glass(0.45, "#05080e", "#506377", "#0b1011"), 0.45)
        self.assertEqual(bar_glass(0.45, "#05080e", "#506377", None), 0.45)

    def test_light_sky_thickens_until_faint_labels_read(self):
        from dskit.color import contrast
        from dskit.tokens import BAR_FAINT_MIN, bar_glass
        a = bar_glass(0.45, "#030810", "#506377", "#95c0e3")
        self.assertGreater(a, 0.45)
        mix = "#{:02x}{:02x}{:02x}".format(*(round(a * x + (1 - a) * y) for x, y in zip((3, 8, 16), (0x95, 0xc0, 0xe3))))
        self.assertGreaterEqual(contrast("#506377", mix), BAR_FAINT_MIN)


if __name__ == "__main__":
    unittest.main()
