"""Every generated file, for every palette, must match tests/golden.json.

A failure means a change altered generated output. If that was intended,
refresh with `python3 -m tests.snapshot --update` and commit golden.json.
"""
import unittest

from dskit import palettes
from dskit.build import render_all
from dskit.checks import contrast_report
from dskit.tokens import load_tokens
from tests.snapshot import generator_snapshot, load_golden, render_snapshot


class SnapshotTest(unittest.TestCase):
    def assert_matches(self, actual: dict):
        golden = load_golden()
        self.assertTrue(golden, "tests/golden.json missing: run python3 -m tests.snapshot --update")
        for key, value in actual.items():
            with self.subTest(key):
                self.assertEqual(value, golden.get(key), f"{key} changed")

    def test_rendered_targets(self):
        self.assert_matches(render_snapshot())

    def test_generator(self):
        try:
            import PIL  # noqa: F401
        except ImportError:
            self.skipTest("Pillow not installed")
        self.assert_matches(generator_snapshot())


class PaletteTest(unittest.TestCase):
    def test_every_palette_renders_and_is_readable(self):
        for pal in palettes.all_palettes():
            with self.subTest(pal.name):
                self.assertGreater(render_all(pal.name), 0)
                failing = [f"{r.fg} on {r.bg}" for r in contrast_report(load_tokens(pal.name)) if not r.ok]
                self.assertEqual(failing, [], f"{pal.name}: low contrast")


if __name__ == "__main__":
    unittest.main()
