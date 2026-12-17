import unittest

from dskit import DSError
from dskit.template import render

TOK = {"color.bg": "#05080e", "effect.glass": 0.78, "motion.fast": "0.15s",
       "shape.flag": True, "font.ui": "JetBrains", "font.border": "single"}


class FilterTest(unittest.TestCase):
    def check(self, template, expected):
        self.assertEqual(render(template, TOK, "test"), expected)

    def test_plain(self):
        self.check("{{ color.bg }}", "#05080e")
        self.check("{{ shape.flag }}", "true")

    def test_colour_filters(self):
        self.check("{{ color.bg | bare }}", "05080e")
        self.check("{{ color.bg | rgb }}", "5, 8, 14")
        self.check("{{ color.bg | sgr }}", "5;8;14")
        self.check("{{ color.bg | kde }}", "5,8,14")
        self.check("{{ color.bg | rgba:0.5 }}", "rgba(5, 8, 14, 0.5)")
        self.check("{{ color.bg | hexa:effect.glass }}", "#05080ec7")
        self.check("{{ color.bg | argb:1 }}", "#ff05080e")
        self.check("{{ color.bg | hypr:0 }}", "rgba(05080e00)")

    def test_value_filters(self):
        self.check("{{ motion.fast | ms }}", "150")
        self.check("{{ motion.fast | sec }}", "0.15")
        self.check("{{ font.ui | lua }}", '"JetBrains"')
        self.check("{{ shape.flag | lua }}", "true")
        self.check("{{ font.border | ratatui }}", "plain")

    def test_errors(self):
        for bad in ("{{ nope }}", "{{ color.bg | nope }}", "{{ font.ui | rgb }}",
                    "{{ color.bg | rgba }}", "{{ color.bg | rgba:2 }}"):
            with self.subTest(bad), self.assertRaises(DSError):
                render(bad, TOK, "test")


if __name__ == "__main__":
    unittest.main()
